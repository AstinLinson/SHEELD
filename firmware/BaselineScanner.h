#ifndef BASELINE_SCANNER_H
#define BASELINE_SCANNER_H

#include "Types.h"

class BaselineScanner {
private:
    BaselineStats stats;
    bool isComplete;

    // Accumulators for averaging
    long count;
    
    float sumAccelX, sumAccelY, sumAccelZ;
    float sumGyroX, sumGyroY, sumGyroZ;
    long sumRF;
    float sumMaxTemp, sumAvgTemp;

    // Accumulators for variance (sum of squares of differences from the current mean)
    // Using a simplified two-pass approach or Welford's online algorithm. 
    // For simplicity in ESP32 without arrays, we can just use sum of squares: E[X^2] - (E[X])^2
    float sumSqAccel, sumSqRF, sumSqThermal;

public:
    BaselineScanner();

    // Start a new baseline accumulation
    void reset();

    // Add a single reading to the baseline accumulator
    void addReading(const SensorData& data);

    // Compute the final baseline average and standard deviation
    void finalize();

    // Check if baseline is ready
    bool isBaselineComplete() const { return isComplete; }

    // Get the computed baseline statistics
    BaselineStats getBaseline() const { return stats; }
};

#endif // BASELINE_SCANNER_H
