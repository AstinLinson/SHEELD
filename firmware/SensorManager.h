#ifndef SENSOR_MANAGER_H
#define SENSOR_MANAGER_H

#include "Types.h"
#include "RFSensor.h"
#include "ThermalSensor.h"

// If DemoMode is enabled, swap real sensors for simulated ones
#include "DemoMode.h"
#ifdef DEMO_MODE
    // Using real sensors for now, but infrastructure is here
    // e.g. #include "SimulatedRFSensor.h"
#endif

class SensorManager {
private:
    RFSensor rf;
    ThermalSensor thermal;
    
    bool isInitialized;

public:
    SensorManager();
    
    // Initialize all sensors
    bool init();
    
    // Read from all sensors and return a unified snapshot
    SensorData readAll();
};

#endif // SENSOR_MANAGER_H
