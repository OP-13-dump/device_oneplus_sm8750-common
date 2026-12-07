/*
 * SPDX-FileCopyrightText: 2024-2026 The LineageOS Project
 * SPDX-License-Identifier: Apache-2.0
 *
 * Bridges QTI Power HAL's MODE_EXT C++ hooks to Dodge-CLO's Rust power
 * extension (Battery Saver caps, game loading boost, idle CPU limits,
 * charger & subsys_radio screen notifications) and OPlus DT2W via IOplusTouch.
 */

#include <aidl/android/hardware/power/Boost.h>
#include <aidl/android/hardware/power/Mode.h>
#include <aidl/vendor/oplus/hardware/touch/IOplusTouch.h>

#include <android-base/logging.h>
#include <android/binder_manager.h>

#include <OplusTouchConstants.h>

#include <cstdint>
#include <cstdlib>
#include <memory>
#include <string>

using aidl::android::hardware::power::Boost;
using aidl::android::hardware::power::Mode;
using aidl::vendor::oplus::hardware::touch::IOplusTouch;

extern "C" {
bool power_ext_rs_is_mode_supported(int32_t mode, bool* out_supported);
bool power_ext_rs_set_mode(int32_t mode, bool enabled);
void power_ext_rs_set_boost(int32_t boost, int32_t duration_ms);
}

namespace {

bool setDoubleTapToWake(bool enabled) {
    const std::string instance = std::string() + IOplusTouch::descriptor + "/default";
    std::shared_ptr<IOplusTouch> oplusTouch = IOplusTouch::fromBinder(
            ndk::SpAIBinder(AServiceManager_waitForService(instance.c_str())));
    if (!oplusTouch) {
        LOG(ERROR) << "DT2W: " << instance << " is not available";
        return false;
    }

    std::string tmp;
    int contents = 0;
    if (oplusTouch
                ->touchReadNodeFile(OplusTouchConstants::DEFAULT_TP_IC_ID,
                                    OplusTouchConstants::DOUBLE_TAP_INDEP_NODE, &tmp)
                .isOk()) {
        char* end = nullptr;
        long value = strtol(tmp.c_str(), &end, 16);
        if (end != tmp.c_str()) {
            contents = static_cast<int>(value);
        }
    }

    if (enabled) {
        contents |= OplusTouchConstants::DOUBLE_TAP_GESTURE;
    } else {
        contents &= ~OplusTouchConstants::DOUBLE_TAP_GESTURE;
    }

    int ret = 0;
    oplusTouch->touchWriteNodeFile(OplusTouchConstants::DEFAULT_TP_IC_ID,
                                   OplusTouchConstants::DOUBLE_TAP_ENABLE_NODE, "1", &ret);
    oplusTouch->touchWriteNodeFile(OplusTouchConstants::DEFAULT_TP_IC_ID,
                                   OplusTouchConstants::DOUBLE_TAP_INDEP_NODE,
                                   std::to_string(contents), &ret);
    LOG(INFO) << "DT2W " << (enabled ? "on" : "off") << ", gestures " << contents;
    return true;
}

}  // namespace

#ifdef LIBPERFMGR_EXT
namespace aidl::google::hardware::power::impl::pixel {
#else
namespace aidl::android::hardware::power::impl {
#endif

bool isDeviceSpecificModeSupported(Mode type, bool* _aidl_return) {
    if (type == Mode::DOUBLE_TAP_TO_WAKE) {
        *_aidl_return = true;
        return true;
    }
    return power_ext_rs_is_mode_supported(static_cast<int32_t>(type), _aidl_return);
}

bool setDeviceSpecificMode(Mode type, bool enabled) {
    if (type == Mode::DOUBLE_TAP_TO_WAKE) {
        return setDoubleTapToWake(enabled);
    }
    return power_ext_rs_set_mode(static_cast<int32_t>(type), enabled);
}

void setDeviceSpecificBoost(Boost type, int32_t durationMs) {
    power_ext_rs_set_boost(static_cast<int32_t>(type), durationMs);
}

}  // namespace
