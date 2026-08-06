#ifndef DELTA_ENGINE_H
#define DELTA_ENGINE_H

#include "Types.h"

class DeltaEngine {
public:
    DeltaEngine();

    // Compares current data against the baseline statistics to produce DeltaData with confidence scores
    DeltaData calculateDelta(const SensorData& current, const BaselineStats& baseline);
};

#endif // DELTA_ENGINE_H
