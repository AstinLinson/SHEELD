#ifndef ALERT_MANAGER_H
#define ALERT_MANAGER_H

#include "Config.h"

class AlertManager {
private:
    bool isAlerting;
    unsigned long alertStartTime;

public:
    AlertManager();
    
    void init();
    
    // Trigger the physical alert mechanism (e.g. vibration motor)
    void triggerAlert();
    
    // Stop the alert
    void stopAlert();
    
    // Must be called in loop to handle non-blocking alerts (e.g. pulsing)
    void update();
};

#endif // ALERT_MANAGER_H
