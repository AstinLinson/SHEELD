#include "DeltaEngine.h"
#include <math.h>

DeltaEngine::DeltaEngine() {}

DeltaData DeltaEngine::calculateDelta(const SensorData& current, const BaselineStats& baseline) {
    DeltaData delta;
    
    // Simple absolute differences for RF and Thermal
    delta.rfDelta = current.rfAnalogValue - baseline.mean.rfAnalogValue;
    delta.thermalDelta = current.maxTemperature - baseline.mean.maxTemperature; // Focus on heat spikes

    // Sigma-based confidence scoring
    float rfSigma = (baseline.rfStdDev > 0.01) ? abs(delta.rfDelta) / baseline.rfStdDev : 0.0;
    float thermalSigma = (baseline.thermalStdDev > 0.01) ? abs(delta.thermalDelta) / baseline.thermalStdDev : 0.0;

    // Map sigma to 0.0-1.0 confidence (3-sigma = 1.0)
    delta.rfConfidence = constrain(rfSigma / 3.0, 0.0, 1.0);
    delta.thermalConfidence = constrain(thermalSigma / 3.0, 0.0, 1.0);

    // Weighted fusion (RF is primary for hidden camera detection)
    delta.fusedConfidence = 0.6 * delta.rfConfidence + 0.4 * delta.thermalConfidence;

    // Basic heuristic anomaly check (backward compatibility)
    delta.hasAnomaly = (delta.fusedConfidence > 0.5);

    return delta;
}
