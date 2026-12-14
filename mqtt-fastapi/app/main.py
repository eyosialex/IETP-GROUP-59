"""FastAPI entrypoint and REST API endpoints for Mosquitto MQTT communication."""

import asyncio
from contextlib import asynccontextmanager
import logging
from typing import Any

from fastapi import FastAPI, HTTPException, Request, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, field_validator

from app.config import get_settings
from app.mqtt_client import MQTTClientManager, MQTTNotConnectedError, MQTTPublishError

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger(__name__)


class PublishRequest(BaseModel):
    """Request body schema for publishing an MQTT message."""

    topic: str = Field(..., min_length=1, description="Destination MQTT topic")
    message: dict[str, Any] | int | float | str = Field(..., description="JSON or scalar payload to publish")

    @field_validator("message")
    @classmethod
    def _reject_bool_message(cls, value: Any) -> Any:
        if isinstance(value, bool):
            raise ValueError("Message payload must not be a boolean")
        return value


class WindowControlRequest(BaseModel):
    """Request body schema for manual/automatic window facade servo control."""

    mode: str | None = Field(default=None, description="Operating mode: 'automatic' or 'manual'")
    angle: int | float | None = Field(default=None, description="Target servo angle (0-180 degrees)")
    command: str | None = Field(default=None, description="Optional shorthand: 'open', 'close', 'automatic', 'manual'")

    @field_validator("angle")
    @classmethod
    def _validate_angle_type(cls, value: Any) -> Any:
        if isinstance(value, bool):
            raise ValueError("Servo angle must be numeric")
        return value


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Manage MQTT client startup and graceful shutdown within FastAPI lifespan."""
    settings = get_settings()
    mqtt_manager = MQTTClientManager(settings)
    app.state.mqtt_client = mqtt_manager
    await asyncio.to_thread(mqtt_manager.start)
    logger.info("FastAPI MQTT backend started")
    try:
        yield
    finally:
        await asyncio.to_thread(mqtt_manager.stop)
        logger.info("FastAPI MQTT backend stopped")


settings = get_settings()
app = FastAPI(
    title=settings.app_name,
    version=settings.app_version,
    description="FastAPI backend communicating bidirectionally with Eclipse Mosquitto and Wokwi ESP32 over MQTT.",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


def _get_mqtt_client(request: Request) -> MQTTClientManager:
    """Retrieve the MQTT client manager from FastAPI application state."""
    return request.app.state.mqtt_client


@app.get("/")
async def root() -> dict[str, Any]:
    """Return a backend welcome message and available routes."""
    return {
        "message": "FastAPI Mosquitto MQTT Backend is running",
        "service": settings.app_name,
        "version": settings.app_version,
        "endpoints": {
            "health": "/health",
            "status": "/status",
            "control": "/control",
            "mqtt_status": "/mqtt/status",
            "mqtt_publish": "/mqtt/publish",
            "mqtt_messages": "/mqtt/messages",
            "docs": "/docs",
        },
    }


@app.get("/health")
async def health(request: Request) -> dict[str, Any]:
    """Return backend health, MQTT connection status, and latest window facade status."""
    mqtt_client = _get_mqtt_client(request)
    mqtt_status = mqtt_client.get_status()
    window_status = mqtt_client.get_window_status()
    return {
        "status": "healthy" if mqtt_status["connected"] else "degraded",
        "service": settings.app_name,
        "version": settings.app_version,
        "mqtt_connected": mqtt_status["connected"],
        "device_available": window_status["device_available"],
        "mqtt": mqtt_status,
        "window": window_status,
    }


@app.get("/status")
async def window_status(request: Request) -> dict[str, Any]:
    """Return latest sensor readings, calculated/actual servo angles, MQTT status, and ESP32 availability."""
    return _get_mqtt_client(request).get_window_status()


@app.post("/control")
async def control_window(payload: WindowControlRequest, request: Request) -> dict[str, Any]:
    """Switch window mode or publish a manual servo angle command to the ESP32."""
    mqtt_client = _get_mqtt_client(request)
    try:
        updated = await asyncio.to_thread(
            mqtt_client.control_window,
            payload.mode,
            payload.angle,
            payload.command,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_CONTENT, detail=str(exc)) from exc
    except MQTTNotConnectedError as exc:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail=str(exc)) from exc
    except MQTTPublishError as exc:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=str(exc)) from exc

    return updated


@app.get("/mqtt/status")
async def mqtt_status(request: Request) -> dict[str, Any]:
    """Return MQTT connection status along with latest window telemetry and device availability."""
    return _get_mqtt_client(request).get_status()


@app.post("/mqtt/publish")
async def mqtt_publish(payload: PublishRequest, request: Request) -> dict[str, Any]:
    """Publish a message to MQTT without blocking the FastAPI event loop."""
    topic = payload.topic.strip()
    if not topic:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
            detail="Topic must not be blank.",
        )

    mqtt_client = _get_mqtt_client(request)
    try:
        result = await asyncio.to_thread(mqtt_client.publish, topic, payload.message)
    except MQTTNotConnectedError as exc:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail=str(exc)) from exc
    except MQTTPublishError as exc:
        raise HTTPException(status_code=status.HTTP_502_BAD_GATEWAY, detail=str(exc)) from exc

    return {
        "status": "published",
        **result,
    }


@app.get("/mqtt/messages")
async def mqtt_messages(request: Request) -> dict[str, Any]:
    """Return MQTT messages received by FastAPI during the current session."""
    messages = _get_mqtt_client(request).get_messages()
    return {
        "count": len(messages),
        "messages": messages,
    }
