# FastAPI ↔ Mosquitto / Wokwi ESP32 Window Facade MQTT Integration

Bidirectional MQTT communication between the **FastAPI** backend (using **Paho MQTT**), the local **Eclipse Mosquitto** Windows service (`D:\Mosquitto`, port `1883`), and the **Wokwi ESP32 Window Facade** simulation (or the local Python simulator).

## Architecture

```text
FastAPI Backend (app/main.py)
    │
    │ Paho MQTT Client (app/mqtt_client.py)
    ▼
Local Mosquitto (127.0.0.1:1883) ◄──[optional Mosquitto bridge]──► broker.emqx.io:1883
                                                                        ▲
                                                                        │ MQTT (Wi-Fi: Wokwi-GUEST)
                                                                        ▼
                                                             Wokwi ESP32 Window Facade
                                                        (DHT22 + Light Sensor + Servo Motor)
```

> **Note for Browser-Based Wokwi Simulations:**
> Wokwi runs in the cloud and cannot connect directly to `127.0.0.1:1883` on Windows. Keep FastAPI on `127.0.0.1:1883` by adding a Mosquitto bridge in `D:\Mosquitto\mosquitto.conf` to `broker.emqx.io:1883` (or set `MQTT_BROKER_HOST=broker.emqx.io` in `mqtt-fastapi/.env` to connect FastAPI directly to `broker.emqx.io`).

### MQTT Topics & Message Formats

- `windowfacade/sensors` (ESP32 → FastAPI):
  ```json
  {
    "temperature": 28.5,
    "humidity": 60,
    "light": 1500
  }
  ```
- `windowfacade/servo/set` (FastAPI → ESP32):
  Plain integer servo angle string `"0"`–`"180"` (matches `message.toInt()` in `sketch.ino`).
- `windowfacade/status` (ESP32 → FastAPI):
  Actual servo position confirmation as `"0"`–`"180"` (also accepts `"online"` / `"offline"` or structured JSON status).

### Automatic Window Regulation Formula

When in `automatic` mode, each valid sensor reading calculates the servo angle using **only temperature and light** (higher temperature opens the window further; higher light reduces the opening angle to limit excessive sunlight):

```text
temp_score     = clamp((temperature - 20) / 20, 0, 1)
light_score    = 1 - clamp(light / 4095, 0, 1)
combined_score = (0.7 * temp_score) + (0.3 * light_score)
servo_angle    = round(combined_score * 180)
```

The resulting `servo_angle` (`0`–`180`) is stored and published to `windowfacade/servo/set`.

## Connecting Wokwi (`broker.emqx.io`) to Local `D:\Mosquitto`

### Option A: Mosquitto Bridge (Preserves FastAPI on `127.0.0.1:1883`)

Add to `D:\Mosquitto\mosquitto.conf` and restart the `mosquitto` service:

```conf
connection emqx-wokwi-bridge
address broker.emqx.io:1883
topic windowfacade/# both 0
cleansession true
try_private false
notifications false
```

### Option B: Point FastAPI Directly to `broker.emqx.io`

Create `mqtt-fastapi/.env`:

```env
MQTT_BROKER_HOST=broker.emqx.io
MQTT_BROKER_PORT=1883
```

## API Endpoints

- `GET /` — Welcome message and endpoint directory
- `GET /health` — Backend health, MQTT connection status, and window summary
- `GET /status` — Latest temperature, humidity, light, calculated angle, target angle, actual servo position, mode, movement status, MQTT connection status, and ESP32 availability
- `POST /control` — Switch mode (`automatic` / `manual`) or send manual servo angle (`0`–`180`) / shorthand (`open`, `close`)
- `GET /mqtt/status` — MQTT connection status + latest sensor/servo/availability summary
- `POST /mqtt/publish` — Publish JSON or scalar message to any MQTT topic
- `GET /mqtt/messages` — Thread-safe list of received MQTT messages with validation status

## Windows CMD Testing Procedure

1. Start FastAPI inside `D:\IETP\IETP-GROUP-49\mqtt-fastapi` (bind to `0.0.0.0` so a phone on the same Wi-Fi can connect):
   ```cmd
   .venv\Scripts\activate.bat
   uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
   ```
2. Start either your **Wokwi ESP32 simulation** (on `broker.emqx.io:1883`) or the local simulator against Mosquitto:
   ```cmd
   python simulator\device.py
   ```
3. Check live state:
   ```cmd
   curl http://127.0.0.1:8000/status
   ```
4. Test manual window control (e.g., 45°):
   ```cmd
   curl -X POST "http://127.0.0.1:8000/control" -H "Content-Type: application/json" -d "{\"mode\":\"manual\",\"angle\":45}"
   ```
5. Switch back to automatic regulation:
   ```cmd
   curl -X POST "http://127.0.0.1:8000/control" -H "Content-Type: application/json" -d "{\"mode\":\"automatic\"}"
   ```
