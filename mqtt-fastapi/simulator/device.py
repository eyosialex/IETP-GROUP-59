"""Simulated ESP8266 IoT device communicating with FastAPI via Mosquitto MQTT."""

import argparse
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import random
import signal
import sys
import threading
import time
from typing import Any

from dotenv import load_dotenv
import paho.mqtt.client as mqtt

BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")


def _utc_now_iso() -> str:
    """Return the current UTC timestamp in ISO-8601 format."""
    return datetime.now(timezone.utc).isoformat()


class SimulatedESP8266:
    """Simulates the Wokwi ESP32 Window Facade device publishing sensor data and moving the servo."""

    def __init__(
        self,
        broker_host: str,
        broker_port: int,
        device_id: str,
        telemetry_topic: str,
        commands_topic: str,
        response_topic: str,
        keepalive: int = 60,
    ) -> None:
        self.broker_host = broker_host
        self.broker_port = broker_port
        self.device_id = device_id
        self.telemetry_topic = telemetry_topic
        self.commands_topic = commands_topic
        self.response_topic = response_topic
        self.keepalive = keepalive

        self.current_angle = 0
        self._connected_event = threading.Event()
        self._stop_event = threading.Event()
        self._telemetry_count = 0

        self._client = self._create_client()
        self._client.reconnect_delay_set(min_delay=1, max_delay=30)

    def _create_client(self) -> mqtt.Client:
        """Create Paho MQTT client using Callback API v2 when supported."""
        client_id = f"sim-{self.device_id}"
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

        client.on_message = self._on_message
        return client

    def _handle_connect(self, client: mqtt.Client, is_success: bool, reason_text: str) -> None:
        if not is_success:
            print(f"[{self.device_id}] Connection failed: {reason_text}", flush=True)
            return

        client.subscribe(self.commands_topic, qos=1)
        self._connected_event.set()
        print(
            f"[{self.device_id}] Connected to Mosquitto {self.broker_host}:{self.broker_port} "
            f"| Subscribed to {self.commands_topic}",
            flush=True,
        )

    def _handle_disconnect(self, reason_text: str, is_unexpected: bool) -> None:
        self._connected_event.clear()
        if is_unexpected:
            print(f"[{self.device_id}] Disconnected ({reason_text}); reconnecting...", flush=True)
        else:
            print(f"[{self.device_id}] Disconnected cleanly", flush=True)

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

    def _on_message(self, client: mqtt.Client, userdata: Any, msg: mqtt.MQTTMessage) -> None:
        """Handle incoming servo angle commands from FastAPI."""
        raw_payload = msg.payload.decode("utf-8", errors="replace").strip()
        print(f"\n[{self.device_id}] MQTT command received on {msg.topic}: {raw_payload}", flush=True)

        target_angle: int | None = None
        if raw_payload.lstrip("+-").isdigit():
            target_angle = int(raw_payload)
        else:
            try:
                data = json.loads(raw_payload)
            except json.JSONDecodeError:
                print(f"[{self.device_id}] Ignoring invalid command payload: {raw_payload}", flush=True)
                return
            if isinstance(data, dict) and isinstance(data.get("angle"), (int, float)) and not isinstance(data.get("angle"), bool):
                target_angle = int(round(float(data["angle"])))

        if target_angle is None or not (0 <= target_angle <= 180):
            print(f"[{self.device_id}] Ignoring out-of-range servo angle: {raw_payload}", flush=True)
            return

        self.current_angle = target_angle
        print(f"[{self.device_id}] Window angle updated: {self.current_angle}", flush=True)
        self._publish_raw(self.response_topic, str(self.current_angle), wait=False)

    def _publish_raw(self, topic: str, serialized: str, wait: bool = True) -> None:
        """Publish a serialized string payload to MQTT."""
        info = self._client.publish(topic, serialized, qos=1)
        if info.rc == mqtt.MQTT_ERR_SUCCESS:
            # Never call wait_for_publish() from Paho's network callback thread (deadlocks PUBACK).
            if wait:
                info.wait_for_publish(timeout=3.0)
            print(f"[{self.device_id}] Published to {topic}: {serialized}", flush=True)
        else:
            print(f"[{self.device_id}] Failed to publish to {topic} (rc={info.rc})", flush=True)

    def _publish_json(self, topic: str, payload: dict[str, Any], wait: bool = True) -> None:
        """Serialize a dict as JSON and publish to MQTT."""
        self._publish_raw(topic, json.dumps(payload, ensure_ascii=False), wait=wait)

    def publish_telemetry(self) -> None:
        """Publish simulated temperature, humidity, and light telemetry matching Wokwi sketch.ino."""
        self._telemetry_count += 1
        if self._telemetry_count == 1:
            temperature = 28.5
            humidity = 60.0
            light = 1500
        else:
            temperature = round(28.5 + random.uniform(-1.5, 1.5), 2)
            humidity = round(max(0.0, min(100.0, 60.0 + random.uniform(-3.0, 3.0))), 2)
            light = max(0, min(4095, int(round(1500 + random.uniform(-300, 300)))))

        telemetry = {
            "temperature": temperature,
            "humidity": humidity,
            "light": light,
        }
        self._publish_json(self.telemetry_topic, telemetry)

    def run(self, telemetry_interval: float = 3.0, run_once: bool = False) -> None:
        """Connect to Mosquitto, publish telemetry, and listen for commands."""
        print(
            f"[{self.device_id}] Starting simulator -> broker {self.broker_host}:{self.broker_port}",
            flush=True,
        )
        self._client.loop_start()
        try:
            self._client.connect(self.broker_host, self.broker_port, keepalive=self.keepalive)
            if not self._connected_event.wait(timeout=5.0):
                print(
                    f"[{self.device_id}] Timed out waiting for initial MQTT connection.",
                    file=sys.stderr,
                    flush=True,
                )
                return

            self.publish_telemetry()
            if run_once:
                time.sleep(0.5)
                return

            while not self._stop_event.wait(timeout=telemetry_interval):
                if self._connected_event.is_set():
                    self.publish_telemetry()
        finally:
            self._client.disconnect()
            self._client.loop_stop()
            print(f"[{self.device_id}] Simulator stopped.", flush=True)

    def stop(self) -> None:
        """Signal the simulator loop to terminate gracefully."""
        self._stop_event.set()


def parse_args() -> argparse.Namespace:
    """Parse optional CLI overrides for the simulated Wokwi ESP32 device."""
    parser = argparse.ArgumentParser(description="Simulated Wokwi ESP32 Window Facade Device")
    parser.add_argument("--host", default=os.getenv("MQTT_BROKER_HOST", "127.0.0.1"))
    parser.add_argument("--port", type=int, default=int(os.getenv("MQTT_BROKER_PORT", "1883")))
    parser.add_argument("--device-id", default=os.getenv("SIMULATOR_DEVICE_ID", "ESP32_WOKWI"))
    parser.add_argument(
        "--interval",
        type=float,
        default=float(os.getenv("SIMULATOR_TELEMETRY_INTERVAL", "3")),
        help="Seconds between periodic telemetry messages",
    )
    parser.add_argument(
        "--once",
        action="store_true",
        help="Publish one telemetry sample and exit immediately",
    )
    return parser.parse_args()


def main() -> None:
    """Entrypoint for running the simulated IoT device."""
    args = parse_args()
    device = SimulatedESP8266(
        broker_host=args.host,
        broker_port=args.port,
        device_id=args.device_id,
        telemetry_topic=os.getenv("MQTT_TOPIC_TELEMETRY", "windowfacade/sensors"),
        commands_topic=os.getenv("MQTT_TOPIC_COMMANDS", "windowfacade/servo/set"),
        response_topic=os.getenv("MQTT_TOPIC_RESPONSE", "windowfacade/status"),
        keepalive=int(os.getenv("MQTT_KEEPALIVE", "60")),
    )

    def _handle_signal(signum: int, frame: Any) -> None:
        print(f"\n[{device.device_id}] Shutdown signal received...", flush=True)
        device.stop()

    signal.signal(signal.SIGINT, _handle_signal)
    if hasattr(signal, "SIGTERM"):
        signal.signal(signal.SIGTERM, _handle_signal)

    try:
        device.run(telemetry_interval=args.interval, run_once=args.once)
    except OSError as exc:
        print(
            f"[{device.device_id}] Failed to connect to Mosquitto at {args.host}:{args.port}: {exc}",
            file=sys.stderr,
            flush=True,
        )
        sys.exit(1)


if __name__ == "__main__":
    main()
