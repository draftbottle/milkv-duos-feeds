# SPDX-License-Identifier: GPL-2.0-only
define Device/milk-v-duos-arm64
  DEVICE_VENDOR := milkv.io
  DEVICE_MODEL := milkv-duos
  # Mainline Linux 7.3 carries the Milk-V Duo S ARM64 board DTS.
  DEVICE_DTS_DIR := $(LINUX_DIR)/arch/arm64/boot/dts/sophgo
  DEVICE_DTS := sg2000-milkv-duo-s
endef
TARGET_DEVICES += milk-v-duos-arm64
