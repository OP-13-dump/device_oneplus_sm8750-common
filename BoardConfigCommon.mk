#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

COMMON_PATH := device/oneplus/sm8750-common

# A/B
AB_OTA_UPDATER := true

AB_OTA_PARTITIONS += \
    boot \
    dtbo \
    init_boot \
    odm \
    product \
    recovery \
    system \
    system_dlkm \
    system_ext \
    vbmeta \
    vbmeta_system \
    vbmeta_vendor \
    vendor \
    vendor_boot \
    vendor_dlkm

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := generic
TARGET_CPU_VARIANT_RUNTIME := oryon

# Audio
AUDIO_FEATURE_ENABLED_DLKM := true
AUDIO_FEATURE_ENABLED_EXTENDED_COMPRESS_FORMAT := true
AUDIO_FEATURE_ENABLED_GKI := true
AUDIO_FEATURE_ENABLED_INSTANCE_ID := true
AUDIO_FEATURE_ENABLED_MCS := true
AUDIO_FEATURE_ENABLED_SVA_MULTI_STAGE := true
BOARD_SUPPORTS_OPENSOURCE_STHAL := true
BOARD_SUPPORTS_SOUND_TRIGGER := true
BOARD_USES_ALSA_AUDIO := true

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := sun

# Build
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_VINTF_PRODUCT_COPY_FILES := true

# Charging control
TARGET_HEALTH_CHARGING_CONTROL_CHARGING_PATH := /sys/class/oplus_chg/battery/mmi_charging_enable

# Boot
BOARD_BOOT_HEADER_VERSION := 4
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOT_HEADER_VERSION)
BOARD_RAMDISK_USE_LZ4 := true

# DTB / DTBO
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_USES_QCOM_MERGE_DTBS_SCRIPT := true
TARGET_NEEDS_DTBOIMAGE := true

# Properties
TARGET_ODM_PROP += $(COMMON_PATH)/properties/odm.prop
TARGET_PRODUCT_PROP += $(COMMON_PATH)/properties/product.prop
TARGET_SYSTEM_EXT_PROP += $(COMMON_PATH)/properties/system_ext.prop
TARGET_VENDOR_PROP += $(COMMON_PATH)/properties/vendor.prop

# Filesystem
TARGET_FS_CONFIG_GEN += $(COMMON_PATH)/config.fs

# Init
TARGET_INIT_VENDOR_LIB := //$(COMMON_PATH):libinit_oplus

# Init Boot
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_MKBOOTIMG_INIT_ARGS += --header_version $(BOARD_INIT_BOOT_HEADER_VERSION)

# Kernel
BOARD_BOOTCONFIG := \
    androidboot.hardware=qcom \
    androidboot.hypervisor.protected_vm.supported=true \
    androidboot.load_modules_parallel=true \
    androidboot.memcg=1 \
    androidboot.serialconsole=0 \
    androidboot.usbcontroller=a600000.dwc3 \
    androidboot.vendor.qspa=true

BOARD_KERNEL_CMDLINE := \
    binder.impl=rust \
    console=ttynull \
    log_buf_len=2M \
    nohugevmalloc \
    nosoftlockup \
    qcom_geni_serial.con_enabled=0 \
    sched_proxy_exec=1 \
    sysctl.kernel.firmware_config.force_sysfs_fallback=1

BOARD_USES_GENERIC_KERNEL_IMAGE := true
BOARD_KERNEL_BASE := 0x00000000
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_IMAGE_NAME := Image

# Kernel: android17-6.18.
# By default the ROM takes the kernel from device/oneplus/sm8750-kernel, a
# prebuilt made by this same inline build (see extract.sh there). When the
# kernel sources are present (vendorsetup.sh clones them on request), it is
# built inline instead; SM8750_KERNEL_PREBUILT=true|false forces either.
SM8750_KP := kernel/oneplus/sm8750-618
SM8750_KERNEL_PLATFORM := $(SM8750_KP)/kernel_platform
SM8750_MODULES := $(SM8750_KP)/vendor/oplus/sm8750-modules
SM8750_KERNEL_DIR := device/oneplus/sm8750-kernel

SM8750_KERNEL_PREBUILT ?= $(if $(wildcard $(SM8750_KERNEL_PLATFORM)/common/Makefile),false,true)

# $(1): a module list in this tree, comments and blank lines ignored
sm8750-module-list = $(strip $(shell sed 's/#.*$$//;/^$$/d' $(1)))

ifeq ($(SM8750_KERNEL_PREBUILT),true)

TARGET_KERNEL_VERSION := 6.18
TARGET_PREBUILT_KERNEL := $(SM8750_KERNEL_DIR)/Image
TARGET_PREBUILT_KERNEL_HEADERS := $(SM8750_KERNEL_DIR)/kernel-uapi-headers.tar.gz
BOARD_PREBUILT_DTBIMAGE_DIR := $(SM8750_KERNEL_DIR)/dtbs
BOARD_PREBUILT_DTBOIMAGE := $(SM8750_KERNEL_DIR)/dtbo.img

# The modules were stripped and signed by the inline build; stripping them
# again drops the signatures. vendor_ramdisk takes the recovery set, as
# BOOT_KERNEL_MODULES does inline.
BOARD_DO_NOT_STRIP_VENDOR_MODULES := true
BOARD_DO_NOT_STRIP_VENDOR_RAMDISK_MODULES := true
BOARD_DO_NOT_STRIP_RECOVERY_MODULES := true
BOARD_SYSTEM_KERNEL_MODULES := $(wildcard $(SM8750_KERNEL_DIR)/system_dlkm/*.ko)
BOARD_VENDOR_KERNEL_MODULES := $(wildcard $(SM8750_KERNEL_DIR)/modules/*.ko)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES := \
    $(addprefix $(SM8750_KERNEL_DIR)/modules/,$(call sm8750-module-list,$(COMMON_PATH)/modules.load.recovery))

else # !SM8750_KERNEL_PREBUILT

# Built inline from the kernel_platform layout of
# kernel_build_script 6.12 (cloned by vendorsetup.sh under SM8750_KP).
# common is the GKI kernel; soc-repo, the Qualcomm drivers, joins its Kconfig
# through KCONFIG_EXT_PREFIX and builds as one external module tree. The
# sm8750-modules Kbuild files are generated from Kleaf's DDK build
# (scripts/inline/gen_kbuild.py); modules.list keeps them in dependency order.
TARGET_KERNEL_SOURCE := $(SM8750_KERNEL_PLATFORM)/common
TARGET_KERNEL_CONFIG := \
    gki_defconfig \
    vendor/sun_perf_inline.config

# Rust (ashmem, binder) needs a clang at least as new as rustc's LLVM for LTO.
# BINDGEN must be a plain path (Kconfig checks it with command -v); make
# exports LIBCLANG_PATH from its command line, so bindgen loads this clang's
# libclang rather than the host's.
TARGET_KERNEL_CLANG_VERSION := r584948
# Recursive: BUILD_TOP is only set later, by vendor/neoteric BoardConfigKernel.mk.
TARGET_KERNEL_ADDITIONAL_FLAGS = \
    KCONFIG_EXT_PREFIX=../soc-repo/ \
    KBUILD_INTREE_MODULES_LIST=$(BUILD_TOP)/$(SM8750_KERNEL_PLATFORM)/soc-repo/modules-lists/modules.list.gki.sun \
    KCFLAGS=-D__ANDROID_COMMON_KERNEL__ \
    RUSTC=$(BUILD_TOP)/prebuilts/rust-toolchain/linux-x86/$(RUST_AOSP_PREBUILTS_VERSION)/bin/rustc \
    BINDGEN=$(BUILD_TOP)/prebuilts/clang-tools/linux-x86/bin/bindgen \
    LIBCLANG_PATH=$(BUILD_TOP)/prebuilts/clang/host/linux-x86/clang-$(TARGET_KERNEL_CLANG_VERSION)/lib

TARGET_KERNEL_EXT_MODULE_ROOT := $(SM8750_KP)
# soc-repo and oplus/{boot,ufs_oplus_dbg} have a mutual symbol dependency
# (oplus_bsp_boot_projectinfo -> qcom_smem_get; msm_memshare/ufs-qcom ->
# oplusboot/ufs-oplus-dbg). Build soc-repo once to emit its Module.symvers,
# build those three oplus packages, then re-run soc-repo (2s relink) with
# strict modpost and real CRCs before building the rest of sm8750-modules.
SM8750_EARLY_MODULES := \
    oplus/kernel/boot \
    oplus/kernel/device_info/device_info \
    oplus/kernel/storage/storage_feature_in_module/common/ufs_oplus_dbg
TARGET_KERNEL_EXT_MODULES := \
    kernel_platform/soc-repo:kbuild \
    $(addprefix vendor/oplus/sm8750-modules/,$(addsuffix :kbuild,$(SM8750_EARLY_MODULES))) \
    kernel_platform/soc-repo:kbuild \
    $(addprefix vendor/oplus/sm8750-modules/,$(addsuffix :kbuild, \
        $(filter-out $(SM8750_EARLY_MODULES),$(shell sed 's/#.*$$//;/^$$/d' $(SM8750_MODULES)/scripts/inline/modules.list))))

# Match the Kleaf module names expected by modules.load.
TARGET_MODULE_ALIASES := \
    cpu_mpam_drv.ko:cpu_mpam.ko \
    mpam_drv.ko:mpam.ko \
    msm_performance_drv.ko:msm_performance.ko \
    slc_mpam_drv.ko:slc_mpam.ko

# Built, but not shipped:
# - qti-battery-charger and video export the same symbols as oplus_chg_v2 and
#   msm_video. Shipping them lets depmod resolve camera, flash LEDs and haptics
#   to qti-battery-charger, which then blocks oplus_chg_v2 from loading (no
#   battery). The ROM uses neither.
# - qcom_smmu_v2_v3_dispatcher and virtio_block: soc-repo builds them, Kleaf
#   does not ship them.
# - oplus_mdmrst: dropped on 6.18 (remoteproc modem reset reason removed).
TARGET_KERNEL_MODULES_EXCLUDE := \
    oplus_mdmrst.ko \
    qcom_smmu_v2_v3_dispatcher.ko \
    qti-battery-charger.ko \
    video.ko \
    virtio_block.ko

SYSTEM_KERNEL_MODULES := $(notdir $(call sm8750-module-list,$(SM8750_KERNEL_PLATFORM)/soc-repo/modules-lists/modules.list.gki.sun))
BOOT_KERNEL_MODULES := $(call sm8750-module-list,$(COMMON_PATH)/modules.load.recovery)

endif # SM8750_KERNEL_PREBUILT

# Kernel modules
# system_dlkm carries every GKI module common builds (the in-tree list), as
# the GKI build does; modules.load.system_dlkm is what loads at boot. Some of
# the rest are dependencies of loaded ones (pwrseq-core, netfs).
# The module lists below are shared by both kernel paths.
BOARD_SYSTEM_KERNEL_MODULES_LOAD := $(call sm8750-module-list,$(COMMON_PATH)/modules.load.system_dlkm)

BOARD_VENDOR_KERNEL_MODULES_LOAD := $(call sm8750-module-list,$(COMMON_PATH)/modules.load)
BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE := $(COMMON_PATH)/modules.blocklist.vendor_dlkm

BOARD_VENDOR_RAMDISK_KERNEL_MODULES_LOAD := \
    $(call sm8750-module-list,$(COMMON_PATH)/modules.list.msm.sun)
BOARD_VENDOR_RAMDISK_KERNEL_MODULES_BLOCKLIST_FILE := $(BOARD_VENDOR_KERNEL_MODULES_BLOCKLIST_FILE)
BOARD_VENDOR_RAMDISK_RECOVERY_KERNEL_MODULES_LOAD := $(call sm8750-module-list,$(COMMON_PATH)/modules.load.recovery)

# Platform
BOARD_USES_QCOM_HARDWARE := true
TARGET_BOARD_PLATFORM := sun
TARGET_USES_SMMU_PROXY := true

# Metadata
BOARD_USES_METADATA_PARTITION := true

# Partitions
BOARD_PRODUCTIMAGE_MINIMAL_PARTITION_RESERVED_SIZE := false
BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_DTBOIMG_PARTITION_SIZE := 25165824
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_USERDATAIMAGE_PARTITION_SIZE := 233871900672
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600
BOARD_SYSTEMIMAGE_PARTITION_RESERVED_SIZE := 94371840
BOARD_PRODUCTIMAGE_PARTITION_RESERVED_SIZE := 2097152000
BOARD_SYSTEM_EXTIMAGE_PARTITION_RESERVED_SIZE := 157286400
BOARD_SYSTEMIMAGE_EXTFS_INODE_COUNT := -1
BOARD_PRODUCTIMAGE_EXTFS_INODE_COUNT := -1
BOARD_SYSTEM_EXTIMAGE_EXTFS_INODE_COUNT := -1
BOARD_ODMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEM_EXTIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEM_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_VENDOR_DLKMIMAGE_FILE_SYSTEM_TYPE := erofs
BOARD_ONEPLUS_DYNAMIC_PARTITIONS_PARTITION_LIST := odm product system system_dlkm system_ext vendor vendor_dlkm
BOARD_ONEPLUS_DYNAMIC_PARTITIONS_SIZE := $(shell echo $$(($(BOARD_SUPER_PARTITION_SIZE) - 4194304))) # (BOARD_SUPER_PARTITION_SIZE - "reasonable overhead of 4 MiB")
BOARD_SUPER_PARTITION_GROUPS := oneplus_dynamic_partitions
BOARD_FLASH_BLOCK_SIZE := 262144 # (BOARD_KERNEL_PAGESIZE * 64)
TARGET_COPY_OUT_ODM := odm
TARGET_COPY_OUT_PRODUCT := product
TARGET_COPY_OUT_SYSTEM_DLKM := system_dlkm
TARGET_COPY_OUT_SYSTEM_EXT := system_ext
TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_VENDOR_DLKM := vendor_dlkm

# Recovery
BOARD_EXCLUDE_KERNEL_FROM_RECOVERY_IMAGE := true
TARGET_RECOVERY_FSTAB := $(COMMON_PATH)/init/fstab.default
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# RIL
ENABLE_VENDOR_RIL_SERVICE := true

# Security
BOOT_SECURITY_PATCH := 2026-09-01
VENDOR_SECURITY_PATCH := $(BOOT_SECURITY_PATCH)

# SEPolicy
# QCOM policy first, hardware/oplus attaches attributes to its domains
TARGET_EXCLUDE_QCOM_SEPOLICY := true
include device/qcom/sepolicy_vndr/SEPolicy.mk
include device/qcom/common/sepolicy/SEPolicy.mk
QCOM_SEPOLICY_PATH := $(SEPOLICY_PATH)
SEPOLICY_PATH :=
include hardware/oplus/sepolicy/common/SEPolicy.mk
include hardware/oplus/sepolicy/qti/SEPolicy.mk
SEPOLICY_PATH := $(QCOM_SEPOLICY_PATH)
include $(COMMON_PATH)/sepolicy/SEPolicy.mk

# Graphics
SOONG_CONFIG_NAMESPACES += libui
SOONG_CONFIG_libui += legacy_graphicbuffer_abi
SOONG_CONFIG_libui_legacy_graphicbuffer_abi := true

# Power
TARGET_POWERHAL_MODE_EXT_LIB := libpower_ext_sm8750

# UFS
SOONG_CONFIG_NAMESPACES += ufsbsg
SOONG_CONFIG_ufsbsg += ufsframework
SOONG_CONFIG_ufsbsg_ufsframework := bsg

# Verified Boot
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3

BOARD_AVB_BOOT_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_BOOT_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_BOOT_ROLLBACK_INDEX_LOCATION := 4

BOARD_AVB_DTBO_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_DTBO_ALGORITHM := SHA256_RSA4096
BOARD_AVB_DTBO_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_DTBO_ROLLBACK_INDEX_LOCATION := 3

BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

BOARD_AVB_VBMETA_SYSTEM := system system_dlkm system_ext product
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

BOARD_AVB_VBMETA_VENDOR := odm vendor vendor_dlkm
BOARD_AVB_VBMETA_VENDOR_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_VENDOR_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_VENDOR_ROLLBACK_INDEX_LOCATION := 5

BOARD_AVB_VENDOR_BOOT_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VENDOR_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VENDOR_BOOT_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VENDOR_BOOT_ROLLBACK_INDEX_LOCATION := 6

# WiFi
BOARD_WPA_SUPPLICANT_PRIVATE_LIB_EVENT := "ON"
WIFI_HIDL_FEATURE_AWARE := true
WIFI_HIDL_FEATURE_DUAL_INTERFACE := true

# Include the proprietary files BoardConfig.
include vendor/oneplus/sm8750-common/BoardConfigVendor.mk
