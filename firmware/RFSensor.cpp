#include "RFSensor.h"

RFSensor::RFSensor(bool simulate) : rfValue(0), errorState(false), isSimulated(simulate) {}

bool RFSensor::init() {
    if (!isSimulated) {
        pinMode(RF_SENSOR_PIN, INPUT);
    }
    errorState = false;
    return true;
}

void RFSensor::read() {
    if (errorState) return;

    if (isSimulated) {
        // Return a simulated baseline value with slight noise
        rfValue = 512 + random(-10, 10);
    } else {
        // Read actual analog value from MCP6002 circuit
        rfValue = analogRead(RF_SENSOR_PIN);
    }
}

bool RFSensor::hasError() const {
    return errorState;
}

void RFSensor::handleError() {
    Serial.println("RF Sensor Error...");
}
