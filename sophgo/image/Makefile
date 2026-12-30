# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk
include $(INCLUDE_DIR)/image.mk

include $(SUBTARGET).mk

# Linux 7.3 ships dtc 1.7.2, which removed the graph_child_address check.
# Drop the matching OpenWrt 6.12 warning suppression for this target only.
DTC_WARN_FLAGS := $(filter-out -Wno-graph_child_address,$(DTC_WARN_FLAGS))
DTC_FLAGS := $(filter-out -Wno-graph_child_address,$(DTC_FLAGS))
DTCO_FLAGS := $(filter-out -Wno-graph_child_address,$(DTCO_FLAGS))

ifneq ($(filter cv1813h cv1813h_arm64,$(SUBTARGET)),)
  ITS_FILE := multi-$(if $(filter cv1813h,$(SUBTARGET)),riscv64,arm64).its
  GENIMAGE_CONFIG := genimage-$(if $(filter cv1813h,$(SUBTARGET)),riscv64,arm64).cfg
else
  $(error unsupported subtarget for Milk-V Duo S image: $(SUBTARGET))
endif

define Image/Build/Firmware
	cp ${PWD}/image/firmware/$(SUBTARGET)/fip.bin $(STAGING_DIR_IMAGE)/fip.bin
endef

define Image/Prepare
	mkdir -p $(STAGING_DIR_IMAGE)
	cp ${PWD}/image/$(ITS_FILE) $(STAGING_DIR_IMAGE)/multi.its
	sed -i "s=\$$$${images_dir}=$(STAGING_DIR_IMAGE)=" $(STAGING_DIR_IMAGE)/multi.its
	sed -i "s=\$$$${dts_name}=$$(DEVICE_DTS).dtb=" $(STAGING_DIR_IMAGE)/multi.its
endef

define Image/BuildKernel
	cp $(KDIR)/Image $(STAGING_DIR_IMAGE)/Image
	cp $(KDIR)/image-$$(DEVICE_DTS).dtb $(STAGING_DIR_IMAGE)/$$(DEVICE_DTS).dtb
endef

define Image/Build/gzip
	gzip -f9n $(STAGING_DIR_IMAGE)/$(IMG_ROOTFS)-$(1).img
endef

$(eval $(call Image/gzip-ext4-padded-squashfs))

define Image/Build
	$(call Image/Build/$(strip $(1)))
	$(call Image/Build/Firmware)

	lzma e $(STAGING_DIR_IMAGE)/Image $(STAGING_DIR_IMAGE)/Image.lzma
	mkimage -f $(STAGING_DIR_IMAGE)/multi.its $(STAGING_DIR_IMAGE)/boot.sd

	rm -rf $(KDIR)/genimage-tmp
	mkdir -p $(KDIR)/genimage-tmp
	cd $(KDIR)/genimage-tmp && PATH="$(PWD)/image/fakeroot-bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin" $(FAKEROOT) genimage --rootpath $(call mkfs_target_dir,$(1)) --inputpath $(STAGING_DIR_IMAGE) --outputpath $(BIN_DIR) --config ${PWD}/image/$(GENIMAGE_CONFIG)
endef

$(eval $(call BuildImage))
