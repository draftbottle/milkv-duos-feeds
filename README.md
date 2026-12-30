# Milk-V Duo S OpenWrt Feed

面向 **Milk-V Duo S（Sophgo SG2000 / CV1813H）** 的第三方 OpenWrt feed，
同时支持该开发板的两个核心：

- **ARM64**：Cortex-A53，target `sophgo/cv1813h_arm64`
- **RISC-V**：T-Head C906（RV64GC），target `sophgo/cv1813h`

当前基于 OpenWrt **25.12.7** 与 mainline Linux **7.3**，提供 LuCI、
dnsmasq、firewall4 以及 AIC8800 SDIO WiFi 的完整镜像构建。两个架构共用同一套
网络、WiFi 固件、AIC8800 初始化和设备树打包逻辑。

> 这是独立维护的第三方 feed，不是 OpenWrt 官方 feed。内核 7.3 不是
> OpenWrt 25.12.7 自带版本，因此除了 feed target 之外，还需要安装
> `generic/` 下的内核 7.3 配置文件和 `patches/` 下的 OpenWrt 打包补丁。

## 支持的目标

| 核心 | OpenWrt target | 设备 ID | 输出镜像 |
| --- | --- | --- | --- |
| ARM64 (Cortex-A53) | `sophgo/cv1813h_arm64` | `milk-v-duos-arm64` | `milkv-duo-arm64.img` |
| RISC-V (T-Head C906) | `sophgo/cv1813h` | `milk-v-duos-riscv64` | `milkv-duo-riscv64.img` |

两个架构都使用 mainline Linux 7.3 的设备树和 SoC 驱动，镜像都采用 128 MiB
FAT boot 分区加 320 MiB ext4 rootfs 的 SD 卡布局。

## RISC-V 支持文件

RISC-V 支持以 feed 原生文件维护，不需要额外向基础 OpenWrt 树打补丁：

| 路径 | 内容 |
| --- | --- |
| `sophgo/Makefile` | 定义 `cv1813h`（RISC-V）和 `cv1813h_arm64`（ARM64）两个子目标 |
| `sophgo/cv1813h/target.mk` | `ARCH:=riscv64`、`CPU_TYPE:=generic` |
| `sophgo/cv1813h/config-7.3` | Linux 7.3 RISC-V 内核配置，包含 ext4、USB、RTC、DMA/DMAMUX 等修复 |
| `sophgo/base-files/` | 两个架构共享的 board.d、AIC8800 初始化、WiFi 固件 |
| `sophgo/image/cv1813h.mk` | RISC-V 设备 `milk-v-duos-riscv64` 与 mainline DTS |
| `sophgo/image/multi-riscv64.its` | RISC-V FIT 配方（`0x80200000`、`config-cv18xx-openwrt`） |
| `sophgo/image/genimage-riscv64.cfg` | boot.vfat + rootfs.ext4 两分区布局 |
| `sophgo/image/firmware/cv1813h/fip.bin` | 预编译 RISC-V FIP（来源说明见同目录 README） |
| `generic/config-7.3` | 两个架构共享的 Linux 7.3 基础配置；RISC-V 在此关闭 `CONFIG_LD_DEAD_CODE_DATA_ELIMINATION` |
| `configs/milkv-duos-riscv64.config` | RISC-V OpenWrt 参考 `.config` |
| `scripts/build-milkv-duos.sh` | 一键构建脚本，支持 `--arch riscv64` |
| `scripts/install.sh` | 建立 target/package/generic 链接并应用打包补丁 |

补充说明：

- `sophgo/patches-7.3/` 中的 `100-*`、`101-*` 是 CVITEK EPHY 与 AIC8800
  内核源码补丁，两个架构共享。
- `patches/0001-package-kernel-linux-modules-netfilter-7.3.patch` 是
  OpenWrt 25.12.7 的 Linux 7.3 kmod 打包补丁，两个架构共享。
- RISC-V 调试阶段试过的旧 GCC 10 / musl 1.2.2 兼容补丁（zstd、odhcp6c、
  nftables、ucode）已全部移除；当前 feed 不依赖这些补丁。

## 功能

- mainline Linux **7.3** target 配置与镜像配方，包含 SG2000 SoC 驱动
- CVITEK CV182XA 内部以太网 PHY 驱动
- AIC8800 SDIO WiFi 驱动（`aic8800_bsp.ko` + `aic8800_fdrv.ko`）
- AIC8800 固件安装到 `/lib/firmware/aic8800/`
- 默认启用 LuCI、uhttpd、dnsmasq、firewall4/nftables、wpad-basic-mbedtls
- 默认启用 `wifi-scripts`、`iw`、`iwinfo`、`wireless-regdb`
- 单网口默认作为上游 LAN 的 DHCP 客户端；首启自动关闭 LAN 上
  DHCPv4/DHCPv6/RA 服务，避免与上游路由器冲突
- 默认生成禁用状态的无线配置，进入 LuCI 配置 SSID/密码后启用即可
- 两个核心共享 `sophgo/base-files` 中的网络、初始化脚本和 WiFi 固件

## 目录结构

| 路径 | 说明 |
| --- | --- |
| `sophgo/` | OpenWrt feed target，对应 `target/linux/feeds/sophgo` |
| `sophgo/base-files/` | 两个架构共享的 board.d、AIC8800 初始化和 WiFi 固件 |
| `sophgo/files-7.3/` | 以太网 PHY 驱动、AIC8800 驱动源码等内核文件 |
| `sophgo/patches-7.3/` | 内核 Kconfig/Makefile 接入补丁 |
| `sophgo/cv1813h/` | RISC-V 子目标、内核配置 |
| `sophgo/cv1813h_arm64/` | ARM64 子目标与内核配置 |
| `sophgo/image/` | ARM64/RISC-V 设备定义、FIT 和 genimage 配方、预编译 FIP |
| `libs/kmod-aic8800/` | `kmod-aic8800` OpenWrt 包 |
| `generic/` | Linux 7.3 generic `kernel-7.3` 与 `config-7.3` |
| `patches/` | 基树 kmod 打包兼容补丁（Linux 7.3 的 netfilter 依赖） |
| `scripts/install.sh` | 把 feed 接入 OpenWrt 主树的幂等安装脚本 |
| `scripts/build-milkv-duos.sh` | 一键构建脚本（OpenWrt 根目录保留同名软链接） |
| `configs/milkv-duos-arm64.config` | ARM64 参考 `.config` |
| `configs/milkv-duos-riscv64.config` | RISC-V 参考 `.config` |
| `docs/MIGRATION.md` | 迁移、驱动适配与验证记录 |
| `docs/aic8800-mainline-7.3-adaptation.patch` | AIC8800 驱动相对上游 7.1 源码的 7.3 适配 diff |

## 依赖

- OpenWrt 25.12.7 基础树
- `feeds/luci`、`feeds/packages` 等标准 feed（用于 LuCI 和用户态包）
- Linux 7.3 内核源码 tarball（OpenWrt 构建时自动下载到 `dl/`）
- ARM64：OpenWrt 25.12.7 官方 `armsr/armv8` GCC 14.3.0 musl 工具链
- RISC-V：OpenWrt 25.12.7 官方 `sifiveu/generic` GCC 14.3.0 musl 工具链

构建脚本会校验 `make`、host `gcc`，并且拒绝以 root 身份运行。

### ARM64 工具链

默认目录：

```text
$(TOPDIR)/../toolchains/toolchain-aarch64_generic_gcc-14.3.0_musl
```

可以通过环境变量 `TOOLCHAIN=/path/to/toolchain` 覆盖；如果手工运行 `make`，
请同时修改 `.config` 中的 `CONFIG_TOOLCHAIN_ROOT`。

### RISC-V 工具链

下载地址：

```text
https://downloads.openwrt.org/releases/25.12.7/targets/sifiveu/generic/openwrt-toolchain-25.12.7-sifiveu-generic_gcc-14.3.0_musl.Linux-x86_64.tar.zst
```

- SHA256：`2c266de936374b346b7e25690ede634d470eb282d8bf30298cc031f70696ead1`
- 解压后的版本：GCC **14.3.0**，musl **1.2.5**
- 编译器前缀：`riscv64-openwrt-linux-musl-`
- 默认目录（当前工作区）：

```text
$(TOPDIR)/../toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl
```

一键脚本的 RISC-V 默认工具链目录即指向该路径。如果工具链放在别处，请用
`TOOLCHAIN=/path/to/toolchain` 覆盖，并保证 `.config` 的
`CONFIG_TOOLCHAIN_ROOT` 指向同一目录。

RISC-V 参考配置中的 `FILE_SPEC` 已按官方工具链的 `./lib/...` 布局写成
相对路径，例如：

```text
CONFIG_LIBC_FILE_SPEC="./lib/ld-musl-riscv64.so.1 ./lib/libc.so"
CONFIG_LIBGCC_FILE_SPEC="./lib/libgcc_s.so.1"
CONFIG_LIBATOMIC_FILE_SPEC="./lib/libatomic.so.1 ./lib/libatomic.so.1.2.0"
```

该官方工具链的 `bin/riscv64-openwrt-linux-musl-gcc` 自带 OpenWrt 包装脚本，
因此 `CONFIG_TOOLCHAIN_BIN_PATH` 保持默认的 `./usr/bin ./bin` 即可，不需要
额外的 staged compiler wrapper。官方工具链的
`lib/ld-musl-riscv64.so.1 -> libc.so` 会由 libc 包安装到 rootfs 的 `/lib`，
无需额外的 base-files 符号链接。

RISC-V 用户态使用 `CPU_TYPE:=generic` 和 `-march=rv64gc -mabi=lp64d` 编译。

## 本地使用

当前仓库直接位于 OpenWrt 的 `feeds/milkv-duos` 下。运行：

```bash
cd /home/liushijiao/openwrt
./feeds/milkv-duos/scripts/install.sh
./feeds/milkv-duos/scripts/build-milkv-duos.sh --check --arch arm64
./feeds/milkv-duos/scripts/build-milkv-duos.sh --check --arch riscv64
```

OpenWrt 根目录保留了兼容用的软链接：

```bash
./build-milkv-duos.sh --arch arm64 -j 8
./build-milkv-duos.sh --arch riscv64 -j 8
```

默认架构仍是 `arm64`；使用 `--arch riscv64` 编译 RISC-V 镜像。脚本会根据所选
架构自动切换到对应配置快照/feed 参考配置，并在构建成功后更新对应快照：

```text
/home/liushijiao/openwrt-milkv-duos-arm64.config
/home/liushijiao/openwrt-milkv-duos-riscv64.config
```

`install.sh` 会做以下事情（全部幂等）：

1. `target/linux/feeds/sophgo -> ../../../feeds/milkv-duos/sophgo`
2. `target/linux/generic/kernel-7.3`、`config-7.3` 软链接到 `generic/`
3. `package/feeds/milkv-duos/kmod-aic8800` 软链接到 `libs/kmod-aic8800/`
4. 对 `package/kernel/linux/modules/netfilter.mk` 应用
   `patches/0001-package-kernel-linux-modules-netfilter-7.3.patch`

> 不要把 `src-link milkv-duos` 指向 `feeds/milkv-duos` 自己：OpenWrt 的
> `scripts/feeds update` 对 `src-link` 会删除并重建 `feeds/<name>`，可能删掉
> 当前本地仓库。本地目录请使用 `scripts/install.sh`。
>
> `make distclean` 和 `scripts/feeds clean` 也会删除整个 `feeds/` 目录。
> 在推到 GitHub 或备份前，不要对当前目录执行这些清理命令。

## 发布为 GitHub feed

仓库内容可以直接作为 `src-git` feed 使用。首次发布到 GitHub 时可执行：

```bash
cd feeds/milkv-duos
git init -b main
git add .
git commit -m "Initial import: Milk-V Duo S OpenWrt feed"
git remote add origin git@github.com:<user>/<milkv-duos-repo>.git
git push -u origin main
```

请把 `<user>`、`<milkv-duos-repo>` 替换为实际 GitHub 用户名和仓库名。当前
工作区没有自动执行 `git init`、提交或推送。

创建并推送仓库后，在 OpenWrt 的 `feeds.conf` 中加入（分支名按实际情况替换）：

```
src-git milkv-duos https://github.com/<user>/<milkv-duos-repo>.git;main
```

然后：

```bash
cd /home/liushijiao/openwrt
./scripts/feeds update -a
./scripts/feeds install -a
./scripts/feeds install sophgo kmod-aic8800
./feeds/milkv-duos/scripts/install.sh
make defconfig
make -j$(nproc) world V=s
```

`scripts/feeds install sophgo kmod-aic8800` 会创建 target/package 链接；
`install.sh` 还会补充 generic 7.3 文件和 OpenWrt 打包补丁，并保证重复运行
不会出错。RISC-V 与 ARM64 是两个独立子目标，切换 `--arch` 或重新运行
`make defconfig` 即可使用对应配置。

如果仓库没有放在 OpenWrt 树内，或名称不是 `milkv-duos`，运行 `install.sh`
前设置：

```bash
OPENWRT_TOPDIR=/path/to/openwrt FEED_DIR=/path/to/feed ./scripts/install.sh
```

## GitHub Actions 自动构建

仓库内的 `.github/workflows/build.yml` 会在推送到 GitHub 后自动构建 Duo S 的
ARM64 和 RISC-V 两个镜像：

- 触发方式：每次 `push`、`pull_request`，以及 Actions 页面上的手动
  `workflow_dispatch`；
- 使用 GitHub-hosted `ubuntu-latest` runner，ARM64 与 RISC-V 两个架构并行构建；
- 每次构建都从 <https://github.com/openwrt/openwrt.git> 拉取 OpenWrt
  `v25.12.7`，执行 `./scripts/feeds update -a` 和
  `./scripts/feeds install -a`；
- 下载并校验 OpenWrt 25.12.7 官方预编译工具链（GCC 14.3.0、musl 1.2.5），
  解压到与 OpenWrt 源码目录同级的 `toolchains/`，供
  `configs/milkv-duos-arm64.config` 和 `configs/milkv-duos-riscv64.config` 使用：
  - ARM64：`armsr/armv8`
  - RISC-V：`sifiveu/generic`
- 调用仓库内的 `scripts/build-milkv-duos.sh --arch <arm64|riscv64>` 完成 feed
  接入、`make defconfig` 和 `make world`，最终校验 `sha256sums`。

构建完成后，可在对应 workflow run 的 **Artifacts** 中下载：

| Artifact | 内容 |
| --- | --- |
| `milkv-duos-arm64` | `milkv-duo-arm64.img`、`sha256sums`、manifest |
| `milkv-duos-riscv64` | `milkv-duo-riscv64.img`、`sha256sums`、manifest |
| `milkv-duos-<arch>-build-log` | 完整构建日志（保留 7 天） |

镜像 artifact 保留 30 天。工作流只构建 Duo S 的两个核心，不包含 Duo 和
Duo 256M；它也不会自动创建 GitHub Release。该流程使用公开的 OpenWrt 源码、
feed 和官方工具链，不需要额外 secrets 或自建 runner。

## 配置与工具链

- 直接使用现有 `.config`，或选择 `configs/milkv-duos-arm64.config` /
  `configs/milkv-duos-riscv64.config`。
- 参考配置默认包含 LuCI、dnsmasq、firewall4、wpad、wifi-scripts、iw、
  iwinfo、wireless-regdb、kmod-aic8800 等包。
- 两个架构分别使用自己的子目标内核配置：
  - `sophgo/cv1813h_arm64/config-7.3`
  - `sophgo/cv1813h/config-7.3`
- RISC-V 目标使用 mainline Linux 7.3 的 `arch/riscv/boot/dts/sophgo/`，并启用
  T-Head C906 的 `ERRATA_THEAD` / MAE / CMO；kernel 侧不需要替换设备树。
- ARM64 的 `.config` 中 `CONFIG_TOOLCHAIN_ROOT` 默认指向
  `$(TOPDIR)/../toolchains/toolchain-aarch64_generic_gcc-14.3.0_musl`。
- RISC-V 的 `.config` 中 `CONFIG_TOOLCHAIN_ROOT` 默认指向
  `$(TOPDIR)/../toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl`。
  如果你的工具链不在该位置，请在 `make defconfig` 前修改它。
- 需要重新选择标准 feed 包时，先执行 `./scripts/feeds update -a` 和
  `./scripts/feeds install -a`，再执行 `make menuconfig` 或
  `./build-milkv-duos.sh --arch <arm64|riscv64> --check`。
- 一键脚本默认使用 `JOBS=4`、`V=s`，ARM64 日志写入
  `/home/liushijiao/milkv-duos-build.log`，RISC-V 日志写入
  `/home/liushijiao/milkv-duos-riscv64-build.log`；可通过 `JOBS`、`BUILD_LOG`、
  `CONFIG_SNAPSHOT`、`TOOLCHAIN` 等环境变量覆盖。

## 构建产物

ARM64：

```text
bin/targets/sophgo/cv1813h_arm64/
├── milkv-duo-arm64.img
├── boot.vfat
├── rootfs.ext4
├── sha256sums
└── openwrt-sophgo-cv1813h_arm64-milk-v-duos-arm64.manifest
```

RISC-V：

```text
bin/targets/sophgo/cv1813h/
├── milkv-duo-riscv64.img
├── boot.vfat
├── rootfs.ext4
├── sha256sums
└── openwrt-sophgo-cv1813h-milk-v-duos-riscv64.manifest
```

镜像包含 FIT 格式 `boot.sd`、预编译 `fip.bin`、ext4 rootfs、内核 7.3、
AIC8800 固件与驱动，以及标准 OpenWrt LuCI/dnsmasq/firewall4 用户态。

ARM64 镜像分区为 boot + 2 MiB misc + rootfs；RISC-V 沿用旧 vizos 镜像的
boot + rootfs 两分区布局，与预编译 RISC-V FIP 的启动参数匹配。

## 预编译 FIP

两个架构都使用预编译 `fip.bin`，没有从 U-Boot 源码重新生成：

- ARM64：`sophgo/image/firmware/cv1813h_arm64/fip.bin`，来自
  `duo-buildroot-sdk-v2` ARM64 Duo S SD 构建。
- RISC-V：`sophgo/image/firmware/cv1813h/fip.bin`，来自旧
  iStoreOS/vizos RISC-V Duo S 构建，包含 BL2、OpenSBI 和 vendor U-Boot
  2021.10；U-Boot 加载 FAT 分区中的 `boot.sd`，并启动 FIT 配置
  `config-cv18xx-openwrt`（内核加载/入口地址 `0x80200000`）。原始 U-Boot
  来源是 vizos `uboot-sophgo` 使用的 <https://github.com/draftbottle/uboot-sophgo>。

RISC-V FIP 的 SHA256：

```text
314d313d1eaee19f0a1d08a4f7b182d67d43d17052674e5b5e5e7977481bc8d4
```

## 设备树（DTS）

Linux 7.3 已经包含 Milk-V Duo S 的两个架构设备树，因此 feed 不重复保存：

- ARM64：`arch/arm64/boot/dts/sophgo/sg2000-milkv-duo-s.dts`
- RISC-V：`arch/riscv/boot/dts/sophgo/sg2000-milkv-duo-s.dts`

设备定义分别在：

```make
# sophgo/image/cv1813h_arm64.mk
DEVICE_DTS_DIR := $(LINUX_DIR)/arch/arm64/boot/dts/sophgo
DEVICE_DTS := sg2000-milkv-duo-s
```

```make
# sophgo/image/cv1813h.mk
DEVICE_DTS_DIR := $(LINUX_DIR)/arch/riscv/boot/dts/sophgo
DEVICE_DTS := sg2000-milkv-duo-s
```

构建时生成的 `sg2000-milkv-duo-s.dtb` 会被 `multi-arm64.its` /
`multi-riscv64.its` 打包进 `boot.sd` 的 FIT 镜像。

旧 iStoreOS/vizos 使用 5.15 内核，主线中没有完整的 Duo S 设备树，因此必须在
target 内维护本地 DTS。现在切到 mainline 7.3 后，不需要复制未修改的上游设备树。

如需修改设备树（LED、GPIO、USB、SDIO/WiFi 电源或外设节点），推荐在
`sophgo/patches-7.3/` 下新增内核补丁，修改对应架构
`arch/<arm64|riscv>/boot/dts/sophgo/` 中的文件；OpenWrt 会在编译内核前自动
应用。只有在需要完全替换为自定义 DTS 时，才需要把 DTS 放进 feed 并调整
`DEVICE_DTS_DIR`。

## 验证

- 2026-12-30 使用 OpenWrt 的 `targetinfo`/`packageinfo` 扫描逻辑验证 feed：
  发现 target `sophgo`、子目标 `sophgo/cv1813h`（Target-Arch `riscv64`，
  packages `riscv64_generic`）、子目标 `sophgo/cv1813h_arm64` 以及包
  `kmod-aic8800`。
- ARM64 在 `make target/linux/clean` 后通过一键脚本完整重建，生成镜像 SHA256：
  `e8892e0f7d61090e43499cc77f4b673325f1607c95c1e6a8dc3ba6df8e983389`。
  本轮把 `base-files` 提升到 target 级并新增 RISC-V 子目标后，再次执行
  `./build-milkv-duos.sh --check --arch arm64` 通过（仅环境/配置检查，未重新
  打包 ARM64 镜像）。
- RISC-V 于 2026-12-30 使用官方 OpenWrt 25.12.7 `sifiveu/generic`
  GCC 14.3.0 / musl 1.2.5 工具链完整构建成功
  （`./build-milkv-duos.sh --arch riscv64 -j4`）。
- RISC-V 首次实机启动记录（2026-12-30，镜像 SHA256
  `d26fbaa1637ddf0a5add2cd8ffe73036bafc4bd70cf3510e64e03e9cb9615099`）：
  BL2/OpenSBI/U-Boot 正常，Linux 7.3 启动并打印 `Machine model: Milk-V Duo S`，
  识别 SD 卡为 `mmcblk0`，分区 `mmcblk0p1`（boot，131072 KiB）和
  `mmcblk0p2`（rootfs，327680 KiB）均正确；但挂载根分区失败：

  ```text
  VFS: Cannot open root device "/dev/mmcblk0p2" ... error -19
  List of all bdev filesystems:
    squashfs
    vfat
  ```

  原因是刷新 RISC-V 内核配置时缺少 ARM64 已有的
  `CONFIG_EXT4_FS` / `CONFIG_JBD2` / `CONFIG_FS_MBCACHE`，内核没有内置 ext4。
- 已在 RISC-V target 内核配置中补齐 ext4，并同时补上 DTS 已启用但配置中缺失
  的 USB（DWC2 + Sophgo USB2 PHY + USB 存储）、CV1800 RTC 和 DMA/DMAMUX 驱动，
  重新构建得到修复 ext4 后的第二个镜像（SHA256
  `9347b1f1c5c21a5d45a527dca9699eed87bd2a99239cea59eed6f2140e7b2aa8`）。
- RISC-V 第二次实机启动记录（上述 `9347b1f1...` 镜像）：rootfs 已成功以 ext4
  读写方式挂载并切换到新 rootfs，`/sbin/init` 开始运行；但随后内核在
  `put_super+0x60/0xd8` 崩溃：

  ```text
  EXT4-fs (mmcblk0p2): mounted filesystem ... r/w with ordered data mode
  VFS: Mounted root (ext4 filesystem) on device 179:2.
  VFS: Pivoted into new rootfs
  Run /sbin/init as init process
  Unable to handle kernel paging request at virtual address ffffffff80d5ce58
  epc : put_super+0x60/0xd8
  Call Trace: put_super <- cleanup_mnt <- task_work_run <- ...
  Kernel panic - not syncing: Fatal exception
  ```

  崩溃地址正好是 `rootfs_fs_type + 0x40`（即 `fs_supers`）。原因是
  `CONFIG_LD_DEAD_CODE_DATA_ELIMINATION=y` 让编译器把 `rootfs_fs_type` 放进
  `.data.rel.rootfs_fs_type` 输入段，而链接脚本的只读通配符
  `*(.data.rel.ro*)` 因 `rootfs` 以 `ro` 开头误匹配了它，最终该可变结构被放进
  初始化后变为只读的 `.rodata`。内核卸载旧 rootfs 时 `put_super` 修改
  `fs_supers` 链表就触发页错误。ARM64 不支持该 DCE 选项，所以不受影响。
- 已在 feed 的 `generic/config-7.3` 中关闭
  `CONFIG_LD_DEAD_CODE_DATA_ELIMINATION`（OpenWrt 的 `config-filter` 会过滤
  target 配置中的 `CONFIG_LD_*`，所以必须改 generic 配置）。重新构建后的内核
  中 `rootfs_fs_type` 位于 `0xffffffff8120eec8` 的可写 `.data` 段，不再位于
  `.rodata`。当前镜像：

  ```text
  bin/targets/sophgo/cv1813h/milkv-duo-riscv64.img
  大小：469,762,560 字节（448 MiB）
  SHA256：431403127426330afb23deae42c35dcc42748d4769273c8a34e3682f39cfbbfc
  ```

  `sha256sums` 中所有条目校验通过。manifest 包含 `luci`、`uhttpd`、
  `dnsmasq`、`firewall4`、`nftables-json`、`wpad-basic-mbedtls`、
  `wifi-scripts`、`iw`、`iwinfo`、`wireless-regdb`、`kmod-aic8800`
  及三份中文 LuCI 翻译。rootfs 中已确认：
  - `/lib/ld-musl-riscv64.so.1` 符号链接和 `/lib/libc.so`（ELF 64 位 RISC-V）
  - `/lib/modules/7.3/aic8800_bsp.ko`、`/lib/modules/7.3/aic8800_fdrv.ko`
    （ELF 64 位 RISC-V，vermagic `7.3 SMP preempt mod_unload riscv`）
  - `/lib/firmware/aic8800/` 下全部 7 个 AIC8800 固件文件
  - `/etc/init.d/aic8800`、`/etc/rc.d/S15aic8800`、
    `/etc/board.d/02_network`、`/etc/uci-defaults/99-milkv-duos-lan-services`
  - `boot.vfat` 内含 `fip.bin` 与 `boot.sd`
  - FIT：`Architecture: RISC-V`，load/entry `0x80200000`，配置
    `config-cv18xx-openwrt`，内核数据大小 5,025,360 字节；`boot.sd` 5,039,597
    字节
  - 预编译 FIP 的 SHA256 仍为
    `314d313d1eaee19f0a1d08a4f7b182d67d43d17052674e5b5e5e7977481bc8d4`
  - 内核 `System.map` 存在 `ext4_fs_type`；`CONFIG_EXT4_FS=y`、`CONFIG_JBD2=y`、
    `CONFIG_FS_MBCACHE=y`；USB DWC2、CV1800 RTC、DW AXI DMA、CV1800B DMAMUX
    的目标文件与符号均已编入新内核；内核配置中
    `# CONFIG_LD_DEAD_CODE_DATA_ELIMINATION is not set`，`rootfs_fs_type`
    位于可写的 `.data` 段

  最终镜像已由实机确认可以正常启动使用（2026-12-30）。LuCI、以太网、
  USB/RTC/DMA 与 AIC8800 等具体功能可按需继续验证。

每次重建都会重新生成 ext4 UUID，因此镜像哈希会变化；以构建脚本最后输出为准。

## 已知限制

- RISC-V 第一版镜像因缺少 ext4 停在根分区挂载，第二版已能挂载 ext4 并启动
  `/sbin/init`，但因 `rootfs_fs_type` 被错误放进只读段而在 `put_super` 崩溃；
  已关闭 DCE 并重新构建新镜像，最终镜像已实机确认可以启动使用。USB/RTC/DMA
  及 AIC8800 的具体功能仍可按需上板确认；当前预编译 FIP 来自旧 vizos 构建
  （BL2/OpenSBI/vendor U-Boot）。
- ARM64 增强镜像已通过构建和离线验证；在真实硬件上运行 LuCI/dnsmasq/
  firewall/AIC8800 的完整增强验证仍需刷机后完成。
- 当前只启用 AIC8800 WiFi；`aic8800_btlpm` 蓝牙模块未构建。
- 当前没有从源码构建 U-Boot：RISC-V FIP 是预编译二进制，ARM64 也是预编译 FIP。
- netfilter 打包补丁针对 OpenWrt 25.12.7 的
  `package/kernel/linux/modules/netfilter.mk`；若上游文件变化，需要更新
  `patches/` 中的补丁。
- Linux 7.3 不是 OpenWrt 25.12.7 默认内核；建议始终通过本 feed 的
  `install.sh` 或一键构建脚本准备构建树。

## 许可

本 feed 中新增的 OpenWrt target/包代码按 GPL-2.0-only 提供。
AIC8800 驱动来自社区 `aic8800-milkv-duo-s` 仓库，其原始许可证保存在
`sophgo/files-7.3/drivers/net/wireless/aicsemi/LICENSE`。其他组件遵循各自
原始许可证。预编译 FIP 来自 Sophgo/iStoreOS 构建产物，受其原始 U-Boot/OpenSBI
许可证约束；OpenWrt 官方工具链本身不在本仓库中再分发。

## 上游参考

- 社区 AIC8800 驱动：<https://gitlab.com/DeepHorizons/aic8800-milkv-duo-s>
- OpenWrt 25.12.7 RISC-V 工具链：
  <https://downloads.openwrt.org/releases/25.12.7/targets/sifiveu/generic/>
- Milk-V Duo S：<https://milkv.io/docs/duo/getting-started/duos>
- OpenWrt：<https://openwrt.org/>
