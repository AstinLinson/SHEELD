#ifndef ACCEL_MONITOR_H
#define ACCEL_MONITOR_H

#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>
#include <Wire.h>

class AccelMonitor {
private:
    Adafruit_MPU6050 mpu;
    bool initialized;

    float ax, ay, az;
    float gx, gy, gz;

public:
    AccelMonitor();
    
    // Initialize the MPU6050 independently
    bool init();
    
    // Read values if initialized (silently fails if not)
    void read();
    
    // Check if initialized
    bool isReady() const { return initialized; }

    // Accessors for IMU data
    float getAccelX() const { return ax; }
    float getAccelY() const { return ay; }
    float getAccelZ() const { return az; }
    
    float getGyroX() const { return gx; }
    float getGyroY() const { return gy; }
    float getGyroZ() const { return gz; }
};

#endif // ACCEL_MONITOR_H
