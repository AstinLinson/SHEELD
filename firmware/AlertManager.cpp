#include "AlertManager.h"
#include <Arduino.h>

AlertManager::AlertManager() : isAlerting(false), alertStartTime(0) {}

void AlertManager::init() {
    pinMode(VIBRATION_PIN, OUTPUT);
    digitalWrite(VIBRATION_PIN, LOW);
}

void AlertManager::triggerAlert() {
    if (!isAlerting) {
        isAlerting = true;
        alertStartTime = millis();
        Serial.println(">>> ALERT TRIGGERED! <<<");
        digitalWrite(VIBRATION_PIN, HIGH);
    }
}

void AlertManager::stopAlert() {
    if (isAlerting) {
        isAlerting = false;
        digitalWrite(VIBRATION_PIN, LOW);
    }
}

void AlertManager::update() {
    if (isAlerting) {
        // Auto-turn off alert after 2 seconds for testing purposes
        if (millis() - alertStartTime > 2000) {
            stopAlert();
        }
    }
}
