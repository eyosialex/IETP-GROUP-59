"""Thread-safe Paho MQTT client manager for FastAPI."""

from collections import deque
from datetime import datetime, timezone
import json
import logging
import threading
from typing import Any

import paho.mqtt.client as mqtt

from app.config import Settings

logger = logging.getLogger(__name__)


class MQTTNotConnectedError(RuntimeError):
    """Raised when attempting an MQTT operation while disconnected."""


class MQTTPublishError(RuntimeError):
    """Raised when publishing a message to the MQTT broker fails."""


def _utc_now_iso() -> str:
    """Return the current UTC timestamp in ISO-8601 format."""
    return datetime.now(timezone.utc).isoformat()


def _is_number(value: Any) -> bool:
    """Return True if value is an int or float (excluding booleans)."""
    return isinstance(value, (int, float)) and not isinstance(value, bool)


class MQTTClientManager:
    """Manages the Paho MQTT connection, subscriptions, publishing, and message buffer."""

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

    def _validate_payload(self, topic: str, payload: Any) -> tuple[bool, str | None]:
        """Validate decoded JSON payload structure based on the MQTT topic."""
        if not isinstance(payload, dict):
            return False, "Payload must be a JSON object"

        device_id = payload.get("device_id")
        if not isinstance(device_id, str) or not device_id.strip():
            return False, "Missing or invalid 'device_id' field"

        if topic == self._settings.mqtt_topic_telemetry:
            status = payload.get("status")
            if not isinstance(status, str) or not status.strip():
                return False, "Telemetry missing or invalid 'status' field"
            if "temperature" in payload and not _is_number(payload["temperature"]):
                return False, "Telemetry 'temperature' must be numeric"
            if "humidity" in payload and not _is_number(payload["humidity"]):
                return False, "Telemetry 'humidity' must be numeric"

        elif topic == self._settings.mqtt_topic_response:
            for field in ("command", "status"):
                value = payload.get(field)
                if not isinstance(value, str) or not value.strip():
                    return False, f"Response missing or invalid '{field}' field"

        return True, None

    def _on_message(self, client: mqtt.Client, userdata: Any, msg: mqtt.MQTTMessage) -> None:
        """Decode, validate, log, and store incoming MQTT messages."""
        raw_text = msg.payload.decode("utf-8", errors="replace")
        valid = False
        validation_error: str | None = None
        parsed_payload: Any = raw_text

        try:
            parsed_payload = json.loads(raw_text)
            valid, validation_error = self._validate_payload(msg.topic, parsed_payload)
        except json.JSONDecodeError as exc:
            validation_error = f"Invalid JSON payload: {exc.msg}"

        entry = {
            "topic": msg.topic,
            "payload": parsed_payload,
            "valid": valid,
            "validation_error": validation_error,
            "received_at": _utc_now_iso(),
        }

        with self._lock:
            self._messages.append(entry)

        if valid:
            pretty = json.dumps(parsed_payload, ensure_ascii=False)
            print(f"[MQTT RECEIVED] topic={msg.topic} payload={pretty}", flush=True)
            logger.info("Validated MQTT message on %s: %s", msg.topic, pretty)
        else:
            print(
                f"[MQTT INVALID] topic={msg.topic} error={validation_error} raw={raw_text}",
                flush=True,
            )
            logger.warning("Invalid MQTT message on %s (%s): %s", msg.topic, validation_error, raw_text)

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

    def get_status(self) -> dict[str, Any]:
        """Return a thread-safe snapshot of MQTT connection status."""
        with self._lock:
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
            }

    def get_messages(self) -> list[dict[str, Any]]:
        """Return a copy of all MQTT messages received in this session."""
        with self._lock:
            return list(self._messages)

    def publish(self, topic: str, payload: Any, qos: int = 1) -> dict[str, Any]:
        """Serialize a payload to JSON and publish it to the specified MQTT topic."""
        if not self.is_connected:
            raise MQTTNotConnectedError(
                f"MQTT client is not connected to {self._settings.mqtt_broker_host}:{self._settings.mqtt_broker_port}"
            )

        try:
            serialized = json.dumps(payload, ensure_ascii=False)
        except (TypeError, ValueError) as exc:
            raise MQTTPublishError(f"Message payload is not JSON-serializable: {exc}") from exc

        info = self._client.publish(topic, serialized, qos=qos)
        if info.rc != mqtt.MQTT_ERR_SUCCESS:
            raise MQTTPublishError(f"MQTT publish failed with return code {info.rc}")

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
