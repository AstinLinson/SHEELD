#ifndef CONFIG_H
#define CONFIG_H

// --- Hardware Pins ---
#define I2C_SDA_PIN     8  // MPU6050 and MLX90640
#define I2C_SCL_PIN     9
#define RF_SENSOR_PIN   34  // Analog pin for MCP6002
#define VIBRATION_PIN   14  // Output pin for vibration motor

// --- Timing Constants ---
#define BASELINE_DURATION_MS  5000  // Time spent gathering baseline on boot
#define SENSOR_POLL_RATE_MS   50    // Sensor read interval (20Hz)

// --- WiFi Access Point ---
#define WIFI_AP_SSID    "SHEELD_Device"
#define WIFI_AP_PASS    ""              // Open network - no password

#endif // CONFIG_H
