#ifndef I_SENSOR_H
#define I_SENSOR_H

/**
 * Base interface for all sensors in the SHEELD architecture.
 * This allows swapping between simulated and real sensors easily.
 */
class ISensor {
public:
    virtual ~ISensor() {}

    // Initialize the sensor (e.g., start I2C, setup pins)
    // Returns true on success, false on failure.
    virtual bool init() = 0;

    // Read latest data from the sensor. 
    // Implementation should update its internal state.
    virtual void read() = 0;

    // Check if the sensor is in an error state
    virtual bool hasError() const = 0;

    // Attempt to recover or print error details
    virtual void handleError() = 0;
};

#endif // I_SENSOR_H
