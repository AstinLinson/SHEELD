#include <Arduino.h>
#include <Wire.h>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLEUtils.h>
#include <BLE2902.h>
#include "Config.h"
#include "SensorManager.h"
#include "BaselineScanner.h"
#include "DeltaEngine.h"
#include "TinyMLEngine.h"
#include "AlertManager.h"
#include "AccelMonitor.h"

// ---------------------------------------------------------------
// Nordic UART Service (NUS) - Standard BLE serial profile
// Works with: Serial Bluetooth Terminal, nRF Connect, BLE Scanner
// ---------------------------------------------------------------
#define BLE_DEVICE_NAME     "SHEELD_Device"
#define NUS_SERVICE_UUID    "6E400001-B5A3-F393-E0A9-E50E24DCCA9E"
#define NUS_TX_CHAR_UUID    "6E400003-B5A3-F393-E0A9-E50E24DCCA9E"  // ESP32 → Phone (Notify)
#define NUS_RX_CHAR_UUID    "6E400002-B5A3-F393-E0A9-E50E24DCCA9E"  // Phone → ESP32 (Write, unused)

// --- Global Modules ---
SensorManager   sensorManager;
BaselineScanner baselineScanner;
DeltaEngine     deltaEngine;
TinyMLEngine    mlEngine;
AlertManager    alertManager;
AccelMonitor    accelMonitor;

// --- BLE State ---
BLEServer*          bleServer         = nullptr;
BLECharacteristic*  txCharacteristic  = nullptr;
bool                deviceConnected   = false;
bool                prevConnected     = false;

// --- BLE Connection Callbacks ---
class ServerCallbacks : public BLEServerCallbacks {
    void onConnect(BLEServer* pServer) override {
        deviceConnected = true;
        Serial.println("[BLE] Client connected.");
    }
    void onDisconnect(BLEServer* pServer) override {
        deviceConnected = false;
        Serial.println("[BLE] Client disconnected. Restarting advertising...");
    }
};

// --- Shared Sensor State ---
int   g_rf         = 0;
float g_temp       = 0.0;
float g_confidence = 0.0;
bool  g_isAlert    = false;
bool  g_scanning   = false;

unsigned long lastSensorPoll = 0;
unsigned long lastBLESend    = 0;

// ---------------------------------------------------------------
// Send a formatted line over BLE UART (max 512 bytes per notify)
// ---------------------------------------------------------------
void bleSend(const char* msg) {
    if (deviceConnected && txCharacteristic) {
        txCharacteristic->setValue((uint8_t*)msg, strlen(msg));
        txCharacteristic->notify();
    }
}

// ---------------------------------------------------------------
// setup()
// ---------------------------------------------------------------
void setup() {
    Serial.begin(115200);
    delay(1000);
    Serial.println("\n--- SHEELD Prototype Booting ---\n");

    // 1. Global I2C
    Serial.printf("I2C: SDA=%d SCL=%d\n", I2C_SDA_PIN, I2C_SCL_PIN);
    Wire.begin(I2C_SDA_PIN, I2C_SCL_PIN);
    delay(100);

    // 2. BLE Init
    Serial.printf("Starting BLE: %s\n", BLE_DEVICE_NAME);
    BLEDevice::init(BLE_DEVICE_NAME);

    bleServer = BLEDevice::createServer();
    bleServer->setCallbacks(new ServerCallbacks());

    // Create Nordic UART Service
    BLEService* service = bleServer->createService(NUS_SERVICE_UUID);

    // TX Characteristic (ESP32 → Phone, Notify)
    txCharacteristic = service->createCharacteristic(
        NUS_TX_CHAR_UUID,
        BLECharacteristic::PROPERTY_NOTIFY
    );
    txCharacteristic->addDescriptor(new BLE2902());

    // RX Characteristic (Phone → ESP32, Write — not used but required by NUS spec)
    service->createCharacteristic(
        NUS_RX_CHAR_UUID,
        BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR
    );

    service->start();

    // Start advertising
    BLEAdvertising* advertising = BLEDevice::getAdvertising();
    advertising->addServiceUUID(NUS_SERVICE_UUID);
    advertising->setScanResponse(true);
    advertising->setMinPreferred(0x06);
    BLEDevice::startAdvertising();
    Serial.println("BLE advertising started. Pair with 'SHEELD_Device'.");

    // 3. Detection modules
    sensorManager.init();
    mlEngine.init();
    alertManager.init();
    accelMonitor.init();

    // 4. Baseline Scan
    g_scanning = false;
    Serial.println("\nStarting baseline scan...\n");
    baselineScanner.reset();
    unsigned long scanStart = millis();

    while (millis() - scanStart < BASELINE_DURATION_MS) {
        SensorData data = sensorManager.readAll();
        baselineScanner.addReading(data);
        delay(SENSOR_POLL_RATE_MS);
    }

    baselineScanner.finalize();
    g_scanning = true;
    Serial.println("\n=== SCANNING MODE ===\n");
    bleSend("=== SHEELD ACTIVE ===\n");
}

// ---------------------------------------------------------------
// loop()
// ---------------------------------------------------------------
void loop() {
    unsigned long now = millis();

    // Re-advertise if client disconnected
    if (!deviceConnected && prevConnected) {
        delay(300);
        BLEDevice::startAdvertising();
        prevConnected = false;
    }
    if (deviceConnected && !prevConnected) {
        prevConnected = true;
        bleSend("=== SHEELD CONNECTED ===\n");
    }

    // Sensor polling
    if (now - lastSensorPoll >= SENSOR_POLL_RATE_MS) {
        lastSensorPoll = now;

        SensorData  currentData = sensorManager.readAll();
        accelMonitor.read();

        DeltaData  delta      = deltaEngine.calculateDelta(currentData, baselineScanner.getBaseline());
        Prediction prediction = mlEngine.classify(delta, currentData);

        // Update shared state
        g_rf         = currentData.rfAnalogValue;
        g_temp       = currentData.maxTemperature;
        g_confidence = delta.fusedConfidence;
        g_isAlert    = (prediction == Prediction::SUSPICIOUS);

        // Serial output
        Serial.printf("RF:%d | TEMP:%.1f | CONF:%.2f | %s\n",
            g_rf, g_temp, g_confidence,
            g_isAlert ? "ALERT" : "SAFE");

        if (g_isAlert) alertManager.triggerAlert();
    }

    // Send BLE JSON packet every 1 second
    if (now - lastBLESend >= 1000) {
        lastBLESend = now;

        // Compact single-line JSON — Flutter app parses this directly
        char json[220];
        snprintf(json, sizeof(json),
            "{\"device\":\"SHEELD\",\"status\":\"%s\",\"confidence\":%.3f,\"rf\":%d,\"temperature\":%.1f,\"scan\":\"%s\"}\n",
            g_isAlert ? "ALERT" : "SAFE",
            g_confidence,
            g_rf,
            g_temp,
            g_scanning ? "active" : "baseline"
        );
        bleSend(json);
    }

    alertManager.update();
}
