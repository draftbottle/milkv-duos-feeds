#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
#
# One-click OpenWrt build helper for the Milk-V Duo S feed.
# Works from feeds/milkv-duos/scripts/build-milkv-duos.sh or from the
# OpenWrt-root convenience symlink ./build-milkv-duos.sh.
#
# Example:
#   cd /home/liushijiao/openwrt
#   ./build-milkv-duos.sh                       # ARM64 (default)
#   ./build-milkv-duos.sh --arch riscv64
#   ./build-milkv-duos.sh --arch riscv64 -j 8
#   ./build-milkv-duos.sh --check
#   FEED_DIR=/path/to/feed ./feeds/milkv-duos/scripts/build-milkv-duos.sh

set -Eeuo pipefail
umask 022

SCRIPT_NAME="$(basename -- "$0")"
SCRIPT_SOURCE="${BASH_SOURCE[0]}"
if command -v readlink >/dev/null 2>&1; then
	SCRIPT_SOURCE="$(readlink -f -- "$SCRIPT_SOURCE" 2>/dev/null || printf '%s' "$SCRIPT_SOURCE")"
fi
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$SCRIPT_SOURCE")" && pwd)"

find_topdir() {
	local d
	if [[ -n "${OPENWRT_TOPDIR:-}" ]]; then
		d="$OPENWRT_TOPDIR"
	else
		d="$SCRIPT_DIR"
	fi
	while [[ "$d" != "/" ]]; do
		if [[ -f "$d/rules.mk" && -d "$d/target/linux" && -d "$d/feeds" ]]; then
			printf '%s\n' "$d"
			return 0
		fi
		d="$(dirname -- "$d")"
	done
	return 1
}

TOPDIR="$(find_topdir)" || { echo "错误: 无法定位 OpenWrt 根目录，请设置 OPENWRT_TOPDIR" >&2; exit 1; }
TOPDIR="$(CDPATH= cd -- "$TOPDIR" && pwd)"
FEED_DIR="${FEED_DIR:-$TOPDIR/feeds/milkv-duos}"
FEED_DIR="$(CDPATH= cd -- "$FEED_DIR" && pwd)" || { echo "错误: 未找到 feed 目录: $FEED_DIR" >&2; exit 1; }
INSTALLER="$FEED_DIR/scripts/install.sh"
CONFIG_FILE="$TOPDIR/.config"
TARGET_ARCH="${DUO_ARCH:-arm64}"
JOBS="${JOBS:-4}"
VERBOSE="${VERBOSE:-s}"
SKIP_DEFCONFIG=0
CHECK_ONLY=0
UPDATE_SNAPSHOT="${UPDATE_CONFIG_SNAPSHOT:-1}"

usage() {
	cat <<USAGE
Milk-V Duo S OpenWrt 一键编译脚本

用法:
  $SCRIPT_NAME [选项]

选项:
  --arch ARCH         编译架构: arm64 (默认) 或 riscv64
  -j, --jobs N        并行编译任务数(默认: $JOBS，也可用环境变量 JOBS)
  --check             只做环境/配置检查并运行 make defconfig，不编译
  --no-defconfig      跳过 make defconfig(仅在确认 .config 已就绪时使用)
  -h, --help          显示本帮助

环境变量:
  JOBS=8                     覆盖并行任务数
  BUILD_LOG=/path/build.log  覆盖构建日志路径(按架构有不同的默认值)
  BUILD_VERBOSE=1            使用 make V=1(默认 V=s)
  CONFIG_SNAPSHOT=/path      配置快照路径(默认按架构选择)
  UPDATE_CONFIG_SNAPSHOT=0   构建成功后不更新配置快照
  TOOLCHAIN=/path            外部工具链路径(默认按架构选择)
  CONFIG_TEMPLATE=/path      feed 内参考配置路径(默认按架构选择)
  DUO_ARCH=riscv64           未传 --arch 时的默认架构

目标:
  arm64    sophgo/cv1813h_arm64   milk-v-duos-arm64
           bin/targets/sophgo/cv1813h_arm64/milkv-duo-arm64.img
  riscv64  sophgo/cv1813h         milk-v-duos-riscv64
           bin/targets/sophgo/cv1813h/milkv-duo-riscv64.img

说明:
  - 构建前会自动运行 feed/scripts/install.sh，创建 target/package 链接、
    安装 generic 7.3 内核配置并应用 netfilter 7.3 打包补丁。
  - 如果 .config 不存在或属于其它架构，脚本会优先从所选架构的配置快照
    恢复，其次使用 feed/configs/milkv-duos-<arch>.config 参考配置。
  - 脚本会校验所选 target/device，以及 LuCI/dnsmasq/firewall4/wpad/
    wifi-scripts/iw/iwinfo/wireless-regdb/kmod-aic8800 等软件包。
  - 所有 make 命令都从 /dev/null 读取 stdin，避免 Kconfig 交互提示
    占用终端输入；完整输出同时写入日志。
  - 可用环境变量: OPENWRT_TOPDIR, FEED_DIR, FEED_NAME, TOOLCHAIN,
    CONFIG_TEMPLATE, DUO_ARCH.
USAGE
}

die() {
	echo "错误: $*" >&2
	exit 1
}

log_info() {
	printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"
}

while (($#)); do
	case "$1" in
		--arch)
			(($# >= 2)) || die "$1 需要一个架构参数"
			TARGET_ARCH="$2"
			shift 2
			;;
		--arch=*)
			TARGET_ARCH="${1#*=}"
			shift
			;;
		-j|--jobs)
			(($# >= 2)) || die "$1 需要一个正整数参数"
			JOBS="$2"
			shift 2
			;;
		-j*)
			JOBS="${1#-j}"
			shift
			;;
		--jobs=*)
			JOBS="${1#*=}"
			shift
			;;
		--check)
			CHECK_ONLY=1
			shift
			;;
		--no-defconfig)
			SKIP_DEFCONFIG=1
			shift
			;;
		-h|--help)
			usage
			exit 0
			;;
		*)
			echo "错误: 未知选项: $1" >&2
			usage >&2
			exit 2
			;;
	esac
done

[[ "$JOBS" =~ ^[1-9][0-9]*$ ]] || die "并行任务数必须是正整数，当前为: $JOBS"
[[ -n "${BUILD_VERBOSE:-}" ]] && VERBOSE="$BUILD_VERBOSE"

case "$TARGET_ARCH" in
	arm64)
		TARGET_SUBTARGET="cv1813h_arm64"
		TARGET_DEVICE="milk-v-duos-arm64"
		TARGET_IMAGE="milkv-duo-arm64.img"
		TOOLCHAIN_GCC="aarch64-openwrt-linux-musl-gcc"
		DEFAULT_TOOLCHAIN="$TOPDIR/../toolchains/toolchain-aarch64_generic_gcc-14.3.0_musl"
		DEFAULT_LOG_FILE="$TOPDIR/../milkv-duos-build.log"
		;;
	riscv64)
		TARGET_SUBTARGET="cv1813h"
		TARGET_DEVICE="milk-v-duos-riscv64"
		TARGET_IMAGE="milkv-duo-riscv64.img"
		TOOLCHAIN_GCC="riscv64-openwrt-linux-musl-gcc"
		DEFAULT_TOOLCHAIN="$TOPDIR/../toolchains/toolchain-riscv64_generic_gcc-14.3.0_musl"
		DEFAULT_LOG_FILE="$TOPDIR/../milkv-duos-riscv64-build.log"
		;;
	*)
		die "不支持的架构: $TARGET_ARCH (可选: arm64, riscv64)"
		;;
esac

TOOLCHAIN="${TOOLCHAIN:-$DEFAULT_TOOLCHAIN}"
CONFIG_SNAPSHOT="${CONFIG_SNAPSHOT:-$TOPDIR/../openwrt-milkv-duos-$TARGET_ARCH.config}"
CONFIG_TEMPLATE="${CONFIG_TEMPLATE:-$FEED_DIR/configs/milkv-duos-$TARGET_ARCH.config}"
LOG_FILE="${BUILD_LOG:-$DEFAULT_LOG_FILE}"

# Basic environment checks
[[ "$(id -u)" -ne 0 ]] || die "请不要以 root 运行 OpenWrt 编译（会生成 root 所有的构建文件）"
[[ -d "$FEED_DIR/sophgo" ]] || die "未找到 feed target: $FEED_DIR/sophgo"
[[ -f "$FEED_DIR/libs/kmod-aic8800/Makefile" ]] || die "未找到 kmod-aic8800 feed 包: $FEED_DIR/libs/kmod-aic8800"
[[ -x "$INSTALLER" ]] || die "未找到 feed 安装脚本: $INSTALLER"
[[ -d "$TOOLCHAIN" ]] || die "未找到外部工具链目录: $TOOLCHAIN"
[[ -x "$TOOLCHAIN/bin/$TOOLCHAIN_GCC" ]] || die "未找到可执行交叉编译器: $TOOLCHAIN/bin/$TOOLCHAIN_GCC"
command -v make >/dev/null 2>&1 || die "系统中未找到 make"
command -v gcc >/dev/null 2>&1 || die "系统中未找到 host gcc"

config_has_selected_target() {
	local cfg="$1"
	grep -qxF -- "CONFIG_TARGET_sophgo_${TARGET_SUBTARGET}=y" "$cfg" &&
		grep -qxF -- "CONFIG_TARGET_sophgo_${TARGET_SUBTARGET}_DEVICE_${TARGET_DEVICE}=y" "$cfg"
}

# Restore .config if it is missing or belongs to the other architecture.
if [[ ! -f "$CONFIG_FILE" ]] || ! config_has_selected_target "$CONFIG_FILE"; then
	if [[ -f "$CONFIG_FILE" ]]; then
		log_info "当前 .config 不属于所选架构 $TARGET_ARCH，切换到 $TARGET_ARCH"
	fi
	restore_from=""
	if [[ -f "$CONFIG_SNAPSHOT" ]]; then
		restore_from="$CONFIG_SNAPSHOT"
	elif [[ -f "$CONFIG_TEMPLATE" ]]; then
		restore_from="$CONFIG_TEMPLATE"
	fi
	[[ -n "$restore_from" ]] || die "未找到所选架构的配置，且配置快照/feed 参考配置均不存在: $CONFIG_SNAPSHOT / $CONFIG_TEMPLATE"
	cp -f "$restore_from" "$CONFIG_FILE"
	log_info "已从配置恢复 ($TARGET_ARCH): $restore_from"
fi

validate_config() {
	local cfg="$1"
	local -a missing=()
	local -a required=(
		'CONFIG_TARGET_sophgo=y'
		"CONFIG_TARGET_sophgo_${TARGET_SUBTARGET}=y"
		"CONFIG_TARGET_sophgo_${TARGET_SUBTARGET}_DEVICE_${TARGET_DEVICE}=y"
		'CONFIG_EXTERNAL_TOOLCHAIN=y'
		'CONFIG_PACKAGE_luci=y'
		'CONFIG_PACKAGE_dnsmasq=y'
		'CONFIG_PACKAGE_firewall4=y'
		'CONFIG_PACKAGE_wpad-basic-mbedtls=y'
		'CONFIG_PACKAGE_wifi-scripts=y'
		'CONFIG_PACKAGE_iw=y'
		'CONFIG_PACKAGE_iwinfo=y'
		'CONFIG_PACKAGE_wireless-regdb=y'
		'CONFIG_PACKAGE_kmod-aic8800=y'
	)

	
	for line in "${required[@]}"; do
		if ! grep -qxF -- "$line" "$cfg"; then
			missing+=("$line")
		fi
	done

	if ((${#missing[@]})); then
		{
			echo "当前 .config 不满足所选架构 ($TARGET_ARCH) 的 Milk-V Duo S 增强镜像构建要求。"
			echo "缺少以下配置:"
			printf '  %s\n' "${missing[@]}"
			echo
			echo "可恢复所选架构已验证的配置快照后重试:"
			echo "  cp '$CONFIG_SNAPSHOT' '$CONFIG_FILE'"
			if [[ -f "$CONFIG_TEMPLATE" ]]; then
				echo "或使用 feed 内的参考配置:"
				echo "  cp '$CONFIG_TEMPLATE' '$CONFIG_FILE'"
			fi
		} >&2
		return 1
	fi
	return 0
}

validate_config "$CONFIG_FILE" || exit 1

# Install/refresh feed integration (target, kmod package, generic kernel files,
# and the OpenWrt 25.12 packaging patch). The helper is idempotent.
log_info "接入 feed: $FEED_DIR"
"$INSTALLER" || die "feed 接入失败"
log_info "feed 接入完成"

cd "$TOPDIR"

run_make_defconfig() {
	log_info "运行 make defconfig"
	make defconfig </dev/null || return $?
	validate_config "$CONFIG_FILE" || return 1
}

run_build() {
	if ((SKIP_DEFCONFIG == 0)); then
		echo "[1/2] make defconfig"
		make defconfig </dev/null || return $?
		validate_config "$CONFIG_FILE" || return 1
	else
		echo "[1/2] 跳过 make defconfig (--no-defconfig)"
	fi

	echo "[2/2] make -j$JOBS world V=$VERBOSE"
	make -j"$JOBS" world V="$VERBOSE" </dev/null || return $?
}

if ((CHECK_ONLY == 1)); then
	log_info "环境检查通过:arch=$TARGET_ARCH, target=sophgo/$TARGET_SUBTARGET, device=$TARGET_DEVICE"
	log_info "feed: $FEED_DIR"
	log_info "工具链: $TOOLCHAIN"
	if ((SKIP_DEFCONFIG == 0)); then
		run_make_defconfig
	fi
	log_info "仅检查模式完成，未编译。"
	exit 0
fi

mkdir -p "$(dirname -- "$LOG_FILE")"
: > "$LOG_FILE"

log_info "开始编译 Milk-V Duo S OpenWrt 增强镜像 ($TARGET_ARCH)"
log_info "目标: sophgo/$TARGET_SUBTARGET, device: $TARGET_DEVICE"
log_info "feed: $FEED_DIR"
log_info "并行任务: $JOBS, 日志: $LOG_FILE"
log_info "工具链: $TOOLCHAIN"

{
	echo "===== Milk-V Duo S OpenWrt build ====="
	echo "started: $(date '+%Y-%m-%d %H:%M:%S %z')"
	echo "topdir: $TOPDIR"
	echo "feed: $FEED_DIR"
	echo "arch: $TARGET_ARCH"
	echo "target: sophgo/$TARGET_SUBTARGET"
	echo "device: $TARGET_DEVICE"
	echo "config: $CONFIG_FILE"
	echo "toolchain: $TOOLCHAIN"
	echo "jobs: $JOBS"
	echo "verbose: V=$VERBOSE"
	echo
} >> "$LOG_FILE"

set +e
run_build 2>&1 | tee -a "$LOG_FILE"
build_rc=${PIPESTATUS[0]}
set -e

if ((build_rc != 0)); then
	echo >&2
	echo "构建失败 (exit $build_rc)。" >&2
	echo "完整日志: $LOG_FILE" >&2
	echo "----- 日志末尾 -----" >&2
	tail -n 50 "$LOG_FILE" >&2 || true
	exit "$build_rc"
fi

IMAGE="$TOPDIR/bin/targets/sophgo/$TARGET_SUBTARGET/$TARGET_IMAGE"
if [[ ! -f "$IMAGE" ]]; then
	echo "错误: 构建命令成功，但未生成预期镜像: $IMAGE" >&2
	exit 1
fi

if [[ "$UPDATE_SNAPSHOT" == "1" ]]; then
	if cp -f "$CONFIG_FILE" "$CONFIG_SNAPSHOT" 2>/dev/null; then
		log_info "已更新配置快照: $CONFIG_SNAPSHOT"
	else
		log_info "警告: 配置快照更新失败，请检查权限: $CONFIG_SNAPSHOT"
	fi
fi

echo >> "$LOG_FILE"
echo "finished: $(date '+%Y-%m-%d %H:%M:%S %z')" >> "$LOG_FILE"
echo "image: $IMAGE" >> "$LOG_FILE"
sha256sum "$IMAGE" >> "$LOG_FILE"

log_info "构建成功"
echo
ls -lh "$IMAGE"
sha256sum "$IMAGE"
echo
log_info "完整日志: $LOG_FILE"
