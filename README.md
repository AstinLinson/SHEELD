# SHEELD — Smart Hidden Electronic Equipment Locating Device

> AI-powered hidden camera & surveillance device detector using ESP32-S3 with BLE companion app.

## Architecture

```
ESP32-S3 (Firmware)          Flutter App (Mobile)
┌──────────────────┐         ┌──────────────────┐
│  RF Sensor       │         │  BLE Manager     │
│  Thermal Sensor  │──BLE──▶│  JSON Parser     │
│  DeltaEngine     │         │  Dashboard UI    │
│  TinyML Engine   │         │  Alert System    │
└──────────────────┘         └──────────────────┘
```

## Project Structure

```
SHEELD/
├── firmware/          # ESP32-S3 Arduino sketch
│   ├── SHEELD.ino     # Main firmware
│   ├── Config.h       # Pin definitions & constants
│   ├── SensorManager  # RF + Thermal sensor abstraction
│   ├── DeltaEngine    # Confidence scoring engine
│   ├── TinyMLEngine   # On-device ML classifier
│   ├── AlertManager   # Buzzer/LED alert control
│   └── AccelMonitor   # MPU6050 (optional, WIP)
│
└── mobile_app/        # Flutter BLE companion app
    └── lib/
        ├── main.dart
        ├── services/ble_manager.dart
        └── screens/dashboard_screen.dart
```

## Hardware

| Component | GPIO | Notes |
|-----------|------|-------|
| RF Antenna (Analog) | GPIO 4 | Analog read |
| MLX90640 Thermal | I2C SDA=8, SCL=9 | 32x24 thermal array |
| Buzzer | GPIO 5 | Alert output |
| LED | GPIO 6 | Status indicator |
| MPU6050 IMU | I2C 0x68 | Optional, WIP |

## BLE Protocol

ESP32 sends JSON packets at 1Hz over Nordic UART Service (NUS):

```json
{
  "device": "SHEELD",
  "status": "SAFE",
  "confidence": 0.13,
  "rf": 512,
  "temperature": 24.5,
  "scan": "active"
}
```

## Getting Started

### Firmware
1. Open `firmware/SHEELD.ino` in Arduino IDE
2. Select board: **ESP32-S3 Dev Module**
3. Upload to ESP32-S3

### Mobile App
1. Navigate to `mobile_app/`
2. Run `flutter pub get`
3. Connect Android phone via USB
4. Run `flutter run`

## License

MIT
