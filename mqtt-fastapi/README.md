# FastAPI ↔ Mosquitto MQTT Communication

Milestone 1 implementation verifying bidirectional MQTT communication between a **FastAPI** backend (using **Paho MQTT**), an existing **Eclipse Mosquitto** Windows service (`127.0.0.1:1883`), and a standalone **simulated ESP8266 IoT device**.

## Architecture

```text
FastAPI Backend (app/main.py)
    │
    │ Paho MQTT Client (app/mqtt_client.py)
    ▼
Mosquitto MQTT Broker (127.0.0.1:1883 - Existing Windows Service)
    │
    │ MQTT Communication
    ▼
Simulated IoT Device (simulator/device.py)
```

### MQTT Topics

- `test/device/telemetry`: Device publishes JSON telemetry (`device_id`, `temperature`, `humidity`, `status`). FastAPI subscribes and validates incoming payloads.
- `test/device/commands`: FastAPI publishes JSON commands (`device_id`, `command`) triggered via `POST /mqtt/publish`. Simulated device subscribes and executes commands (`LED_ON`, `LED_OFF`).
- `test/device/response`: Simulated device publishes command acknowledgments. FastAPI subscribes, validates, and stores responses.

## Project Structure & File Responsibilities

```text
mqtt-fastapi/
│
├── app/
│   ├── __init__.py       # Marks app as a Python package
│   ├── config.py         # Loads .env settings and validates runtime configuration
│   ├── mqtt_client.py    # Thread-safe Paho MQTT v2 client manager (connect, auto-reconnect, subscribe, publish, validate, buffer)
│   └── main.py           # FastAPI application, lifespan MQTT startup/shutdown, and REST endpoints
│
├── simulator/
│   └── device.py         # Independent simulated ESP8266 device (telemetry publisher & LED command handler)
│
├── requirements.txt      # Python dependencies (FastAPI, Uvicorn, Paho MQTT, python-dotenv, Pydantic)
├── .env.example          # Example environment variables for broker host/port and topic names
└── README.md             # Setup, architecture, and Windows CMD testing guide
```

## Windows CMD Testing Procedure

Open **Command Prompt (`cmd.exe`)** and run each step in order.

### Test 1: Verify Existing Mosquitto Service

Do **not** install or launch another `mosquitto` process. Verify the existing Windows service is running:

```cmd
sc query mosquitto
```

Confirm `STATE` shows `4  RUNNING`.

### Test 2: Create Virtual Environment & Install Dependencies

Navigate to `mqtt-fastapi`, create `.venv`, activate it, and install packages:

```cmd
cd /d D:\IETP\IETP-GROUP-49\mqtt-fastapi
python -m venv .venv
.venv\Scripts\activate.bat
pip install -r requirements.txt
```

*(Optional)* Copy `.env.example` to `.env` if you want to customize settings:

```cmd
copy .env.example .env
```

### Test 3: Start FastAPI Backend

In Terminal 1 (with `.venv` activated inside `D:\IETP\IETP-GROUP-49\mqtt-fastapi`):

```cmd
uvicorn app.main:app --reload
```

Expected output:
- FastAPI starts on `http://127.0.0.1:8000`.
- MQTT client connects to `127.0.0.1:1883`.
- Backend subscribes to `test/device/telemetry` and `test/device/response`.

### Test 4: Start the Simulated IoT Device

Open a **second** Command Prompt window and run:

```cmd
cd /d D:\IETP\IETP-GROUP-49\mqtt-fastapi
.venv\Scripts\activate.bat
python simulator\device.py
```

Expected result:
- Device connects to Mosquitto (`127.0.0.1:1883`) and subscribes to `test/device/commands`.
- Device publishes telemetry JSON to `test/device/telemetry`.
- Terminal 1 (FastAPI) logs the received and validated telemetry message.

### Test 5: Publish Commands (`LED_ON` / `LED_OFF`)

1. Open Swagger UI in your browser:
   `http://127.0.0.1:8000/docs`
2. Call `POST /mqtt/publish` with:

```json
{
  "topic": "test/device/commands",
  "message": {
    "device_id": "ESP8266_001",
    "command": "LED_ON"
  }
}
```

Or run via `curl` in a third Command Prompt window:

```cmd
curl -X POST "http://127.0.0.1:8000/mqtt/publish" -H "Content-Type: application/json" -d "{\"topic\":\"test/device/commands\",\"message\":{\"device_id\":\"ESP8266_001\",\"command\":\"LED_ON\"}}"
```

Expected result:
- FastAPI publishes the command to `test/device/commands`.
- Terminal 2 (simulated device) prints the received `LED_ON` command and updates simulated LED state to `ON`.
- Simulated device publishes an acknowledgment to `test/device/response`.
- Terminal 1 (FastAPI) receives, validates, and prints the acknowledgment.
- Calling `GET http://127.0.0.1:8000/mqtt/messages` returns all telemetry and acknowledgment messages received during the session.

### Additional Endpoints

- `GET /` — Welcome message and endpoint directory
- `GET /health` — Backend health and MQTT connection details
- `GET /mqtt/status` — Current MQTT connection status and subscriptions
- `GET /mqtt/messages` — Thread-safe list of received MQTT messages
