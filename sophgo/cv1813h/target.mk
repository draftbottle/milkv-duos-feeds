# SPDX-License-Identifier: GPL-2.0-only

SUBTARGET:=cv1813h
BOARDNAME:=cv1813h RISC-V based boards
ARCH:=riscv64

CPU_TYPE:=generic

define Target/Description
	Build firmware images for Sophgo cv1813h RISC-V based boards.
endef
