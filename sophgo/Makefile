# SPDX-License-Identifier: GPL-2.0-only
#
# Copyright (C) 2022 Toco Technologies <info@toco.ae>
#
include $(TOPDIR)/rules.mk

BOARD:=sophgo
BOARDNAME:=Sophgo CV18xx
FEATURES:=ext4
KERNELNAME:=Image
SUBTARGETS:=cv1813h cv1813h_arm64
DEVICE_TYPE:=basic

# Use mainline Linux 7.3, which contains Milk-V Duo S ARM64 and RISC-V support.
KERNEL_PATCHVER:=7.3

include $(INCLUDE_DIR)/target.mk

# DHCPv6 client for the DHCP-configured LAN interface.
DEFAULT_PACKAGES += odhcp6c

# Standard OpenWrt web UI, DHCP/DNS, firewall and WiFi userspace.
DEFAULT_PACKAGES += luci dnsmasq firewall4 wpad-basic-mbedtls wifi-scripts iw iwinfo wireless-regdb kmod-aic8800
DEFAULT_PACKAGES += luci-i18n-base-zh-cn luci-i18n-firewall-zh-cn luci-i18n-package-manager-zh-cn

define Target/Description
	Build firmware images for Sophgo CV18xx based boards
endef

$(eval $(call BuildTarget))
