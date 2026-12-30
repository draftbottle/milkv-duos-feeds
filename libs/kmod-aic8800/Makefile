# SPDX-License-Identifier: GPL-2.0-only
# Package the AIC8800 SDIO WiFi modules built from the in-tree
# AICSEMI driver in files-7.3/drivers/net/wireless/aicsemi.

include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/kernel.mk

PKG_NAME:=aic8800
PKG_RELEASE:=1

include $(INCLUDE_DIR)/package.mk

define KernelPackage/aic8800
  SUBMENU:=Wireless Drivers
  TITLE:=AIC8800 SDIO WiFi (in-tree Sophgo driver)
  DEPENDS:=@TARGET_sophgo
  FILES:= \
	$(LINUX_DIR)/drivers/net/wireless/aicsemi/aic8800/aic8800_bsp/aic8800_bsp.ko \
	$(LINUX_DIR)/drivers/net/wireless/aicsemi/aic8800/aic8800_fdrv/aic8800_fdrv.ko
endef

define KernelPackage/aic8800/description
  AIC8800 SDIO WiFi modules built from the mainline-adapted
  aic8800-milkv-duo-s driver. They are loaded by /etc/init.d/aic8800.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
endef

define Build/Configure
endef

define Build/Compile
endef

$(eval $(call KernelPackage,aic8800))
