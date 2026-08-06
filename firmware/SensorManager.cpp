#include "SensorManager.h"
#include "DemoMode.h"
#include <Arduino.h>

SensorManager::SensorManager() : rf(SIMULATE_RF), thermal(SIMULATE_THERMAL) {
    // rf and thermal are initialized based on DemoMode.h
}

bool SensorManager::init() {
    bool success = true;

    // Initialize RF and Thermal only. IMU is now independent.
    if (!rf.init()) {
        Serial.println("RF Sensor failed to initialize");
        success = false;
    }

    if (!thermal.init()) {
        Serial.println("Thermal Sensor failed to initialize");
        success = false;
    }

    isInitialized = success;
    return success;
}

SensorData SensorManager::readAll() {
    if (!isInitialized) {
        Serial.println("Warning: SensorManager reading before successful init");
    }

    // Read mandatory sensors
    rf.read();
    thermal.read();

    // Pack into struct
    SensorData data;
    data.timestamp = millis();
    
    // IMU data is decoupled; default to zero
    data.accelX = 0.0;
    data.accelY = 0.0;
    data.accelZ = 0.0;
    
    data.gyroX = 0.0;
    data.gyroY = 0.0;
    data.gyroZ = 0.0;

    data.rfAnalogValue = rf.getRFValue();
    
    data.maxTemperature = thermal.getMaxTemperature();
    data.avgTemperature = thermal.getAvgTemperature();

    return data;
}
