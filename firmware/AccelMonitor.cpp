#include "AccelMonitor.h"
#include "Config.h"

AccelMonitor::AccelMonitor() : initialized(false), ax(0), ay(0), az(0), gx(0), gy(0), gz(0) {}

bool AccelMonitor::init() {
    Serial.println("Initializing AccelMonitor...");
    
    // Wire.begin() is now handled globally in setup()
    // Try default address, explicitly passing &Wire
    if (mpu.begin(0x68, &Wire)) {
        Serial.println("MPU6050 found at address 0x68");
        initialized = true;
    } else if (mpu.begin(0x69, &Wire)) {
        Serial.println("MPU6050 found at address 0x69");
        initialized = true;
    } else {
        Serial.println("MPU6050 failed to initialize! AccelMonitor will be disabled.");
        initialized = false;
        return false;
    }
    
    mpu.setAccelerometerRange(MPU6050_RANGE_8_G);
    mpu.setGyroRange(MPU6050_RANGE_500_DEG);
    mpu.setFilterBandwidth(MPU6050_BAND_21_HZ);
    
    return true;
}

void AccelMonitor::read() {
    if (!initialized) return;

    sensors_event_t a, g, temp;
    mpu.getEvent(&a, &g, &temp);

    ax = a.acceleration.x;
    ay = a.acceleration.y;
    az = a.acceleration.z;
    
    gx = g.gyro.x;
    gy = g.gyro.y;
    gz = g.gyro.z;
}
