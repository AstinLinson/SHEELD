#include "ThermalSensor.h"

ThermalSensor::ThermalSensor(bool simulate) : maxTemp(25.0), avgTemp(25.0), errorState(false), isSimulated(simulate) {}

bool ThermalSensor::init() {
    if (!isSimulated) {
        // Future MLX90640 initialization using Adafruit_MLX90640
        // mlx.begin(MLX90640_I2CADDR_DEFAULT, &Wire);
    }
    errorState = false;
    return true;
}

void ThermalSensor::read() {
    if (errorState) return;

    if (isSimulated) {
        // Simulate normal room temperature with minor fluctuations
        maxTemp = 25.0 + random(-10, 10) / 10.0;
        avgTemp = 24.5 + random(-5, 5) / 10.0;
    } else {
        // Future MLX90640 frame reading
        // float frame[32*24];
        // mlx.getFrame(frame);
        // Compute maxTemp and avgTemp from frame...
    }
}

bool ThermalSensor::hasError() const {
    return errorState;
}

void ThermalSensor::handleError() {
    Serial.println("Thermal Sensor Error...");
}
