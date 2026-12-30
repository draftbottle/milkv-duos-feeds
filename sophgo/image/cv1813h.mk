# SPDX-License-Identifier: GPL-2.0-only
define Device/milk-v-duos-riscv64
  DEVICE_VENDOR := milkv.io
  DEVICE_MODEL := milkv-duos-riscv64
  # Mainline Linux 7.3 carries the Milk-V Duo S RISC-V board DTS.
  DEVICE_DTS_DIR := $(LINUX_DIR)/arch/riscv/boot/dts/sophgo
  DEVICE_DTS := sg2000-milkv-duo-s
endef
TARGET_DEVICES += milk-v-duos-riscv64
