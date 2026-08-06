#ifndef TYPES_H
#define TYPES_H

#include <Arduino.h>

// Struct representing a single snapshot of all sensor data
struct SensorData {
    uint32_t timestamp; // millis() at capture time
    
    // IMU Data
    float accelX, accelY, accelZ;
    float gyroX, gyroY, gyroZ;
    
    // RF Data
    int rfAnalogValue;

    // Thermal Data (Simplified for prototype)
    float maxTemperature;
    float avgTemperature;
};

// Struct representing the computed baseline statistics
struct BaselineStats {
    SensorData mean;
    float rfStdDev;
    float thermalStdDev;
    float accelStdDev;
    long sampleCount;
};

// Struct representing the delta (anomaly) between current reading and baseline
struct DeltaData {
    int rfDelta;
    float thermalDelta;
    
    float rfConfidence;
    float thermalConfidence;
    float fusedConfidence;
    
    bool hasAnomaly;
};

enum class Prediction {
    SAFE,
    SUSPICIOUS
};

#endif // TYPES_H
