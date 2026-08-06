#ifndef TINYML_ENGINE_H
#define TINYML_ENGINE_H

#include "Types.h"

class TinyMLEngine {
private:
    bool isInitialized;
    
    // Future TFLite integration variables:
    // tflite::MicroErrorReporter micro_error_reporter;
    // tflite::ErrorReporter* error_reporter;
    // const tflite::Model* model;
    // tflite::MicroInterpreter* interpreter;
    // TfLiteTensor* input;
    // TfLiteTensor* output;
    // uint8_t tensor_arena[8192]; // Adjust size based on model

public:
    TinyMLEngine();
    
    // Initialize the TFLite interpreter and load model
    bool init();
    
    // Run inference on the delta data and raw IMU data
    Prediction classify(const DeltaData& delta, const SensorData& current);
};

#endif // TINYML_ENGINE_H
