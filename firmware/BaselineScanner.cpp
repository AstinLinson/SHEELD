#include "BaselineScanner.h"
#include <Arduino.h>

BaselineScanner::BaselineScanner() {
    reset();
}

void BaselineScanner::reset() {
    isComplete = false;
    count = 0;
    
    sumAccelX = sumAccelY = sumAccelZ = 0;
    sumGyroX = sumGyroY = sumGyroZ = 0;
    sumRF = 0;
    sumMaxTemp = sumAvgTemp = 0;

    sumSqAccel = 0;
    sumSqRF = 0;
    sumSqThermal = 0;
}

void BaselineScanner::addReading(const SensorData& data) {
    if (isComplete) return;

    sumAccelX += data.accelX;
    sumAccelY += data.accelY;
    sumAccelZ += data.accelZ;
    
    sumGyroX += data.gyroX;
    sumGyroY += data.gyroY;
    sumGyroZ += data.gyroZ;
    
    sumRF += data.rfAnalogValue;
    
    sumMaxTemp += data.maxTemperature;
    sumAvgTemp += data.avgTemperature;

    // Accumulate sum of squares for standard deviation (magnitude for accel)
    float accelMag = sqrt(pow(data.accelX, 2) + pow(data.accelY, 2) + pow(data.accelZ, 2));
    sumSqAccel += pow(accelMag, 2);
    sumSqRF += pow((float)data.rfAnalogValue, 2);
    sumSqThermal += pow(data.maxTemperature, 2);
    
    count++;
}

void BaselineScanner::finalize() {
    if (count == 0) return;

    stats.sampleCount = count;

    stats.mean.accelX = sumAccelX / count;
    stats.mean.accelY = sumAccelY / count;
    stats.mean.accelZ = sumAccelZ / count;
    
    stats.mean.gyroX = sumGyroX / count;
    stats.mean.gyroY = sumGyroY / count;
    stats.mean.gyroZ = sumGyroZ / count;
    
    stats.mean.rfAnalogValue = sumRF / count;
    
    stats.mean.maxTemperature = sumMaxTemp / count;
    stats.mean.avgTemperature = sumAvgTemp / count;

    // Calculate variance: E[X^2] - (E[X])^2
    float meanAccelMag = sqrt(pow(stats.mean.accelX, 2) + pow(stats.mean.accelY, 2) + pow(stats.mean.accelZ, 2));
    float varAccel = (sumSqAccel / count) - pow(meanAccelMag, 2);
    float varRF = (sumSqRF / count) - pow((float)stats.mean.rfAnalogValue, 2);
    float varThermal = (sumSqThermal / count) - pow(stats.mean.maxTemperature, 2);

    // Standard deviation is sqrt of variance (ensure no negative values due to float precision)
    stats.accelStdDev = sqrt(max(0.0f, varAccel));
    stats.rfStdDev = sqrt(max(0.0f, varRF));
    stats.thermalStdDev = sqrt(max(0.0f, varThermal));

    // Fallback if stddev is too small (prevents divide-by-zero later)
    if (stats.accelStdDev < 0.01) stats.accelStdDev = 0.01;
    if (stats.rfStdDev < 1.0) stats.rfStdDev = 1.0;
    if (stats.thermalStdDev < 0.1) stats.thermalStdDev = 0.1;

    isComplete = true;
    
    Serial.println("Baseline Scan Complete.");
    Serial.printf("Baseline RF: %d +/- %.2f\n", stats.mean.rfAnalogValue, stats.rfStdDev);
    Serial.printf("Baseline Temp: %.2f +/- %.2f\n", stats.mean.maxTemperature, stats.thermalStdDev);
}
