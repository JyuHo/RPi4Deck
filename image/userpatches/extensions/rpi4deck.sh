# shellcheck shell=bash
# shellcheck disable=SC2034
# RPi4Deck Armbian extension: CachyOS-like kernel tuning and image setup for the
# Raspberry Pi 4.
#
# CachyOS does not publish a BCM2711/arm64 kernel, but its BORE scheduler patch
# is portable. It is applied to the Raspberry Pi vendor kernel here:
#   - BORE scheduler (userpatches/kernel/archive/bcm2711-6.18/0001-bore-*.patch)
#   - 1000 Hz tick, full preemption and tickless idle for low input/frame latency
#   - schedutil governor, BBR TCP congestion control, 4 CPUs only
#   - built with -mcpu=cortex-a72, -O3 (RPI4DECK_KERNEL_O3=no keeps -O2)
#
# The kernel is also stripped of debug and tracing options to reduce its size
# and overhead. The image itself is kept minimal by customize-image.sh.

function extension_prepare_config__rpi4deck_kernel_flags() {
	declare -g KERNEL_EXTRA_CFLAGS="${KERNEL_EXTRA_CFLAGS:-} -pipe -mcpu=cortex-a72"
	if [[ "${RPI4DECK_KERNEL_O3:-yes}" == "yes" ]]; then
		KERNEL_EXTRA_CFLAGS+=" -O3"
	fi
	display_alert "${EXTENSION}: kernel CFLAGS" "${KERNEL_EXTRA_CFLAGS}" "info"
}

function custom_kernel_config__rpi4deck() {
	# Hashed so the kernel is rebuilt (and never taken from the Armbian cache)
	# when these options change.
	kernel_config_modifying_hashes+=("rpi4deck-2" "O3=${RPI4DECK_KERNEL_O3:-yes}")

	# Scheduler: BORE, full preemption (switchable at boot with PREEMPT_DYNAMIC).
	opts_y+=("SCHED_BORE")
	opts_y+=("PREEMPT" "PREEMPT_DYNAMIC")
	opts_n+=("PREEMPT_NONE" "PREEMPT_VOLUNTARY")

	# 1000 Hz tick for input/frame latency, tickless when idle for battery life.
	opts_y+=("HZ_1000" "NO_HZ_IDLE")
	opts_n+=("HZ_100" "HZ_250" "HZ_300")

	# cpufreq: schedutil follows the scheduler load and idles better than ondemand.
	opts_y+=("CPU_FREQ_GOV_SCHEDUTIL" "CPU_FREQ_DEFAULT_GOV_SCHEDUTIL")
	opts_n+=("CPU_FREQ_DEFAULT_GOV_ONDEMAND")

	# Memory: multi-gen LRU and zram (LZ4 keeps CPU use low on the A72).
	opts_y+=("LRU_GEN" "LRU_GEN_ENABLED" "ZRAM")
	opts_y+=("ZRAM_DEF_COMP_LZ4")
	opts_n+=("ZRAM_DEF_COMP_LZORLE" "ZRAM_DEF_COMP_LZ4HC" "ZRAM_DEF_COMP_ZSTD" "ZRAM_DEF_COMP_DEFLATE" "ZRAM_DEF_COMP_842")

	# Network: BBR by default.
	opts_y+=("TCP_CONG_BBR" "DEFAULT_BBR")

	# No debug/tracing in the production kernel.
	opts_n+=("DEBUG_KERNEL" "DEBUG_INFO" "FTRACE" "FUNCTION_TRACER" "DYNAMIC_FTRACE" "KPROBES" "UPROBES" "MAGIC_SYSRQ")

	# The BCM2711 has 4 cores.
	opts_val["NR_CPUS"]="4"
}

# Image setup, after the board config.txt has been written (zz_ runs after
# write_raspi_config).
function pre_umount_final_image__zz_rpi4deck_config_txt() {
	display_alert "${EXTENSION}: config.txt, cmdline.txt" "i2c, UART, quick boot, no serial console, boot splash" "info"

	if ! grep -q '^\[all\]' "${MOUNT}"/boot/firmware/config.txt; then
		printf '\n[all]\n' >>"${MOUNT}"/boot/firmware/config.txt
	fi
	for line in \
		"dtparam=i2c_arm=on" \
		"enable_uart=1" \
		"dtparam=audio=on" \
		"disable_splash=1" \
		"boot_delay=0"; do
		grep -qE "^[[:space:]]*${line%%=*}=" "${MOUNT}"/boot/firmware/config.txt ||
			printf '%s\n' "$line" >>"${MOUNT}"/boot/firmware/config.txt
	done

	# No console on the serial port: GPIO14 (TX) holds the power switch of the
	# front PCB on. The UART stays enabled (enable_uart=1) so TX idles high, but
	# kernel messages and a login would toggle it for nothing.
	sed -i -E 's/ ?console=(serial0|ttyAMA0|ttyS0),[0-9]+//g' "${MOUNT}"/boot/firmware/cmdline.txt
	# Boot splash: no text or cursor while booting, kernel messages on tty3
	# (Alt+F3) instead of over the image.
	sed -i 's/\bconsole=tty1\b/console=tty3/' "${MOUNT}"/boot/firmware/cmdline.txt
	local opt
	for opt in quiet loglevel=3 logo.nologo vt.global_cursor_default=0; do
		grep -qw -- "$opt" "${MOUNT}"/boot/firmware/cmdline.txt ||
			sed -i "1 s/ *\$/ $opt/" "${MOUNT}"/boot/firmware/cmdline.txt
	done

	# Settings the user edits on any computer before the first boot (Wi-Fi).
	cp "${USERPATCHES_PATH}"/overlay/rpi4deck/rpi4deck.txt "${MOUNT}"/boot/firmware/rpi4deck.txt
}
