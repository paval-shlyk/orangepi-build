#
# Enable the kernel options required by Cilium.
#
# Based on the official system requirements:
#   https://docs.cilium.io/en/stable/operations/system_requirements/
#
# Loaded with ENABLE_EXTENSIONS=cilium; the justfile's `build-cilium` recipe
# does this. Cilium stable currently requires Linux >= 5.10, so use the 6.1
# `next` branch of this repository rather than the 5.4 `current` branch.
#
# The Cilium docs state that options may be built-in or modules. They are
# built in here to avoid missing-module failures on a fresh image.
#
# Optional features are not enabled:
#   - IPsec: see "Requirements for IPsec" in the Cilium docs
#   - netkit: requires Linux >= 6.8 and is not available in 6.1

function custom_kernel_config__enable_cilium() {
	display_alert "Enabling Cilium kernel requirements" "BPF, BTF, tracing, VXLAN" "info"

	if [[ ! -x ./scripts/config ]]; then
		exit_with_error "Kernel scripts/config not found" "$PWD"
	fi

	local kernel_version
	kernel_version="$(grab_version "$PWD" 2>/dev/null || true)"
	if [[ -n "${kernel_version}" ]] && ! dpkg --compare-versions "${kernel_version}" ge "5.10"; then
		display_alert "Cilium requires Linux >= 5.10" "kernel ${kernel_version}; use BRANCH=next" "wrn"
	fi

	# Base requirements from the Cilium system requirements page.
	./scripts/config --file .config \
		--enable BPF \
		--enable BPF_EVENTS \
		--enable BPF_SYSCALL \
		--enable NET_CLS_BPF \
		--enable BPF_JIT \
		--enable NET_CLS_ACT \
		--enable NET_SCH_INGRESS \
		--enable CRYPTO_SHA1 \
		--enable CRYPTO_USER_API_HASH \
		--enable CGROUPS \
		--enable CGROUP_BPF \
		--enable PERF_EVENTS \
		--enable SCHEDSTATS

	# BPF_EVENTS is a hidden symbol: it is only enabled when
	# KPROBE_EVENTS or UPROBE_EVENTS is enabled, and those live under
	# FTRACE. SCHEDSTATS depends on DEBUG_KERNEL.
	./scripts/config --file .config \
		--enable FTRACE \
		--enable KPROBE_EVENTS \
		--enable UPROBE_EVENTS \
		--enable DEBUG_KERNEL

	# BTF is used by CO-RE, bpftool, Hubble and several Cilium features.
	./scripts/config --file .config \
		--enable DEBUG_INFO \
		--enable DEBUG_INFO_DWARF4 \
		--disable DEBUG_INFO_REDUCED \
		--disable DEBUG_INFO_SPLIT \
		--enable DEBUG_INFO_BTF

	# Default VXLAN/Geneve tunneling and policy routing.
	./scripts/config --file .config \
		--enable VXLAN \
		--enable GENEVE \
		--enable FIB_RULES \
		--enable NETFILTER_XT_MATCH_ADDRTYPE \
		--enable NETFILTER_XT_TARGET_CT

	# iptables-based masquerading (the Cilium default is
	# enable-bpf-masquerade=false).
	./scripts/config --file .config \
		--enable NETFILTER_XT_SET \
		--enable IP_SET \
		--enable IP_SET_HASH_IP \
		--enable NETFILTER_XT_MATCH_COMMENT

	# L7 / FQDN policy support.
	./scripts/config --file .config \
		--enable NETFILTER_XT_TARGET_TPROXY \
		--enable NETFILTER_XT_TARGET_MARK \
		--enable NETFILTER_XT_MATCH_MARK \
		--enable NETFILTER_XT_MATCH_SOCKET

	# Pod veth pairs and the FQ qdisc (bandwidth manager).
	./scripts/config --file .config \
		--enable VETH \
		--enable NET_SCH_FQ

	# BPF masquerading (bpf.masquerade=true) uses tc BPF and depends on
	# the BPF NodePort feature; the options above cover it. It does not
	# require CONFIG_XDP_SOCKETS (that option is for AF_XDP). Optional
	# XDP acceleration depends on NIC driver support instead.

	# If you use Cilium IPsec encryption, also enable the options from:
	# https://docs.cilium.io/en/stable/operations/system_requirements/#requirements-for-ipsec

	display_alert "Cilium kernel options applied" "olddefconfig will resolve dependencies" "info"
}