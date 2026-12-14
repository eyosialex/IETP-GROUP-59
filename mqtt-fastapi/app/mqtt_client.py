"""Thread-safe Paho MQTT client manager for FastAPI."""

from collections import deque
from datetime import datetime, timezone
import json
import logging
import math
import threading
from typing import Any

import paho.mqtt.client as mqtt

from app.config import Settings

logger = logging.getLogger(__name__)


class MQTTNotConnectedError(RuntimeError):
    """Raised when attempting an MQTT operation while disconnected."""


class MQTTPublishError(RuntimeError):
    """Raised when publishing a message to the MQTT broker fails."""


def _utc_now() -> datetime:
    """Return the current UTC datetime."""
    return datetime.now(timezone.utc)


def _utc_now_iso() -> str:
    """Return the current UTC timestamp in ISO-8601 format."""
    return _utc_now().isoformat()


def _is_number(value: Any) -> bool:
    """Return True if value is a finite int or float (excluding booleans)."""
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(float(value))


def clamp(value: float, low: float, high: float) -> float:
    """Clamp a numeric value to the inclusive range [low, high]."""
    return max(low, min(high, value))


def calculate_servo_angle(temperature: float, light: float) -> int:
    """Calculate facade servo angle (0-180) from temperature and light only.

    Higher temperature increases opening angle; higher light reduces opening angle.
    """
    temp_score = clamp((temperature - 20.0) / 20.0, 0.0, 1.0)
    light_score = 1.0 - clamp(light / 4095.0, 0.0, 1.0)
    combined_score = (0.7 * temp_score) + (0.3 * light_score)
    return int(clamp(round(combined_score * 180.0), 0.0, 180.0))


def _reject_non_finite_json(constant: str) -> Any:
    """Disallow non-standard JSON constants such as NaN and Infinity."""
    raise ValueError(f"Non-finite JSON constant {constant!r} is not allowed")


class MQTTClientManager:
    """Manages the Paho MQTT connection, subscriptions, publishing, window state, and message buffer."""

    def __init__(self, settings: Settings) -> None:
        self._settings = settings
        self._lock = threading.Lock()
        self._messages: deque[dict[str, Any]] = deque(maxlen=settings.mqtt_max_messages)
        self._connected = False
        self._last_error: str | None = None
        self._connected_at: str | None = None
        self._disconnected_at: str | None = None
        self._subscribed_topics: list[str] = []
        self._started = False

        # Window facade & ESP32 telemetry state
        self._device_id: str = "ESP32_WOKWI"
        self._mode: str = "automatic"
        self._temperature: float | None = None
        self._humidity: float | None = None
        self._light: float | None = None
        self._calculated_angle: int | None = None
        self._target_angle: int | None = None
        self._actual_servo_position: int | None = None
        self._movement_status: str = "idle"
        self._explicit_offline: bool = False
        self._last_seen_dt: datetime | None = None
        self._last_telemetry_at: str | None = None
        self._last_status_at: str | None = None
        self._last_command_at: str | None = None

        self._client = self._create_client()
        self._client.reconnect_delay_set(min_delay=1, max_delay=30)

    def _create_client(self) -> mqtt.Client:
        """Instantiate Paho MQTT client using Callback API v2 when available."""
        client_id = self._settings.mqtt_client_id
        if hasattr(mqtt, "CallbackAPIVersion"):
            client = mqtt.Client(
                callback_api_version=mqtt.CallbackAPIVersion.VERSION2,
                client_id=client_id,
            )
            client.on_connect = self._on_connect_v2
            client.on_disconnect = self._on_disconnect_v2
        else:
            client = mqtt.Client(client_id=client_id)
            client.on_connect = self._on_connect_v1
            client.on_disconnect = self._on_disconnect_v1

        client.on_connect_fail = self._on_connect_fail
        client.on_message = self._on_message
        return client

    def _handle_connect(self, client: mqtt.Client, is_success: bool, reason_text: str) -> None:
        """Update connection state and subscribe to backend topics on connect."""
        if not is_success:
            with self._lock:
                self._connected = False
                self._last_error = f"MQTT connection failed: {reason_text}"
            logger.error("Failed to connect to Mosquitto: %s", reason_text)
            return

        topics = [(topic, 1) for topic in self._settings.mqtt_subscribe_topics]
        result, _ = client.subscribe(topics)
        subscribed = [topic for topic, _ in topics] if result == mqtt.MQTT_ERR_SUCCESS else []

        with self._lock:
            self._connected = True
            self._last_error = None if result == mqtt.MQTT_ERR_SUCCESS else f"Subscribe failed (rc={result})"
            self._connected_at = _utc_now_iso()
            self._subscribed_topics = subscribed

        logger.info(
            "Connected to Mosquitto at %s:%s; subscribed to %s",
            self._settings.mqtt_broker_host,
            self._settings.mqtt_broker_port,
            subscribed,
        )

    def _handle_disconnect(self, reason_text: str, is_unexpected: bool) -> None:
        """Record disconnection state cleanly."""
        with self._lock:
            self._connected = False
            self._disconnected_at = _utc_now_iso()
            if is_unexpected:
                self._last_error = f"Disconnected from broker: {reason_text}"

        if is_unexpected:
            logger.warning("Unexpectedly disconnected from Mosquitto (%s); auto-reconnect active", reason_text)
        else:
            logger.info("Disconnected cleanly from Mosquitto")

    def _on_connect_v2(
        self,
        client: mqtt.Client,
        userdata: Any,
        flags: Any,
        reason_code: Any,
        properties: Any,
    ) -> None:
        is_failure = getattr(reason_code, "is_failure", reason_code != 0)
        self._handle_connect(client, not is_failure, str(reason_code))

    def _on_connect_v1(self, client: mqtt.Client, userdata: Any, flags: Any, rc: int) -> None:
        self._handle_connect(client, rc == 0, f"rc={rc}")

    def _on_disconnect_v2(
        self,
        client: mqtt.Client,
        userdata: Any,
        disconnect_flags: Any,
        reason_code: Any,
        properties: Any,
    ) -> None:
        is_unexpected = bool(getattr(reason_code, "is_failure", reason_code != 0))
        self._handle_disconnect(str(reason_code), is_unexpected)

    def _on_disconnect_v1(self, client: mqtt.Client, userdata: Any, rc: int) -> None:
        self._handle_disconnect(f"rc={rc}", rc != 0)

    def _on_connect_fail(self, client: mqtt.Client, userdata: Any) -> None:
        with self._lock:
            self._connected = False
            self._last_error = (
                f"Unable to reach Mosquitto at "
                f"{self._settings.mqtt_broker_host}:{self._settings.mqtt_broker_port}"
            )
        logger.warning("MQTT connection attempt failed; will retry automatically")

    def _parse_incoming_payload(self, topic: str, raw_text: str) -> Any:
        """Decode raw MQTT payload into a JSON value or recognized plain-text status."""
        stripped = raw_text.strip()
        if not stripped:
            raise ValueError("Empty MQTT payload")

        try:
            return json.loads(stripped, parse_constant=_reject_non_finite_json)
        except json.JSONDecodeError as exc:
            if topic == self._settings.mqtt_topic_response:
                lowered = stripped.lower()
                if lowered in ("online", "offline"):
                    return lowered
                if stripped.isdigit():
                    return int(stripped)
            raise ValueError(f"Invalid JSON payload: {exc.msg}") from exc

    def _validate_payload(self, topic: str, payload: Any) -> tuple[bool, str | None]:
        """Validate decoded payload structure based on the MQTT topic."""
        if topic == self._settings.mqtt_topic_telemetry:
            if not isinstance(payload, dict):
                return False, "Telemetry payload must be a JSON object"

            if "device_id" in payload:
                device_id = payload.get("device_id")
                if not isinstance(device_id, str) or not device_id.strip():
                    return False, "Telemetry 'device_id' must be a non-empty string"

            for field in ("temperature", "humidity", "light"):
                if field not in payload:
                    return False, f"Telemetry missing required '{field}' field"
                if not _is_number(payload[field]):
                    return False, f"Telemetry '{field}' must be a finite number"

            temperature = float(payload["temperature"])
            humidity = float(payload["humidity"])
            light = float(payload["light"])

            if not (-50.0 <= temperature <= 125.0):
                return False, "Telemetry 'temperature' out of valid range (-50 to 125)"
            if not (0.0 <= humidity <= 100.0):
                return False, "Telemetry 'humidity' out of valid range (0 to 100)"
            if light < 0.0:
                return False, "Telemetry 'light' must be >= 0"

            return True, None

        if topic == self._settings.mqtt_topic_response:
            if _is_number(payload):
                angle = float(payload)
                if not (0.0 <= angle <= 180.0):
                    return False, "Status servo angle must be between 0 and 180"
                return True, None

            if isinstance(payload, str):
                normalized = payload.strip().lower()
                if normalized in ("online", "offline"):
                    return True, None
                return False, "Status string must be a servo angle (0-180), 'online', or 'offline'"

            if isinstance(payload, dict):
                if "device_id" in payload:
                    device_id = payload.get("device_id")
                    if not isinstance(device_id, str) or not device_id.strip():
                        return False, "Status 'device_id' must be a non-empty string"

                angle_key = "servo_position" if "servo_position" in payload else ("angle" if "angle" in payload else None)
                if angle_key is not None:
                    if not _is_number(payload[angle_key]):
                        return False, f"Status '{angle_key}' must be numeric"
                    if not (0.0 <= float(payload[angle_key]) <= 180.0):
                        return False, f"Status '{angle_key}' must be between 0 and 180"

                for text_field in ("movement_status", "status", "device_status"):
                    if text_field in payload:
                        val = payload[text_field]
                        if not isinstance(val, str) or not val.strip():
                            return False, f"Status '{text_field}' must be a non-empty string"

                expected_keys = ("servo_position", "angle", "movement_status", "status", "device_status")
                if not any(k in payload for k in expected_keys):
                    return False, "Status JSON must include servo_position, angle, movement_status, status, or device_status"

                return True, None

            return False, "Status payload must be an angle (0-180), 'online'/'offline', or a JSON object"

        if isinstance(payload, (dict, int, float, str)) and not isinstance(payload, bool):
            return True, None
        return False, "Unsupported MQTT payload type"

    def _apply_validated_message(self, topic: str, payload: Any, now_dt: datetime, now_iso: str) -> int | None:
        """Update window facade state from a validated message; return auto-angle to publish if applicable."""
        angle_to_publish: int | None = None

        if topic == self._settings.mqtt_topic_telemetry:
            temperature = float(payload["temperature"])
            humidity = float(payload["humidity"])
            light = float(payload["light"])
            calculated = calculate_servo_angle(temperature, light)

            with self._lock:
                if isinstance(payload.get("device_id"), str) and payload["device_id"].strip():
                    self._device_id = payload["device_id"].strip()
                self._temperature = temperature
                self._humidity = humidity
                self._light = light
                self._calculated_angle = calculated
                self._last_telemetry_at = now_iso
                self._last_seen_dt = now_dt
                self._explicit_offline = False

                if self._mode == "automatic":
                    self._target_angle = calculated
                    self._movement_status = (
                        "positioned" if self._actual_servo_position == calculated else "moving"
                    )
                    self._last_command_at = now_iso
                    angle_to_publish = calculated
                    logger.info(
                        "Window regulation [mode=automatic]: temperature=%.2f°C, light=%.0f -> "
                        "calculated_angle=%d°, servo_command=%d",
                        temperature,
                        light,
                        calculated,
                        angle_to_publish,
                    )
                else:
                    logger.info(
                        "Window regulation [mode=manual]: temperature=%.2f°C, light=%.0f -> "
                        "calculated_angle=%d° (manual target_angle=%s° preserved)",
                        temperature,
                        light,
                        calculated,
                        self._target_angle,
                    )

        elif topic == self._settings.mqtt_topic_response:
            with self._lock:
                self._last_status_at = now_iso

                if _is_number(payload):
                    confirmed = int(round(float(payload)))
                    self._actual_servo_position = confirmed
                    self._explicit_offline = False
                    self._last_seen_dt = now_dt
                    self._movement_status = (
                        "positioned"
                        if self._target_angle is None or confirmed == self._target_angle
                        else "moving"
                    )
                elif isinstance(payload, str):
                    normalized = payload.strip().lower()
                    if normalized == "offline":
                        self._explicit_offline = True
                    else:
                        self._explicit_offline = False
                        self._last_seen_dt = now_dt
                elif isinstance(payload, dict):
                    if isinstance(payload.get("device_id"), str) and payload["device_id"].strip():
                        self._device_id = payload["device_id"].strip()

                    dev_status = str(payload.get("device_status", "")).strip().lower()
                    if dev_status == "offline" or str(payload.get("status", "")).strip().lower() == "offline":
                        self._explicit_offline = True
                    else:
                        self._explicit_offline = False
                        self._last_seen_dt = now_dt

                    raw_angle = payload.get("servo_position", payload.get("angle"))
                    if _is_number(raw_angle):
                        confirmed = int(round(float(raw_angle)))
                        self._actual_servo_position = confirmed
                        self._movement_status = (
                            "positioned"
                            if self._target_angle is None or confirmed == self._target_angle
                            else "moving"
                        )

                    explicit_move = payload.get("movement_status") or payload.get("status")
                    if isinstance(explicit_move, str) and explicit_move.strip():
                        move_lower = explicit_move.strip().lower()
                        if move_lower not in ("online", "offline"):
                            self._movement_status = move_lower

        return angle_to_publish

    def _on_message(self, client: mqtt.Client, userdata: Any, msg: mqtt.MQTTMessage) -> None:
        """Decode, validate, log, store, and process incoming MQTT messages."""
        raw_text = msg.payload.decode("utf-8", errors="replace")
        valid = False
        validation_error: str | None = None
        parsed_payload: Any = raw_text
        now_dt = _utc_now()
        now_iso = now_dt.isoformat()

        try:
            parsed_payload = self._parse_incoming_payload(msg.topic, raw_text)
            valid, validation_error = self._validate_payload(msg.topic, parsed_payload)
        except ValueError as exc:
            validation_error = str(exc)

        entry = {
            "topic": msg.topic,
            "payload": parsed_payload,
            "valid": valid,
            "validation_error": validation_error,
            "received_at": now_iso,
        }

        with self._lock:
            self._messages.append(entry)

        if not valid:
            print(
                f"[MQTT INVALID] topic={msg.topic} error={validation_error} raw={raw_text}",
                flush=True,
            )
            logger.warning("Invalid MQTT message on %s (%s): %s", msg.topic, validation_error, raw_text)
            return

        pretty = json.dumps(parsed_payload, ensure_ascii=False)
        print(f"[MQTT RECEIVED] topic={msg.topic} payload={pretty}", flush=True)
        logger.info("Validated MQTT message on %s: %s", msg.topic, pretty)

        angle_to_publish = self._apply_validated_message(msg.topic, parsed_payload, now_dt, now_iso)
        if angle_to_publish is not None:
            # Never call wait_for_publish() inside Paho's network callback thread.
            info = self._client.publish(self._settings.mqtt_topic_commands, str(angle_to_publish), qos=1)
            if info.rc == mqtt.MQTT_ERR_SUCCESS:
                logger.info(
                    "Auto-published servo angle %s to %s (mid=%s)",
                    angle_to_publish,
                    self._settings.mqtt_topic_commands,
                    info.mid,
                )
            else:
                logger.warning(
                    "Failed to auto-publish servo angle %s to %s (rc=%s)",
                    angle_to_publish,
                    self._settings.mqtt_topic_commands,
                    info.rc,
                )

    def start(self) -> None:
        """Connect to Mosquitto and start Paho's background network loop."""
        with self._lock:
            if self._started:
                return
            self._started = True

        host = self._settings.mqtt_broker_host
        port = self._settings.mqtt_broker_port
        keepalive = self._settings.mqtt_keepalive

        self._client.loop_start()
        try:
            self._client.connect(host, port, keepalive=keepalive)
        except OSError as exc:
            with self._lock:
                self._connected = False
                self._last_error = f"Initial connect failed ({exc}); retrying in background"
            logger.warning("Initial MQTT connect to %s:%s failed (%s); scheduling async retry", host, port, exc)
            self._client.connect_async(host, port, keepalive=keepalive)

    def stop(self) -> None:
        """Disconnect cleanly from Mosquitto and stop Paho's background loop."""
        with self._lock:
            if not self._started:
                return
            self._started = False

        try:
            self._client.disconnect()
        except Exception as exc:  # pragma: no cover - defensive shutdown cleanup
            logger.debug("Ignoring error during MQTT disconnect: %s", exc)
        finally:
            self._client.loop_stop()
            with self._lock:
                self._connected = False

    @property
    def is_connected(self) -> bool:
        """Return True when the MQTT client is connected to the broker."""
        with self._lock:
            return self._connected

    def _compute_device_availability_locked(self) -> tuple[bool, str]:
        """Compute ESP32 device availability and status label (caller must hold self._lock)."""
        if self._explicit_offline:
            return False, "offline"
        if self._last_seen_dt is None:
            return False, "waiting"

        age_seconds = (_utc_now() - self._last_seen_dt).total_seconds()
        if age_seconds > self._settings.device_timeout_seconds:
            return False, "offline"
        if not self._connected:
            return False, "disconnected"
        return True, "online"

    def _window_snapshot_locked(self) -> dict[str, Any]:
        """Build a window facade state snapshot (caller must hold self._lock)."""
        device_available, device_status = self._compute_device_availability_locked()
        effective_angle = (
            self._actual_servo_position
            if self._actual_servo_position is not None
            else (
                self._target_angle
                if self._target_angle is not None
                else (self._calculated_angle if self._calculated_angle is not None else 0)
            )
        )
        return {
            "device_id": self._device_id,
            "mode": self._mode,
            "temperature": self._temperature,
            "humidity": self._humidity,
            "light": self._light,
            "calculated_angle": self._calculated_angle,
            "target_angle": self._target_angle,
            "actual_servo_position": self._actual_servo_position,
            "angle": effective_angle,
            "movement_status": self._movement_status,
            "mqtt_connected": self._connected,
            "device_available": device_available,
            "device_status": device_status,
            "last_telemetry_at": self._last_telemetry_at,
            "last_status_at": self._last_status_at,
            "last_command_at": self._last_command_at,
        }

    def get_window_status(self) -> dict[str, Any]:
        """Return a thread-safe snapshot of the latest sensor readings and window servo state."""
        with self._lock:
            return self._window_snapshot_locked()

    def get_status(self) -> dict[str, Any]:
        """Return a thread-safe snapshot of MQTT connection status and latest window telemetry."""
        with self._lock:
            window = self._window_snapshot_locked()
            return {
                "connected": self._connected,
                "broker_host": self._settings.mqtt_broker_host,
                "broker_port": self._settings.mqtt_broker_port,
                "client_id": self._settings.mqtt_client_id,
                "subscribed_topics": list(self._subscribed_topics),
                "last_error": self._last_error,
                "connected_at": self._connected_at,
                "disconnected_at": self._disconnected_at,
                "received_message_count": len(self._messages),
                "device_available": window["device_available"],
                "device_status": window["device_status"],
                "temperature": window["temperature"],
                "humidity": window["humidity"],
                "light": window["light"],
                "calculated_angle": window["calculated_angle"],
                "target_angle": window["target_angle"],
                "actual_servo_position": window["actual_servo_position"],
                "mode": window["mode"],
                "movement_status": window["movement_status"],
                "last_telemetry_at": window["last_telemetry_at"],
                "last_status_at": window["last_status_at"],
            }

    def get_messages(self) -> list[dict[str, Any]]:
        """Return a copy of all MQTT messages received in this session."""
        with self._lock:
            return list(self._messages)

    def control_window(
        self,
        mode: str | None = None,
        angle: int | float | None = None,
        command: str | None = None,
    ) -> dict[str, Any]:
        """Set operating mode (automatic/manual) and publish a servo command when applicable."""
        normalized_cmd = command.strip().lower() if isinstance(command, str) and command.strip() else None
        normalized_mode = mode.strip().lower() if isinstance(mode, str) and mode.strip() else None

        if normalized_cmd == "open":
            normalized_mode = "manual"
            angle = 180
        elif normalized_cmd == "close":
            normalized_mode = "manual"
            angle = 0
        elif normalized_cmd in ("auto", "automatic"):
            normalized_mode = "automatic"
        elif normalized_cmd == "manual":
            normalized_mode = "manual"
        elif normalized_cmd is not None:
            raise ValueError(f"Unsupported command {command!r}; expected 'open', 'close', 'automatic', or 'manual'")

        if normalized_mode is not None and normalized_mode not in ("automatic", "manual"):
            raise ValueError(f"Unsupported mode {mode!r}; expected 'automatic' or 'manual'")

        parsed_angle: int | None = None
        if angle is not None:
            if not _is_number(angle):
                raise ValueError("Servo angle must be a finite number")
            rounded = int(round(float(angle)))
            if not (0 <= rounded <= 180):
                raise ValueError("Servo angle must be between 0 and 180 degrees")
            parsed_angle = rounded

        angle_to_send: int | None = None
        with self._lock:
            next_mode = normalized_mode or (
                "manual" if parsed_angle is not None else self._mode
            )

            if next_mode == "manual":
                if parsed_angle is not None:
                    angle_to_send = parsed_angle
                elif self._target_angle is not None:
                    angle_to_send = self._target_angle
                elif self._actual_servo_position is not None:
                    angle_to_send = self._actual_servo_position
                elif self._calculated_angle is not None:
                    angle_to_send = self._calculated_angle
                else:
                    raise ValueError("Manual mode requires an 'angle' (0-180) before telemetry arrives")
            else:
                angle_to_send = self._calculated_angle if self._calculated_angle is not None else parsed_angle

        if angle_to_send is not None:
            self.publish(self._settings.mqtt_topic_commands, str(angle_to_send))
            logger.info(
                "Window control [mode=%s]: servo_command=%d° -> topic=%s",
                next_mode,
                angle_to_send,
                self._settings.mqtt_topic_commands,
            )
        else:
            logger.info("Window control [mode=%s]: awaiting next sensor reading", next_mode)

        with self._lock:
            self._mode = next_mode
            if angle_to_send is not None:
                self._target_angle = angle_to_send
                self._movement_status = (
                    "positioned" if self._actual_servo_position == angle_to_send else "moving"
                )
                self._last_command_at = _utc_now_iso()
            return self._window_snapshot_locked()

    def publish(self, topic: str, payload: Any, qos: int = 1, wait: bool = True) -> dict[str, Any]:
        """Serialize a payload and publish it to the specified MQTT topic."""
        if not self.is_connected:
            raise MQTTNotConnectedError(
                f"MQTT client is not connected to {self._settings.mqtt_broker_host}:{self._settings.mqtt_broker_port}"
            )

        if isinstance(payload, (dict, list)):
            try:
                serialized = json.dumps(payload, ensure_ascii=False)
            except (TypeError, ValueError) as exc:
                raise MQTTPublishError(f"Message payload is not JSON-serializable: {exc}") from exc
        elif isinstance(payload, (int, float, str)) and not isinstance(payload, bool):
            serialized = str(payload)
        else:
            raise MQTTPublishError("Message payload must be a JSON object, array, string, or number")

        info = self._client.publish(topic, serialized, qos=qos)
        if info.rc != mqtt.MQTT_ERR_SUCCESS:
            raise MQTTPublishError(f"MQTT publish failed with return code {info.rc}")

        if wait:
            try:
                info.wait_for_publish(timeout=3.0)
            except (RuntimeError, ValueError) as exc:
                raise MQTTPublishError(f"MQTT publish confirmation failed: {exc}") from exc

        logger.info("Published MQTT message to %s (mid=%s): %s", topic, info.mid, serialized)
        return {
            "topic": topic,
            "message": payload,
            "mid": info.mid,
            "qos": qos,
        }
