#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-only
#
# Install the Milk-V Duo S feed integration into an OpenWrt build tree.
#
# Usage:
#   feeds/milkv-duos/scripts/install.sh
#   OPENWRT_TOPDIR=/path/to/openwrt utilities/install.sh
#
# This helper is idempotent and is intended for feed checkouts that live
# directly under feeds/milkv-duos (or any local path). It:
#   - links sophgo/ into target/linux/feeds/sophgo
#   - links libs/kmod-aic8800 into package/feeds/milkv-duos/kmod-aic8800
#   - installs generic 7.3 kernel version/config files into target/linux/generic
#   - applies the OpenWrt 25.12 package packaging patch for Linux 7.3
#
# The target/package links match what "scripts/feeds install" creates for a
# normal src-git feed. The generic kernel files and package patch cannot be
# represented directly as feed targets, so this helper installs them as well.

set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
FEED_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
FEED_NAME="${FEED_NAME:-milkv-duos}"

say() {
	printf '[milkv-duos-feed] %s\n' "$*"
}

die() {
	printf '[milkv-duos-feed] ERROR: %s\n' "$*" >&2
	exit 1
}

[ -f "$FEED_DIR/sophgo/Makefile" ] || die "missing target: $FEED_DIR/sophgo/Makefile"
[ -f "$FEED_DIR/libs/kmod-aic8800/Makefile" ] || die "missing package: $FEED_DIR/libs/kmod-aic8800/Makefile"

if [ -n "${OPENWRT_TOPDIR:-}" ]; then
	TOPDIR="$OPENWRT_TOPDIR"
else
	TOPDIR=""
	d="$FEED_DIR"
	while [ "$d" != "/" ]; do
		if [ -f "$d/rules.mk" ] && [ -d "$d/target/linux" ] && [ -d "$d/package" ]; then
			TOPDIR="$d"
			break
		fi
		d=$(dirname -- "$d")
	done
fi

[ -n "$TOPDIR" ] || die "cannot locate OpenWrt root; set OPENWRT_TOPDIR=/path/to/openwrt"
TOPDIR=$(CDPATH= cd -- "$TOPDIR" && pwd)
[ -f "$TOPDIR/rules.mk" ] || die "not an OpenWrt tree: $TOPDIR"

[ -d "$TOPDIR/target/linux/generic" ] || die "unsupported OpenWrt tree (target/linux/generic missing)"

if [ -e "$TOPDIR/target/linux/sophgo" ] && [ ! -L "$TOPDIR/target/linux/sophgo" ]; then
	die "legacy in-tree target/linux/sophgo exists; move it out of the base tree before using this feed"
fi
if [ -e "$TOPDIR/package/kernel/aic8800" ] && [ ! -L "$TOPDIR/package/kernel/aic8800" ]; then
	die "legacy in-tree package/kernel/aic8800 exists; remove it before using the feed package"
fi

link_path() {
	src="$1"
	dst="$2"
	dest_dir=$(dirname -- "$dst")
	mkdir -p "$dest_dir"

	if [ -e "$dst" ] && [ ! -L "$dst" ]; then
		die "refusing to replace non-symlink path: $dst"
	fi

	if command -v realpath >/dev/null 2>&1; then
		link_target=$(realpath --relative-to="$dest_dir" "$src" 2>/dev/null || printf '%s' "$src")
	else
		link_target="$src"
	fi
	ln -sfn "$link_target" "$dst"
}

say "OpenWrt root: $TOPDIR"
say "Feed directory: $FEED_DIR"

# 1. Target (equivalent to: scripts/feeds install sophgo)
mkdir -p "$TOPDIR/target/linux/feeds"
link_path "$FEED_DIR/sophgo" "$TOPDIR/target/linux/feeds/sophgo"
say "target/linux/feeds/sophgo -> $FEED_DIR/sophgo"

# 2. Generic kernel 7.3 support files (not part of a feed target)
for name in kernel-7.3 config-7.3; do
	src="$FEED_DIR/generic/$name"
	dst="$TOPDIR/target/linux/generic/$name"
	[ -f "$src" ] || die "missing generic kernel file: $src"
	if [ -e "$dst" ] && [ ! -L "$dst" ]; then
		if cmp -s "$src" "$dst"; then
			rm -f "$dst"
		else
			die "target/linux/generic/$name exists with different content; back it up and retry"
		fi
	fi
	link_path "$src" "$dst"
	say "target/linux/generic/$name -> $FEED_DIR/generic/$name"
done

# 3. Feed package (equivalent to: scripts/feeds install kmod-aic8800)
for link in "$TOPDIR"/package/feeds/*/kmod-aic8800; do
	[ -L "$link" ] || continue
	[ "$link" = "$TOPDIR/package/feeds/$FEED_NAME/kmod-aic8800" ] && continue
	rm -f "$link"
done
link_path "$FEED_DIR/libs/kmod-aic8800" "$TOPDIR/package/feeds/$FEED_NAME/kmod-aic8800"
say "package/feeds/$FEED_NAME/kmod-aic8800 -> $FEED_DIR/libs/kmod-aic8800"

# 4. OpenWrt 25.12.x kmod packaging changes needed by mainline Linux 7.3.
PATCH="$FEED_DIR/patches/0001-package-kernel-linux-modules-netfilter-7.3.patch"
[ -f "$PATCH" ] || die "missing packaging patch: $PATCH"
if patch -d "$TOPDIR" -p1 --dry-run -s < "$PATCH" >/dev/null 2>&1; then
	patch -d "$TOPDIR" -p1 -s < "$PATCH"
	say "applied $(basename "$PATCH")"
elif patch -d "$TOPDIR" -p1 --dry-run -R -s < "$PATCH" >/dev/null 2>&1; then
	say "packaging patch already applied"
else
	die "cannot apply or reverse $PATCH; base tree may have diverged"
fi

# Force the next metadata scan to see kernel modules defined by the feed target.
rm -f "$TOPDIR/tmp/info/.packageinfo-kernel_linux"

say "feed integration complete"
