# Milk-V Duo S ARM64 + RISC-V migration to OpenWrt 25.12.7 with mainline Linux 7.3

## Summary
- OpenWrt tree: `/home/liushijiao/openwrt`
- Branch/commit: `milkv-duos-adapt` at `9b2171e9c4` (`v25.12.7`, `r33553-be3d18fc70`)
- Targets:
  - ARM64: `sophgo/cv1813h_arm64`, device `milk-v-duos-arm64`
  - RISC-V: `sophgo/cv1813h`, device `milk-v-duos-riscv64`
- Kernel: mainline Linux **7.3** from kernel.org (tarball `linux-7.3.tar.xz`, SHA256 `87363c24f10e06321eb362765521094e94471f6bff8bce2d6b3e40f39f004953`)
- Toolchains (both official OpenWrt 25.12.7 builds, GCC 14.3.0, musl 1.2.5):
  - ARM64: `armsr/armv8` (`aarch64-openwrt-linux-musl-`)
  - RISC-V: `sifiveu/generic` (`riscv64-openwrt-linux-musl-`)
- Feed repository: `/home/liushijiao/openwrt/feeds/milkv-duos` (target, kernel files,
  AIC8800 package, image recipe, installation/build scripts, reference config and docs)
- Status:
  - ARM64: enhanced image with LuCI, dnsmasq, firewall4 and AIC8800 WiFi built
    successfully (2026-12-29). The earlier base image was boot-tested on hardware;
    the enhanced image has not been flashed or runtime-tested on the board yet.
  - RISC-V: full image with the same userspace feature set built successfully with
    the official GCC 14.3.0 / musl 1.2.5 toolchain (2026-12-30). Hardware boot
    testing found two kernel config issues: the refreshed config omitted ext4, and
    the generic DCE option caused mutable rootfs_fs_type to be linked into
    read-only .rodata, crashing in put_super when the old rootfs was released after
    /sbin/init started. Ext4 plus DTS-enabled USB/RTC/DMA drivers were added, DCE
    was disabled in the feed's generic kernel config, and the image was rebuilt.
    The final image was confirmed usable on hardware on 2026-12-30.
- Feed layout: on 2026-12-30 all Duo S source was moved to `feeds/milkv-duos`;
  an ARM64 clean kernel rebuild and a RISC-V full build from the feed layout both
  succeeded.

## Why Linux 7.3
OpenWrt 25.12.7's stock kernel is 6.12 and does not contain the Milk-V Duo S
ARM64 board DTS. Mainline arm64 Duo S support was added in the Linux 7.3
development cycle:
- `arm64: dts: sophgo: add initial SG2000 SoC device tree` (2025-06-12)
- `arm64: dts: sophgo: add initial Milk-V Duo S board support` (2026-06-15)
Linux 7.3's `arch/arm64/boot/dts/sophgo/sg2000-milkv-duo-s.dts` already
covers UART, SD/eMMC, USB, GMAC, I2C and the AIC8800 SDIO power sequence.

## Toolchain (no GCC build needed)
Downloaded from:
`https://downloads.openwrt.org/releases/25.12.7/targets/armsr/armv8/openwrt-toolchain-25.12.7-armsr-armv8_gcc-14.3.0_musl.Linux-x86_64.tar.zst`
- SHA256: `a282e9371a3a60a7cdc57d0302aaa237d207aa605b4f3e80599b21d520af294e`
- Extracted at: `/home/liushijiao/toolchains/toolchain-aarch64_generic_gcc-14.3.0_musl`
- `.config` points to `$(TOPDIR)/../toolchains/toolchain-aarch64_generic_gcc-14.3.0_musl`

RISC-V (official `sifiveu/generic`), downloaded from
`https://downloads.openwrt.org/releases/25.12.7/targets/sifiveu/generic/openwrt-toolchain-25.12.7-sifiveu-generic_gcc-14.3.0_musl.Linux-x86_64.tar.zst`:
- SHA256: `2c266de936374b346b7e25690ede634d470eb282d8bf30298cc031f70696ead1`
- Extracted under
  `/home/liushijiao/toolchains/extract-25.12.7-riscv/openwrt-toolchain-25.12.7-sifiveu-generic_gcc-14.3.0_musl.Linux-x86_64/toolchain-riscv64_generic_gcc-14.3.0_musl`
  and symlinked as `/home/liushijiao/toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl`
- `.config` points to `$(TOPDIR)/../toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl`
- `info.mk`: GCC 14.3.0, musl 1.2.5, prefix `riscv64-openwrt-linux-musl-`

## Changes in `/home/liushijiao/openwrt` (uncommitted)

All Duo S-specific source now lives in the standalone feed directory
`feeds/milkv-duos` (see its `README.md` for the full layout):

- `feeds/milkv-duos/sophgo/` - OpenWrt feed target with two subtargets
  (`sophgo/cv1813h_arm64` for ARM64 and `sophgo/cv1813h` for RISC-V), including:
  - `Makefile`, target-level `config-7.3`, and the `cv1813h_arm64/` and
    `cv1813h/` subtarget definitions and kernel configs
  - CVITEK CV182XA EPHY driver under `files-7.3/drivers/net/phy/`
  - community AIC8800 driver under `files-7.3/drivers/net/wireless/aicsemi/`
  - kernel wiring patches under `patches-7.3/`
  - target-level shared `base-files/` (board.d, AIC8800 firmware/init,
    uci-defaults)
  - ARM64 and RISC-V FIT/genimage recipes and the prebuilt FIPs under `image/`
- `feeds/milkv-duos/libs/kmod-aic8800/` - `kmod-aic8800` package
- `feeds/milkv-duos/generic/` - Linux 7.3 generic `kernel-7.3` and `config-7.3`
- `feeds/milkv-duos/patches/0001-package-kernel-linux-modules-netfilter-7.3.patch`
  - Linux 7.3 compatibility patch for OpenWrt 25.12.7 kmod packaging
- `feeds/milkv-duos/configs/milkv-duos-arm64.config` - ARM64 reference `.config`
- `feeds/milkv-duos/configs/milkv-duos-riscv64.config` - RISC-V reference `.config`
- `feeds/milkv-duos/scripts/install.sh` - idempotent feed integration helper
- `feeds/milkv-duos/scripts/build-milkv-duos.sh` - one-click build script
- `feeds/milkv-duos/docs/` - this migration log and driver adaptation diff

Base OpenWrt integration is **derived state**, recreated by `scripts/install.sh`:

- `target/linux/feeds/sophgo` -> `../../../feeds/milkv-duos/sophgo`
- `target/linux/generic/kernel-7.3` and `config-7.3` -> `generic/`
- `package/feeds/milkv-duos/kmod-aic8800` -> `libs/kmod-aic8800/`
- `package/kernel/linux/modules/netfilter.mk` receives the feed patch
- root `build-milkv-duos.sh` -> `feeds/milkv-duos/scripts/build-milkv-duos.sh`

No old iStoreOS files were modified for this migration.

## Build commands
Local `.config` already exists in `/home/liushijiao/openwrt` and is ignored by git.
A copy is kept at `/home/liushijiao/openwrt-milkv-duos-arm64.config`, and the feed
also carries a reference copy at
`feeds/milkv-duos/configs/milkv-duos-arm64.config`. RISC-V snapshots are kept at
`/home/liushijiao/openwrt-milkv-duos-riscv64.config` and
`feeds/milkv-duos/configs/milkv-duos-riscv64.config`.

Recommended one-click flow (the script prepares the feed links, applies the
packaging patch, restores `.config` if needed and runs both make steps):

```bash
cd /home/liushijiao/openwrt
./build-milkv-duos.sh
```

For the RISC-V core:

```bash
cd /home/liushijiao/openwrt
./build-milkv-duos.sh --arch riscv64 -j4
```

Equivalent manual steps:

```bash
cd /home/liushijiao/openwrt
./feeds/milkv-duos/scripts/install.sh
make defconfig </dev/null
make -j4 world V=s </dev/null
```

## One-click build scripts (2026-12-29)

### WSL script
`/home/liushijiao/openwrt/feeds/milkv-duos/scripts/build-milkv-duos.sh`
(also available from the OpenWrt root as `./build-milkv-duos.sh` via a symlink)

```bash
cd /home/liushijiao/openwrt
./build-milkv-duos.sh              # make defconfig + incremental make -j4 world V=s
./build-milkv-duos.sh -j 8         # override parallelism
./build-milkv-duos.sh --check      # preflight + make defconfig only, no build
./build-milkv-duos.sh --no-defconfig
./build-milkv-duos.sh --help
```

The script performs these steps:

- Checks that it is not running as root, the feed target/package exist, the
  external GCC 14.3.0 musl toolchain for the selected architecture is present,
  and make/host gcc are available.
- Runs `feeds/milkv-duos/scripts/install.sh` to install/refresh target,
  package and generic-kernel links and the OpenWrt 7.3 packaging patch.
- If `.config` is missing, restores it from the selected architecture's snapshot
  (`/home/liushijiao/openwrt-milkv-duos-<arch>.config`), or falls back to the
  feed's `configs/milkv-duos-<arch>.config`.
- Validates that `.config` still selects the selected architecture's subtarget
  and device, external toolchain mode, and the enhanced image packages
  (`luci`, `dnsmasq`, `firewall4`, `wpad-basic-mbedtls`, `wifi-scripts`, `iw`,
  `iwinfo`, `wireless-regdb`, `kmod-aic8800`).
- Runs `make defconfig` (can be skipped with `--no-defconfig`) and
  `make -j${JOBS:-4} world V=${VERBOSE:-s}` with stdin redirected from
  `/dev/null` so Kconfig prompts cannot consume the caller's terminal input.
- Tees the complete build output to `/home/liushijiao/milkv-duos-build.log`.
- On failure, prints the log path and the last 50 log lines.
- On success, updates
  `/home/liushijiao/openwrt-milkv-duos-<arch>.config`, then prints the image
  path, size and SHA256.
- Useful environment overrides: `JOBS`, `BUILD_LOG`, `CONFIG_SNAPSHOT`,
  `CONFIG_TEMPLATE`, `OPENWRT_TOPDIR`, `FEED_DIR`, `FEED_NAME`, `TOOLCHAIN`,
  `UPDATE_CONFIG_SNAPSHOT=0`, `BUILD_VERBOSE=1`.

Tested on 2026-12-29:
- `./build-milkv-duos.sh --check` -> exit 0.
- `./build-milkv-duos.sh -j4` -> full incremental build exit 0; image was
  regenerated and the config snapshot was updated automatically.
- The test build's image SHA256 was
  `6d3d3a584f834bddc1f5f8eb1b82e323720c3777b80fb2d1cb281ed78c841fae`.

2026-12-30 update: `--arch riscv64` was added (`arm64` remains the default).
Both `--check` and the full build were run for RISC-V with the official
`sifiveu/generic` GCC 14.3.0 toolchain; RISC-V uses its own config snapshot, log
and output paths. After the subtarget/base-files restructuring,
`./build-milkv-duos.sh --check --arch arm64` still exits 0.

Note: OpenWrt's package index generation prints existing recursive-dependency
warnings for unrelated packages (`dnsdist`, `luci-app-weechat`, `snort3`,
`knot-resolver`, `openappid`) during `make defconfig`; these are feed warnings
and do not make defconfig fail.

## Feed repository layout (2026-12-30)

The Duo S changes were reorganized as a standalone OpenWrt third-party feed at
`feeds/milkv-duos`, following the old vizos feed pattern of keeping a target
directory at the feed root:

- Feed target at `sophgo/` (OpenWrt `scripts/feeds` installs it as
  `target/linux/feeds/sophgo`).
- Feed package at `libs/kmod-aic8800/` (installed as
  `package/feeds/milkv-duos/kmod-aic8800`).
- Because Linux 7.3 is not OpenWrt 25.12.7's default kernel, two pieces cannot
  be represented as normal feed target/package content and are installed by
  `scripts/install.sh`: the generic `kernel-7.3`/`config-7.3` files in
  `target/linux/generic/`, and the kmod packaging patch for
  `package/kernel/linux/modules/netfilter.mk`.
- `scripts/feeds`-style scans of `feeds/milkv-duos` succeeded and found:
  - target `sophgo` with subtargets `sophgo/cv1813h` (riscv64, device
    `milk-v-duos-riscv64`) and `sophgo/cv1813h_arm64` (aarch64, device
    `milk-v-duos-arm64`)
  - package `kmod-aic8800` from `feeds/milkv-duos/libs/kmod-aic8800/Makefile`
- Clean build validation (2026-12-30): `make target/linux/clean` was run, then
  `./build-milkv-duos.sh -j4` completed with exit code 0. The kernel/image build
  logs reference `feeds/milkv-duos/sophgo` as the target directory. Final image
  SHA256: `e8892e0f7d61090e43499cc77f4b673325f1607c95c1e6a8dc3ba6df8e983389`.
- RISC-V full build validation (2026-12-30): `./build-milkv-duos.sh --arch riscv64 -j4`
  completed with exit code 0 using the official GCC 14.3.0 / musl 1.2.5
  toolchain. Final image SHA256 after the ext4/USB/RTC/DMA and DCE fixes:
  `431403127426330afb23deae42c35dcc42748d4769273c8a34e3682f39cfbbfc`.
  See "RISC-V core support" below for the hardware boot findings and verification.
- For a GitHub release, add a normal feed line such as
  `src-git milkv-duos https://github.com/<user>/<repo>.git;main` to
  `feeds.conf`, then run `scripts/feeds update/install`, and still run
  `feeds/milkv-duos/scripts/install.sh` for the generic kernel files and
  netfilter patch.
- When the repository is kept directly at `feeds/milkv-duos` (current
  workspace), do not add a `src-link` pointing at the same directory:
  `scripts/feeds update` would delete and recreate `feeds/milkv-duos`. Use
  `scripts/install.sh` locally. Also note that `make distclean` and
  `scripts/feeds clean` remove the `feeds/` tree, so commit/push or back up the
  repository first.

## Device tree source (2026-12-30)

There is no local `dts/` directory in `feeds/milkv-duos/sophgo/` because the
Milk-V Duo S device trees for both architectures are already part of mainline
Linux 7.3:

- Feed device definition `sophgo/image/cv1813h_arm64.mk` sets:
  - `DEVICE_DTS_DIR := $(LINUX_DIR)/arch/arm64/boot/dts/sophgo`
  - `DEVICE_DTS := sg2000-milkv-duo-s`
- Source: `arch/arm64/boot/dts/sophgo/sg2000-milkv-duo-s.dts`, which includes
  `sg2000.dtsi` and other SoC common DTSI files.
- The build generates `sg2000-milkv-duo-s.dtb` and `sophgo/image/multi-arm64.its`
  places it into the FIT image as `fdt-1` inside `boot.sd`.
- RISC-V: `sophgo/image/cv1813h.mk` uses
  `DEVICE_DTS_DIR := $(LINUX_DIR)/arch/riscv/boot/dts/sophgo` and
  `DEVICE_DTS := sg2000-milkv-duo-s`; the DTB is placed into `boot.sd` by
  `sophgo/image/multi-riscv64.its`.
- This is why the old vizos feed needed `sophgo/cv1813h_arm64/dts/` (its 5.15
  kernel lacked mainline Duo S ARM64 DTS support), while the mainline 7.3 feed
  does not duplicate the unmodified upstream DTS.
- To customize the board DT, add a patch under
  `feeds/milkv-duos/sophgo/patches-7.3/` modifying the DTS or included DTSI
  files. A full local DTS replacement would instead require adding the DTS to
  the feed and changing `DEVICE_DTS_DIR`.

## Output (ARM64)
`/home/liushijiao/openwrt/bin/targets/sophgo/cv1813h_arm64/milkv-duo-arm64.img`
- Size: 471,859,712 bytes (450 MiB)
- SHA256: `e8892e0f7d61090e43499cc77f4b673325f1607c95c1e6a8dc3ba6df8e983389`
- Date: 2026-12-30 (feed-layout clean rebuild); includes LuCI, dnsmasq, firewall4/nftables, wpad and AIC8800 WiFi
- Note: ext4/UUID generation makes the image SHA256 change on every rebuild;
  use the hash printed by the build script for the current image file.

Also produced:
- `boot.vfat` (128 MiB, contains `fip.bin` + `boot.sd`)
- `rootfs.ext4` (320 MiB)
- `sha256sums`, manifest, config/feeds/version buildinfo
- `boot.sd` SHA256: `b47619d94818f361ae5942671668a2d9228beeed8e3d42cd7f13e8bf6c208f6b`

## Verification done
- `make world` exited 0.
- Feed-layout clean rebuild on 2026-12-30: `make target/linux/clean` followed by
  `./build-milkv-duos.sh -j4` exited 0; target and package were installed from
  `feeds/milkv-duos` and the final image was regenerated successfully.
- MBR: partition 1 FAT32 LBA boot (128 MiB), partition 2 Linux (2 MiB), partition 3 Linux rootfs (320 MiB).
- FIT: AArch64, kernel + DTB, lzma compression, load/entry 0x80108000, config
  `config-sg2000_milkv_duos_glibc_arm64_sd`.
- DTB: mainline `sg2000-milkv-duo-s.dtb`.
- rootfs contains OpenWrt 25.12.7 `/sbin/init`, busybox, apk, netifd, procd,
  dropbear, AIC8800 firmware and `/etc/init.d/aic8800`.
- Final kernel config has `CONFIG_ARCH_SOPHGO`, `CONFIG_PINCTRL_SOPHGO_SG2000`,
  `CONFIG_CLK_SOPHGO_CV1800`, `CONFIG_MMC_SDHCI_OF_DWCMSHC`, `CONFIG_STMMAC_ETH`,
  `CONFIG_DWMAC_GENERIC`, `CONFIG_USB_DWC2`, `CONFIG_PHY_SOPHGO_CV1800_USB2`,
  `CONFIG_EXT4_FS`, `CONFIG_DEVTMPFS`, `CONFIG_DEVTMPFS_MOUNT`.
- RISC-V build and offline verification are recorded in the
  "RISC-V core support" section below.

## Hardware boot attempt and fix (2026-12-29)
- The first image built with `CONFIG_RELOCATABLE` disabled hung on real hardware after
  `Starting kernel ...` with no further serial output.
- The SDK FIP loads the FIT kernel at `0x80108000`, which is not 2MB aligned.
  The previous successful Linux 5.10 ARM64 port required `CONFIG_RELOCATABLE=y`
  for exactly this reason.
- Added `CONFIG_RELOCATABLE=y` and kept `# CONFIG_RANDOMIZE_BASE is not set`
  in `target/linux/sophgo/config-7.3`; rebuilt `make -j4 world V=s` successfully.
- Final kernel config now shows `CONFIG_RELOCATABLE=y`.
- Updated image SHA256: `d657ab9120c8a86358514f8baecaca638588308c4491b9ed218804ec701b46f2`
- This revision was tested on hardware and booted to the OpenWrt console.

## Hardware re-test: Linux boots (2026-12-29)
- The rebuilt image booted on the Milk-V Duo S. Serial output showed Linux 7.3
  (`Machine model: Milk-V Duo S`), ext4 root mounted, init/procd started, and
  the OpenWrt console prompt was reached.
- The only remaining boot-log failure is Ethernet:
  `stmmaceth 4070000.ethernet: cannot attach to PHY (error: -ENODEV)`.
- Root cause: `CONFIG_MDIO_BUS_MUX_MMIOREG` was not enabled, so the DTS
  `mdio-mux@3009800` did not create the internal MDIO bus / EPHY.
- Added `CONFIG_MDIO_BUS_MUX_MMIOREG=y` to `target/linux/sophgo/config-7.3`
  and rebuilt successfully. Final config now has `CONFIG_MDIO_BUS_MUX=y` and
  `CONFIG_MDIO_BUS_MUX_MMIOREG=y`.
- Updated image SHA256: `d657ab9120c8a86358514f8baecaca638588308c4491b9ed218804ec701b46f2`
- Ethernet on hardware still needs a re-test.
- The kernel logs a harmless `Kernel image misaligned at boot` warning because
  the SDK bootloader loads the FIT kernel at 0x80108000; CONFIG_RELOCATABLE=y
  lets it boot anyway.

## Ethernet internal PHY driver (2026-12-29)
- With MDIO mux enabled, the PHY attached as `mdio_mux-0.0:01` but through
  `Generic PHY`, and carrier stayed 0 (`operstate=down`).
- Duo S uses the CVITEK CV182XA internal EPHY (`PHY ID 0x00435649`), which
  needs vendor-specific analog initialization. Mainline 7.3 has no CVITEK
  PHY driver.
- Ported the vendor `drivers/net/phy/cvitek.c` to mainline 7.3 APIs and added
  it as `target/linux/sophgo/files-7.3/drivers/net/phy/cvitek.c`.
- Added `target/linux/sophgo/patches-7.3/100-net-phy-add-cvitek-cv182xa.patch`
  for `drivers/net/phy/Kconfig` + `Makefile` and enabled `CONFIG_CVITEK_PHY=y`.
- The port uses the vendor's default eFuse trim values for the PHY analog
  front-end because mainline 7.3 has no Sophgo eFuse shadow driver yet.
- Rebuilt successfully; `cvitek.o` is linked into `vmlinux` and contains
  the `CVITEK CV182XA` driver string.
- New image SHA256: `d657ab9120c8a86358514f8baecaca638588308c4491b9ed218804ec701b46f2`
- This revision awaits a hardware link-up test.

## DHCP default network and live verification (2026-12-29)
- Hardware Ethernet link was confirmed up at 100Mbps/Full using the CVITEK
  CV182XA PHY driver (physical cable/router port was initially unpowered).
- The default network was static 192.168.1.1/24 with no default route.
- Added `target/linux/sophgo/cv1813h_arm64/base-files/etc/board.d/02_network`
  to configure `lan` on `eth0` as a DHCP client on first boot.
- Added `odhcp6c` to `DEFAULT_PACKAGES` for the automatically generated
  DHCPv6 interface; rebuilt with `make defconfig` and `make -j4 world V=s`.
- Live serial test on the running board: changed `network.lan.proto` to
  `dhcp`, removed the static address, restarted network. Board received
  `192.168.1.242/24`, default route and DNS `192.168.1.1`, carrier=1,
  operstate=up.
- Ping tests through the serial console succeeded for:
  - gateway `192.168.1.1` (~0.7 ms)
  - public IP `223.5.5.5` (~29 ms)
  - domain `openwrt.org` (~289 ms, DNS resolved)
- The live UCI change was committed to the current running board. The new
  image makes this the default and includes odhcp6c for IPv6.
- Final image SHA256: `d657ab9120c8a86358514f8baecaca638588308c4491b9ed218804ec701b46f2`

## LuCI, dnsmasq, firewall4 and AIC8800 WiFi migration (2026-12-29)

### Userspace packages (stock OpenWrt 25.12.7)
- Added as target defaults: `luci` (which pulls `luci-light`,
  `luci-app-firewall`, `luci-app-package-manager`, uhttpd and Bootstrap),
  `dnsmasq`, `firewall4`, `wpad-basic-mbedtls`, `wifi-scripts`, `iw`, `iwinfo`,
  `wireless-regdb`, plus Chinese translations
  (`luci-i18n-base-zh-cn`, `luci-i18n-firewall-zh-cn`,
  `luci-i18n-package-manager-zh-cn`).
- Uses standard uhttpd + Bootstrap theme rather than iStoreOS's custom
  nginx/Argon theme/store stack. No old iStoreOS files were changed.
- `wpad-basic-mbedtls` provides unified hostapd + wpa_supplicant binaries
  (`/usr/sbin/hostapd` and `/usr/sbin/wpa_supplicant` are symlinks to `wpad`).
- `wifi-scripts` provides `/sbin/wifi`, the mac80211 netifd handler and the new
  ucode-based `/usr/bin/iwinfo`; `wireless-regdb` provides
  `/lib/firmware/regulatory.db`.
- Because the single Ethernet port is a DHCP client of the upstream router,
  `/etc/uci-defaults/99-milkv-duos-lan-services` disables DHCPv4 (`ignore=1`),
  DHCPv6 and router advertisements on `lan`. dnsmasq remains available as the
  local DNS forwarder/cache; firewall4 is installed with its standard LAN zones.

### AIC8800 WiFi driver
- Source: community `https://gitlab.com/DeepHorizons/aic8800-milkv-duo-s`
  (upstream commit `3a9effe4515f78d71f2e5e7688e8955c18efa8cd`, tag `7.1.0-1`),
  referenced from the mainline Duo S support mailing-list thread.
- Driver source is carried in `target/linux/sophgo/files-7.3/drivers/net/wireless/aicsemi/`
  with the upstream LICENSE; `patches-7.3/101-net-wireless-add-aicsemi-aic8800.patch`
  adds it to `drivers/net/wireless/{Kconfig,Makefile}`.
- `package/kernel/aic8800/Makefile` creates `kmod-aic8800` and packages
  `aic8800_bsp.ko` + `aic8800_fdrv.ko`. Bluetooth `aic8800_btlpm` is disabled
  (`CONFIG_AIC8800_BTLPM_SUPPORT` not set) because this request is WiFi-only and
  the legacy BT code does not build cleanly with mainline 7.3 W=1 warning policy.
- Firmware is installed in `/lib/firmware/aic8800/` (the path expected by the
  driver), with all 7 files from the community setup. `CONFIG_AIC_FW_PATH` is
  set to that directory.
- Kernel configuration: `CONFIG_CFG80211=y`, `CONFIG_CFG80211_WEXT=y`,
  `CONFIG_WLAN_VENDOR_AICSEMI=y`, `CONFIG_AIC8800=y`,
  `CONFIG_AIC8800_WLAN_SUPPORT=m`. cfg80211 is built into the kernel (as in
  the old iStoreOS kernel), avoiding the OpenWrt mac80211 backports package.
- `CONFIG_CFG80211_CERTIFICATION_ONUS=y` + unsigned regulatory.db acceptance
  (`CONFIG_CFG80211_REQUIRE_SIGNED_REGDB` not set) allows the standard
  OpenWrt `wireless-regdb` package's regulatory.db to load.
- `/etc/init.d/aic8800` (S15) loads `aic8800_bsp` then `aic8800_fdrv`, waits up
  to 20 s for `/sys/class/ieee80211/phy0`, and runs `/sbin/wifi config` if no
  `/etc/config/wireless` exists. wpad starts later at S19. The generated default
  wireless interface is disabled until an SSID/encryption key is configured in
  LuCI; the driver's own code handles the WiFi power-enable/reset and SDIO rescan.
- The init script no longer performs the old vendor GPIO export operations or
  calls `/root/network-init.sh`.

### Mainline 7.3 compilation/API adaptations in the driver
- `strncpy` was removed from the 7.3 kernel API; replaced with `strscpy` for the
  debug error string and `memcpy` for config-line parsing.
- cfg80211 cookie/API changes: `mgmt_tx`/`remain_on_channel` now receive `u64`
  cookies by value; the driver stores and reports the kernel cookie. `probe_client`
  became `probe_peer` with a by-value cookie; `cfg80211_probe_status` gained the
  MLO link-id argument (passed as `-1`). RoC certificates use the kernel cookie.
- Radiotap HE header building was adjusted to avoid a fortify warning from
  `memcpy` through a packed radiotap field pointer; the six `__le16` HE fields
  are written explicitly and the local HE struct is zero-initialized.
- The legacy drivers' missing-prototype, implicit-fallthrough and unused-function
  warnings are kept visible but not treated as errors for this imported driver.
- The hard-coded `MAKEFLAGS += -j$(nproc)` in the vendor Makefiles was removed.

### OpenWrt 25.12.7 packaging adaptation for Linux 7.3
- Linux 7.3 removed `CONFIG_LIBCRC32C` / `lib/libcrc32c.c` and now provides
  CRC32C through built-in `CONFIG_CRYPTO_CRC32C` (`crypto/crc32c-cryptoapi.ko`
  when modular). The old `kmod-nft-core -> kmod-lib-crc32c -> kmod-crypto-crc32c`
  chain was therefore obsolete; `package/kernel/linux/modules/netfilter.mk` no
  longer makes `kmod-nft-core` depend on `kmod-lib-crc32c`, and the two obsolete
  kmods are no longer selected in `.config`.
- `kmod-nf-flow` now depends on `kmod-nft-core` because mainline 7.3's
  `nf_flow_table.ko` declares a module dependency on `nf_tables`; added
  `+kmod-nft-core` to its DEPENDS in `netfilter.mk`.

### Build and offline verification (2026-12-29)
- `make -j4 world V=s` (with stdin redirected) exited 0 after the above fixes.
- Manifest includes: luci, luci-light, luci-app-firewall,
  luci-app-package-manager, uhttpd, dnsmasq, firewall4, nftables-json,
  wpad-basic-mbedtls, wifi-scripts, iw, iwinfo, wireless-regdb, kmod-aic8800,
  kmod-nft-core/fib/nat/offload, kmod-nf-flow and all three Chinese LuCI
  translations.
- Rootfs contains `/www/cgi-bin/luci`, `/usr/sbin/uhttpd`, `/usr/sbin/dnsmasq`,
  `/usr/sbin/nft`, `/usr/sbin/wpad` (+ symlinks), `/etc/init.d/{aic8800,wpad,dnsmasq,firewall,uhttpd}`,
  `/etc/rc.d/S15aic8800`, `/etc/rc.d/S19wpad`, `/etc/rc.d/S19dnsmasq`,
  `/etc/rc.d/S19firewall` and `/etc/rc.d/S50uhttpd`.
- Rootfs contains `/lib/modules/7.3/aic8800_bsp.ko` and
  `/lib/modules/7.3/aic8800_fdrv.ko`; `modinfo` shows `aic8800_fdrv` depends on
  `aic8800_bsp`, both vermagic `7.3 SMP preempt mod_unload aarch64`.
  cfg80211 is built into the kernel (no cfg80211.ko is installed).
- All 7 AIC8800 firmware files and `/lib/firmware/regulatory.db` are present.
- `sh -n` passes for the modified aic8800 init and LAN-services uci-defaults scripts.
- The enhanced image has not been flashed or runtime-tested on hardware yet.
  In particular, wiphy registration, firmware download, AP/STA association, LuCI
  login, and nftables service startup still need board verification after flashing.

## RISC-V core support (2026-12-30)

### Target, shared board files and image recipe
- `sophgo/Makefile` defines two subtargets: `cv1813h_arm64` (existing ARM64
  Duo S) and `cv1813h` (new RISC-V Duo S).
- `sophgo/cv1813h/target.mk`: `ARCH:=riscv64`, `CPU_TYPE:=generic`.
- `sophgo/cv1813h/config-7.3`: Linux 7.3 RISC-V kernel config (561 lines),
  refreshed with the official GCC 14.3 toolchain via `make kernel_oldconfig`.
  It includes `CONFIG_ARCH_SOPHGO`, `CONFIG_SIFIVE_PLIC`, `CONFIG_ERRATA_THEAD`
  and the C906 `ERRATA_THEAD_MAE` / `ERRATA_THEAD_CMO` options. The original
  ARM64 kernel config was moved to `sophgo/cv1813h_arm64/config-7.3`.
- Shared board files moved from the ARM64 subtarget to target level
  (`sophgo/base-files/`): `board.d/02_network`, `init.d/aic8800`,
  `rc.d/S15aic8800`, `uci-defaults/99-milkv-duos-lan-services` and the AIC8800
  firmware. Both architectures now use the same files.
- Device `milk-v-duos-riscv64`, image `milkv-duo-riscv64.img`.
- `sophgo/image/cv1813h.mk` uses the mainline DTS
  `arch/riscv/boot/dts/sophgo/sg2000-milkv-duo-s` from Linux 7.3; no kernel-side
  DTS replacement is needed.
- `sophgo/image/multi-riscv64.its`: `arch = "riscv"`, load/entry `0x80200000`,
  FIT config `config-cv18xx-openwrt`.
- `sophgo/image/genimage-riscv64.cfg`: 128 MiB `boot.vfat` + 320 MiB
  `rootfs.ext4`, with no `misc` partition. This two-partition layout matches the
  prebuilt RISC-V FIP; `sophgo/image/Makefile` selects the ITS/genimage/FIP per
  subtarget.
- `sophgo/image/firmware/cv1813h/fip.bin` is the prebuilt RISC-V FIP copied from
  the old iStoreOS/vizos RISC-V build, SHA256
  `314d313d1eaee19f0a1d08a4f7b182d67d43d17052674e5b5e5e7977481bc8d4`. Its source
  U-Boot is `draftbottle/uboot-sophgo` commit
  `59f64ab3055253b2cc752391c3c6f37fa1f84e10`; the FIP is not rebuilt from source.

### Official toolchain and configuration fixes
- Downloaded the official OpenWrt 25.12.7 `sifiveu/generic` toolchain from
  `https://downloads.openwrt.org/releases/25.12.7/targets/sifiveu/generic/`:
  `openwrt-toolchain-25.12.7-sifiveu-generic_gcc-14.3.0_musl.Linux-x86_64.tar.zst`,
  SHA256 `2c266de936374b346b7e25690ede634d470eb282d8bf30298cc031f70696ead1`.
  It is GCC 14.3.0 / musl 1.2.5 with prefix `riscv64-openwrt-linux-musl-` and is
  installed at
  `/home/liushijiao/toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl`.
- The local `istoreos/host-tools` RISC-V compiler (GCC 10.2.0 / musl 1.2.2) was
  tried first and abandoned because it would have required many per-package
  compatibility patches. All temporary zstd/odhcp6c/nftables/ucode compatibility
  patches and installer hooks were removed; the feed now carries only the
  netfilter packaging patch.
- OpenWrt's `scripts/ext-toolchain.sh` generated RISC-V `FILE_SPEC` entries that
  erroneously included host x86 glibc libraries. All three config copies were
  corrected to the official toolchain's relative layout:
  - `CONFIG_LIBC_FILE_SPEC="./lib/ld-musl-riscv64.so.1 ./lib/libc.so"`
  - `CONFIG_LIBGCC_FILE_SPEC="./lib/libgcc_s.so.1"`
  - `CONFIG_LIBATOMIC_FILE_SPEC="./lib/libatomic.so.1 ./lib/libatomic.so.1.2.0"`
  - `CONFIG_LIBPTHREAD_FILE_SPEC="./lib/libpthread{-*.so,.so.*}"`
  - `CONFIG_LIBRT_FILE_SPEC="./lib/librt{-*.so,.so.*}"`
  - `CONFIG_LIBSTDCPP_FILE_SPEC="./lib/libstdc++.so.6 ./lib/libstdc++.so.6.0.33"`
- The official toolchain has no `libgomp`; `CONFIG_PACKAGE_libgomp` is disabled
  and `libstdcpp` stays at its default disabled state. `libc`, `libgcc`,
  `libatomic`, `libpthread` and `librt` remain enabled.
- The toolchain's `lib/ld-musl-riscv64.so.1 -> libc.so` is installed by the libc
  package; no subtarget `base-files` loader symlinks are needed.
- `.config`: `CONFIG_TARGET_OPTIMIZATION="-Os -pipe -mabi=lp64d -march=rv64gc"`,
  `CONFIG_TOOLCHAIN_ROOT="$(TOPDIR)/../toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl"`,
  `CONFIG_TOOLCHAIN_BIN_PATH="./usr/bin ./bin"`.

### One-click script
- `scripts/build-milkv-duos.sh` keeps `arm64` as the default architecture and
  adds `--arch riscv64`. RISC-V defaults to
  `$(TOPDIR)/../toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl` and
  compiler `riscv64-openwrt-linux-musl-gcc`; the old host-tools-specific
  validation and wrapper build steps were removed.
- RISC-V uses its own config snapshot
  (`/home/liushijiao/openwrt-milkv-duos-riscv64.config`), build log
  (`/home/liushijiao/milkv-duos-riscv64-build.log`) and output directory.

### Build and offline verification (2026-12-30)
- Command: `./build-milkv-duos.sh --arch riscv64 -j4`; full `make world` exited 0.
- The initial image was 469,762,560 bytes (448 MiB), SHA256
  `d26fbaa1637ddf0a5add2cd8ffe73036bafc4bd70cf3510e64e03e9cb9615099`; every entry
  in `sha256sums` verified OK. It was then boot-tested on hardware; see the next
  subsection.
- Manifest includes luci, uhttpd, dnsmasq, firewall4, nftables-json,
  wpad-basic-mbedtls, wifi-scripts, iw, iwinfo, wireless-regdb, kmod-aic8800 and
  the three Chinese LuCI translations. Packages that had needed compatibility
  patches under GCC 10 (zstd, odhcp6c, nftables, ucode) built unpatched with
  GCC 14.3.0.
- Rootfs contains `/lib/ld-musl-riscv64.so.1` (symlink), `/lib/libc.so`
  (ELF 64-bit RISC-V), `/lib/modules/7.3/aic8800_bsp.ko`,
  `/lib/modules/7.3/aic8800_fdrv.ko` (ELF 64-bit RISC-V), all 7 AIC8800
  firmware files under `/lib/firmware/aic8800/`, `/etc/init.d/aic8800`,
  `/etc/rc.d/S15aic8800`, `/etc/board.d/02_network` and
  `/etc/uci-defaults/99-milkv-duos-lan-services`.
- `boot.vfat` contains `fip.bin` and `boot.sd`; `boot.sd` FIT reports
  Architecture RISC-V, Load/Entry `0x80200000`, configuration
  `config-cv18xx-openwrt`, kernel size 4,541,311 bytes and DTB size 13,383 bytes
  for the initial image.
- The prebuilt FIP SHA256 still matches
  `314d313d1eaee19f0a1d08a4f7b182d67d43d17052674e5b5e5e7977481bc8d4`.
- `./build-milkv-duos.sh --check --arch arm64` still exits 0 after the
  subtarget/base-files restructuring; ARM64 was not repackaged in this round.

### First hardware boot and ext4 fix (2026-12-30)
- The initial image booted on the board through the prebuilt FIP. OpenSBI/U-Boot
  started the FIT kernel with:

  ```text
  rootfstype=ext4 rootwait rw root=/dev/mmcblk0p2 console=ttyS0,115200 earlycon=sbi riscv.fwsz=0x80000 loglevel=9
  ```
- Serial output showed `Linux version 7.3`, `Machine model: Milk-V Duo S`,
  `mmc0: new high speed SDHC card`, `mmcblk0: mmc0:59b4 SMI 7.42 GiB` and
  `mmcblk0: p1 p2`; both expected partitions were present (`mmcblk0p1` 131072 KiB
  boot, `mmcblk0p2` 327680 KiB rootfs).
- Root mount then failed:
  `VFS: Cannot open root device "/dev/mmcblk0p2" or unknown-block(179,2): error -19`;
  `List of all bdev filesystems: squashfs vfat`.
- Cause: the RISC-V kernel config, refreshed with the official GCC 14.3 toolchain,
  lacked `CONFIG_EXT4_FS`, `CONFIG_JBD2` and `CONFIG_FS_MBCACHE` (all present in
  the ARM64 config), so ext4 was not built into the kernel.
- Fix: added the ext4 symbols to `sophgo/cv1813h/config-7.3`. While comparing with
  the ARM64 and DTS configuration, also added DTS-enabled but missing USB
  (`CONFIG_USB`, `CONFIG_USB_DWC2`, `CONFIG_USB_DWC2_HOST`, `CONFIG_USB_STORAGE`),
  Sophgo USB2 PHY (`CONFIG_PHY_SOPHGO_CV1800_USB2`), RTC
  (`CONFIG_RTC_CLASS`, `CONFIG_RTC_DRV_CV1800`) and DMA (`CONFIG_DMADEVICES`,
  `CONFIG_DW_AXI_DMAC`, `CONFIG_SOPHGO_CV1800B_DMAMUX`) drivers. After
  `make kernel_oldconfig`, the RISC-V target config is 592 lines.
- Rebuilt with `./build-milkv-duos.sh --arch riscv64 -j4`; full build exited 0 and
  regenerated the image at 2026-12-30 16:10.
- Second image after the ext4 fix (this image was used for the second hardware
  boot described below):
  `/home/liushijiao/openwrt/bin/targets/sophgo/cv1813h/milkv-duo-riscv64.img`,
  469,762,560 bytes (448 MiB), SHA256
  `9347b1f1c5c21a5d45a527dca9699eed87bd2a99239cea59eed6f2140e7b2aa8`.
  Every entry in `sha256sums` verifies OK.
- Kernel config currently has `CONFIG_EXT4_FS=y`, `CONFIG_EXT4_FS_POSIX_ACL=y`,
  `CONFIG_EXT4_FS_SECURITY=y`, `CONFIG_JBD2=y`, `CONFIG_FS_MBCACHE=y`,
  `CONFIG_USB=y`, `CONFIG_USB_DWC2=y`, `CONFIG_USB_DWC2_HOST=y`,
  `CONFIG_USB_STORAGE=y`, `CONFIG_PHY_SOPHGO_CV1800_USB2=y`,
  `CONFIG_RTC_CLASS=y`, `CONFIG_RTC_DRV_CV1800=y`, `CONFIG_DMADEVICES=y`,
  `CONFIG_DW_AXI_DMAC=y` and `CONFIG_SOPHGO_CV1800B_DMAMUX=y`.
- `System.map` contains `ext4_fs_type`, `cv1800_rtc_probe`,
  `cv1800_usb_phy_probe`, `cv1800_dmamux_probe`, `dw_axi_dma_*` and DWC2 symbols;
  the corresponding driver object files were rebuilt in the kernel build.
  `reset-simple` provides the match for the DTS `sophgo,cv1800b-reset` node, and
  the RTC/USB PHY/DWC2 drivers match the DTS compatibles.
- `kmod-aic8800` was rebuilt in the same build (16:03-16:04); the packaged modules
  report vermagic `7.3 SMP preempt mod_unload riscv` and depend on
  `aic8800_bsp`. Rootfs still contains the two modules, all 7 AIC8800 firmware
  files, the init/rc/board/uci-defaults scripts, `/sbin/init` and
  `/usr/sbin/uhttpd`.
- The final `boot.sd` is 5,032,465 bytes; FIT kernel data size grew to 5,018,227
  bytes (initial: 4,541,311). FIT still reports Architecture RISC-V, Load/Entry
  `0x80200000` and config `config-cv18xx-openwrt`. `boot.vfat` contains `fip.bin`
  and `boot.sd`; FIP SHA256 is unchanged.
- Rootfs ext4 features: `has_journal dir_index extent uninit_bg`.
- The second image was then boot-tested; see the next subsection.

### Second hardware boot, DCE fix, and final image (2026-12-30)
- The second image (SHA256 `9347b1f1c5c21a5d45a527dca9699eed87bd2a99239cea59eed6f2140e7b2aa8`)
  booted past root mount. Serial output showed:
  `EXT4-fs (mmcblk0p2): mounted filesystem ... r/w with ordered data mode.
  Quota mode: disabled.`,
  `VFS: Mounted root (ext4 filesystem) on device 179:2.`, `devtmpfs: mounted`,
  `VFS: Pivoted into new rootfs` and `Run /sbin/init as init process`.
- The driver log also showed the DW AXI DMA controller with 8 channels, the USB
  DWC2 host controller with one root hub port, `usbcore: registered new interface
  driver usb-storage`, and `sophgo-cv1800-rtc cv1800b-rtc.0.auto: registered as
  rtc0` (hctosys could not read the hardware clock at that early point).
- PID 1 then triggered a kernel oops:
  `Unable to handle kernel paging request at virtual address ffffffff80d5ce58`,
  `epc : put_super+0x60/0xd8`, `ra : put_super+0x42/0xd8`, call trace
  `put_super <- cleanup_mnt <- task_work_run <- exit_to_user_mode_loop <-
  do_trap_ecall_u`, followed by `Kernel panic - not syncing: Fatal exception`.
- Diagnosis:
  - The fault address `ffffffff80d5ce58` is `rootfs_fs_type + 0x40`;
    `rootfs_fs_type` (size 0x48) was at `ffffffff80d5ce18` inside the read-only
    `.rodata` section. Offset 0x40 is `struct file_system_type.fs_supers`.
  - `put_super+0x60` is the store of `hlist_del_init(&s->s_instances)` through
    the `fs_supers` list head while releasing the old rootfs superblock. After
    init, `.rodata` is write-protected, so this store faults.
  - `init/do_mounts.c` declares `rootfs_fs_type` as mutable. With
    `CONFIG_LD_DEAD_CODE_DATA_ELIMINATION=y`, GCC compiles with
    `-ffunction-sections -fdata-sections` and places the variable in the input
    section `.data.rel.rootfs_fs_type`. The RO_DATA wildcard
    `*(.data.rel.ro*)` matches that input section name because `rootfs` starts
    with `ro`, so it is linked into `.rodata`.
  - ARM64 does not support/enable this DCE option; its `rootfs_fs_type` is in
    `.data`.
- Fix:
  - OpenWrt's `target/linux/generic/config-filter` filters
    `# CONFIG_LD_.* is not set`, so a RISC-V target-config override is dropped
    when `make kernel_oldconfig` regenerates the target config. The DCE option was
    disabled in the feed's `generic/config-7.3` instead:
    `# CONFIG_LD_DEAD_CODE_DATA_ELIMINATION is not set`.
  - Ran `make kernel_oldconfig`; the final kernel `.config` has DCE disabled and
    `CONFIG_HAVE_LD_DEAD_CODE_DATA_ELIMINATION=y` (capability only).
  - Rebuilt with `./build-milkv-duos.sh --arch riscv64 -j4` (2026-12-30
    16:33-16:44, exit code 0).
  - In the final `vmlinux`, `rootfs_fs_type` is at `ffffffff8120eec8` inside the
    writable `.data` section (`_sdata` at `ffffffff80bb7680`, `_edata` at
    `ffffffff813d2a00`), no longer in `.rodata`.
- Current final image:
  `/home/liushijiao/openwrt/bin/targets/sophgo/cv1813h/milkv-duo-riscv64.img`,
  469,762,560 bytes (448 MiB), SHA256
  `431403127426330afb23deae42c35dcc42748d4769273c8a34e3682f39cfbbfc`.
  Every entry in `sha256sums` verifies OK.
- Kernel config still has ext4 (`CONFIG_EXT4_FS=y`, `CONFIG_JBD2=y`,
  `CONFIG_FS_MBCACHE=y`) and the USB/RTC/DMA drivers. `kmod-aic8800` was rebuilt
  at 16:42-16:43; the packaged modules report vermagic
  `7.3 SMP preempt mod_unload riscv` and depend on `aic8800_bsp`. Rootfs contains
  the two modules, all 7 firmware files, init/rc/board/uci-defaults scripts,
  `/sbin/init` and `/usr/sbin/uhttpd`.
- Final `boot.sd` is 5,039,597 bytes; FIT kernel data size is 5,025,360 bytes
  (ext4-fix second image: 5,018,227; initial image: 4,541,311). FIT still reports
  Architecture RISC-V, Load/Entry `0x80200000` and config `config-cv18xx-openwrt`.
  `boot.vfat` contains `fip.bin` and `boot.sd`; FIP SHA256 is unchanged.
- Hardware re-test of the final image (2026-12-30): the image was confirmed
  usable on hardware, so the rootfs release/put_super crash is resolved. More
  detailed checks of procd services, ethernet, LuCI, USB/RTC/DMA and AIC8800
  firmware/wiphy/AP-STA can be done as needed.

## Known limits / next steps
- Both Duo S cores are now supported: `sophgo/cv1813h_arm64` (ARM64) and
  `sophgo/cv1813h` (RISC-V). The first RISC-V image failed at root mount (ext4
  missing); the second mounted ext4 and started `/sbin/init` but crashed in
  `put_super` because DCE placed `rootfs_fs_type` in read-only `.rodata`. DCE is
  disabled and the final image was rebuilt on 2026-12-30; it was confirmed usable
  on hardware on 2026-12-30. The enhanced ARM64 image still awaits hardware
  runtime verification. RISC-V Duo / Duo 256M (different boards) are not added.
- AIC8800 WiFi is now built and packaged (`kmod-aic8800`) via the mainline-adapted
  community driver; runtime wiphy/firmware/AP/STA verification is still pending.
  The ARM64 enhanced image has not been flashed, and the RISC-V final image is
  confirmed bootable/usable but its AIC8800 runtime still needs verification.
  Bluetooth BTLPM is disabled in this WiFi-focused build.
- Bootloader is still the vendor prebuilt FIP. No mainline U-Boot port in this step.
- `DEVICE_TYPE` remains `basic`, but the target defaults now explicitly add LuCI,
  dnsmasq, firewall4, wpad, wifi-scripts, iw/iwinfo, wireless-regdb, kmod-aic8800
  and Chinese LuCI translations.
- An earlier base image booted on hardware to the OpenWrt console and obtained a
  DHCP address; the enhanced image's runtime services remain to be verified.
- The iStoreOS custom nginx/Argon theme/store were not ported; LuCI uses standard
  uhttpd + Bootstrap as described above.
- `json_overview_image_info.py` prints a non-fatal warning because the custom
  legacy image recipe does not emit per-device JSON metadata; image generation
  and checksum step still succeed.
