#ifndef THERMAL_SENSOR_H
#define THERMAL_SENSOR_H

#include "ISensor.h"
#include <Arduino.h>

class ThermalSensor : public ISensor {
private:
    float maxTemp;
    float avgTemp;
    bool errorState;
    bool isSimulated;

public:
    ThermalSensor(bool simulate = true);
    
    bool init() override;
    void read() override;
    bool hasError() const override;
    void handleError() override;

    float getMaxTemperature() const { return maxTemp; }
    float getAvgTemperature() const { return avgTemp; }
};

#endif // THERMAL_SENSOR_H
