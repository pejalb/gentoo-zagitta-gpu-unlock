# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..14} )

inherit git-r3 linux-mod-r1 python-any-r1

DESCRIPTION="Zagitta pre-driver Ampere GPU unlock kernel module and firmware"
HOMEPAGE="https://github.com/Zagitta/gpu-unlock"

# Pin the exact source tree that was tested on this machine.
EGIT_REPO_URI="https://github.com/Zagitta/gpu-unlock.git"
EGIT_COMMIT="7eb51bccae0a0b7e599e084d971170e9a1e82d0c"

# Firmware extraction inputs are intentionally separate from the installed
# NVIDIA driver version.  The upstream source at EGIT_COMMIT expects 610.43.03.
NV_VER="610.43.03"
NV_RUN="NVIDIA-Linux-x86_64-${NV_VER}-no-compat32.run"
NV_SRC="NVIDIA-kernel-module-source-${NV_VER}.tar.xz"

SRC_URI="
	https://download.nvidia.com/XFree86/Linux-x86_64/${NV_VER}/${NV_RUN}
	https://download.nvidia.com/XFree86/NVIDIA-kernel-module-source/${NV_SRC}
"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"

# NVIDIA's firmware license and the upstream NOTICE limit this to local
# packaging unless redistribution rights have been separately established.
RESTRICT="mirror bindist"
# These are NVIDIA's prebuilt RISC-V GSP firmware ELF containers,
# not host executables. Exempt them from host-side ELF QA checks.
QA_PREBUILT="
	lib/firmware/gpu-unlock/${NV_VER}/gsp_ga10x.bin
	lib/firmware/gpu-unlock/${NV_VER}/gsp_tu10x.bin
"
# python-any-r1 supplies EPYTHON; extract_gsp.py also invokes the zstd binary.
# Append, rather than replace, linux-mod-r1's own BDEPEND requirements.
BDEPEND+="
	${PYTHON_DEPS}
	app-arch/zstd
"

S="${WORKDIR}/${P}"

pkg_setup() {
	python-any-r1_pkg_setup
	linux-mod-r1_pkg_setup
}

src_unpack() {
	git-r3_src_unpack
	unpack "${NV_SRC}"
}

src_compile() {
	local nv_source="${WORKDIR}/NVIDIA-kernel-module-source-${NV_VER}"

	[[ -d "${nv_source}/src/nvidia/generated" ]] ||
		die "could not find generated NVIDIA sources in ${nv_source}"

	mkdir -p firmware/ASSET || die

	"${EPYTHON}" firmware/extract_gsp.py \
		"${DISTDIR}/${NV_RUN}" firmware/ASSET || die "GSP firmware extraction failed"

	"${EPYTHON}" firmware/extract_boot_assets.py \
		"${nv_source}" firmware/ASSET || die "Boot asset extraction failed"

	# Fail during the build rather than shipping a partial firmware set.
	local fw
	for fw in \
		booter_load_ad102.bin booter_load_ga102.bin \
		gsp_boot_ad102.bin gsp_boot_desc_ad102.bin \
		booter_load_tu102.bin gsp_boot_tu102.bin \
		gsp_boot_desc_tu102.bin sec2_bl_tu102.bin \
		booter_load_ga100.bin falcon_loader.bin \
		gsp_ga10x.bin gsp_tu10x.bin \
		gsp_boot_ga102.bin gsp_boot_desc_ga102.bin \
		gsp_boot_ga100.bin gsp_boot_desc_ga100.bin; do
		[[ -s "firmware/ASSET/${fw}" ]] || die "missing extracted firmware: ${fw}"
	done
	[[ -s firmware/ASSET/NVIDIA-LICENSE ]] || die "missing extracted NVIDIA license"

	# KDIR must be the selected kernel's build/output tree, not uname -r:
	# @module-rebuild can be run while booted into a different kernel.
	local modlist=( gpu_unlock=extra:kernel/gpu_unlock )
	local modargs=( KDIR="${KV_OUT_DIR}" )
	linux-mod-r1_src_compile
}

src_install() {
	linux-mod-r1_src_install

	insinto "/lib/firmware/gpu-unlock/${NV_VER}"
	doins firmware/ASSET/*.bin

	# Keep the extracted NVIDIA agreement and the upstream provenance notice
	# beside the firmware, matching the upstream installation layout.
	insinto /usr/share/licenses/gpu-unlock-firmware
	doins firmware/ASSET/NVIDIA-LICENSE firmware/NOTICE.md

	# Preserve the source/reference license notices shipped by upstream.
	insinto "/usr/share/licenses/${PN}"
	doins licenses/GPL-2.0.txt licenses/CMP40HX-MIT.txt licenses/NVIDIA-MIT.txt
}

pkg_postinst() {
	linux-mod-r1_pkg_postinst

	elog "gpu_unlock.ko was installed for kernel ${KV_FULL}."
	elog "The package does not edit GRUB or modprobe configuration."
	elog "Keep your working softdep and explicit gpu_unlock.targets= boot parameter."
}
