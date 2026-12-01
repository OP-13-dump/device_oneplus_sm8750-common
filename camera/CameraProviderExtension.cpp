/*
 * Copyright (C) 2024 LibreMobileOS Foundation
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#include "CameraProviderExtension.h"

#include <fstream>

/*
 * The camera flash driver drives these LEDs through LED triggers
 * (torch0/1_trigger, switch2_trigger). Writing 0 to an LED's brightness
 * node detaches its trigger for good (led_trigger_remove()), after which
 * the camera HAL can no longer turn the torch or the flash on until reboot.
 *
 * So never write 0 and never touch the switch LEDs: the camera HAL turns
 * the torch on and off through its triggers, and we only retarget the
 * current of the torch LEDs while they are lit, which the qti flash driver
 * applies on the fly.
 */
static const std::string kTorchBrightnessPaths[] = {
    "/sys/devices/platform/soc/c42d000.qcom,spmi/spmi-0/0-01/c42d000.qcom,spmi:qcom,pm8550@1:qcom,flash_led@ee00/leds/led:torch_0/brightness",
    "/sys/devices/platform/soc/c42d000.qcom,spmi/spmi-0/0-01/c42d000.qcom,spmi:qcom,pm8550@1:qcom,flash_led@ee00/leds/led:torch_1/brightness",
};

// Torch brightness is the LED current in mA.
static constexpr int32_t kTorchDefaultLevel = 80;
static constexpr int32_t kTorchMaxLevel = 200;  // out of 500

static int32_t sTorchLevel = kTorchDefaultLevel;

/**
 * Write value to path and close file.
 */
template <typename T>
static void set(const std::string& path, const T& value) {
    std::ofstream file(path);
    file << value;
}

bool supportsTorchStrengthControlExt() {
    return true;
}

int32_t getTorchDefaultStrengthLevelExt() {
    return kTorchDefaultLevel;
}

int32_t getTorchMaxStrengthLevelExt() {
    return kTorchMaxLevel;
}

int32_t getTorchStrengthLevelExt() {
    // The LED reads 0 while the torch is off, so report the level we last set.
    return sTorchLevel;
}

void setTorchStrengthLevelExt(int32_t torchStrength, bool enabled) {
    if (torchStrength <= 0) return;
    if (torchStrength > kTorchMaxLevel) torchStrength = kTorchMaxLevel;

    sTorchLevel = torchStrength;

    // Off is handled by the camera HAL, the next turn on applies the level.
    if (!enabled) return;

    for (const auto& path : kTorchBrightnessPaths) {
        set(path, torchStrength);
    }
}
