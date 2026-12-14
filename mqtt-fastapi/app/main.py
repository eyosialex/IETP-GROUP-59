"""FastAPI entrypoint and REST API endpoints for Mosquitto MQTT communication."""

import asyncio
from contextlib import asynccontextmanager
import logging
from typing import Any

from fastapi import FastAPI, HTTPException, Request, status
from pydantic import BaseModel, Field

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
    message: dict[str, Any] = Field(..., description="JSON message payload to publish")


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
    description="FastAPI backend communicating bidirectionally with Eclipse Mosquitto over MQTT.",
    lifespan=lifespan,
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
            "mqtt_status": "/mqtt/status",
            "mqtt_publish": "/mqtt/publish",
            "mqtt_messages": "/mqtt/messages",
            "docs": "/docs",
        },
    }


@app.get("/health")
async def health(request: Request) -> dict[str, Any]:
    """Return backend health information and MQTT broker connection status."""
    mqtt_status = _get_mqtt_client(request).get_status()
    return {
        "status": "healthy" if mqtt_status["connected"] else "degraded",
        "service": settings.app_name,
        "version": settings.app_version,
        "mqtt_connected": mqtt_status["connected"],
        "mqtt": mqtt_status,
    }


@app.get("/mqtt/status")
async def mqtt_status(request: Request) -> dict[str, Any]:
    """Return whether the MQTT client is currently connected to Mosquitto."""
    return _get_mqtt_client(request).get_status()


@app.post("/mqtt/publish")
async def mqtt_publish(payload: PublishRequest, request: Request) -> dict[str, Any]:
    """Publish a JSON message to Mosquitto without blocking the FastAPI event loop."""
    topic = payload.topic.strip()
    if not topic:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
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
