#ifndef RF_SENSOR_H
#define RF_SENSOR_H

#include "ISensor.h"
#include <Arduino.h>
#include "Config.h"

class RFSensor : public ISensor {
private:
    int rfValue;
    bool errorState;
    bool isSimulated; // Toggle for simulation mode

public:
    RFSensor(bool simulate = true);
    
    bool init() override;
    void read() override;
    bool hasError() const override;
    void handleError() override;

    int getRFValue() const { return rfValue; }
};

#endif // RF_SENSOR_H
