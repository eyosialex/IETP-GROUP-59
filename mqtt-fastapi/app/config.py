"""Application configuration loaded from environment variables."""

from dataclasses import dataclass
from functools import lru_cache
import os
from pathlib import Path

from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")


def _get_int_env(name: str, default: int, min_value: int = 1) -> int:
    """Parse a positive integer environment variable with validation."""
    raw = os.getenv(name)
    if raw is None or raw.strip() == "":
        return default
    try:
        value = int(raw)
    except ValueError as exc:
        raise ValueError(f"Environment variable {name} must be an integer, got {raw!r}") from exc
    if value < min_value:
        raise ValueError(f"Environment variable {name} must be >= {min_value}, got {value}")
    return value


@dataclass(frozen=True)
class Settings:
    """Immutable runtime settings for the FastAPI MQTT service."""

    app_name: str
    app_version: str
    mqtt_broker_host: str
    mqtt_broker_port: int
    mqtt_keepalive: int
    mqtt_client_id: str
    mqtt_topic_telemetry: str
    mqtt_topic_commands: str
    mqtt_topic_response: str
    mqtt_max_messages: int
    device_timeout_seconds: int

    @property
    def mqtt_subscribe_topics(self) -> tuple[str, ...]:
        """Return the MQTT topics the backend subscribes to."""
        return (self.mqtt_topic_telemetry, self.mqtt_topic_response)


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Load and cache application settings from environment variables."""
    return Settings(
        app_name=os.getenv("APP_NAME", "FastAPI Mosquitto MQTT Backend"),
        app_version=os.getenv("APP_VERSION", "1.0.0"),
        mqtt_broker_host=os.getenv("MQTT_BROKER_HOST", "127.0.0.1"),
        mqtt_broker_port=_get_int_env("MQTT_BROKER_PORT", 1883, min_value=1),
        mqtt_keepalive=_get_int_env("MQTT_KEEPALIVE", 60, min_value=5),
        mqtt_client_id=os.getenv("MQTT_CLIENT_ID", "fastapi-mqtt-backend"),
        mqtt_topic_telemetry=os.getenv("MQTT_TOPIC_TELEMETRY", "windowfacade/sensors"),
        mqtt_topic_commands=os.getenv("MQTT_TOPIC_COMMANDS", "windowfacade/servo/set"),
        mqtt_topic_response=os.getenv("MQTT_TOPIC_RESPONSE", "windowfacade/status"),
        mqtt_max_messages=_get_int_env("MQTT_MAX_MESSAGES", 200, min_value=1),
        device_timeout_seconds=_get_int_env("DEVICE_TIMEOUT_SECONDS", 15, min_value=1),
    )
