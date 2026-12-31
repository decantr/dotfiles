#!/bin/sh
#
# cpu-cap.sh - toggle cpu boost and cap the max clock (amd-pstate-epp)
#
# Usage: cpu-cap.sh [status | boost on|off | max <MHz>|reset | persist | unpersist]

set -eu

cpufreq=/sys/devices/system/cpu/cpufreq
conf=/etc/tmpfiles.d/cpu-cap.conf

_info() {
	echo ":: $(date -u "+%F %T") : $1"
}

_error() {
	echo "!! $(date -u "+%F %T") : $1" >&2
	exit 1
}

usage() {
	cat <<USAGE
usage: cpu-cap.sh [command]

  status            show boost, clocks and EPP (default)
  boost on|off      toggle boost
  max <MHz>|reset   cap the max clock of every core
  persist           apply the current boost and caps at every boot
  unpersist         stop applying them at boot

all commands except status need root
USAGE
}

needRoot() {
	[ "$(id -u)" -eq 0 ] || _error "needs root: sudo $0 $*"
}

toMhz() {
	echo $(($1 / 1000))
}

readMhzRange() {
	low_mhz=$(toMhz "$(sort -n "$cpufreq"/policy*/"$1" | head -n 1)")
	high_mhz=$(toMhz "$(sort -n "$cpufreq"/policy*/"$1" | tail -n 1)")

	if [ "$low_mhz" -eq "$high_mhz" ]; then
		echo "$low_mhz"
	else
		echo "$low_mhz-$high_mhz"
	fi
}

showStatus() {
	epp=$(cat "$cpufreq/policy0/energy_performance_preference" 2>/dev/null || echo n/a)
	top_khz=$(sort -n "$cpufreq"/policy*/scaling_cur_freq | tail -n 1)

	echo "boost:      $(cat "$cpufreq/boost") (1=on)"
	echo "max clock:  $(readMhzRange scaling_max_freq) MHz (hardware limit now $(readMhzRange cpuinfo_max_freq) MHz)"
	echo "min clock:  $(readMhzRange scaling_min_freq) MHz"
	echo "EPP:        $epp"
	echo "top core:   $(toMhz "$top_khz") MHz right now"

	if [ -f "$conf" ]; then
		echo "persisted:  $conf"
		sed 's/^/            /' "$conf"
	else
		echo "persisted:  no"
	fi
}

setBoost() {
	case "$1" in
	on) boost=1 ;;
	off) boost=0 ;;
	*) _error "usage: boost on|off" ;;
	esac

	uncapped=
	for policy in "$cpufreq"/policy*; do
		core_cap=$(cat "$policy/scaling_max_freq")
		core_max=$(cat "$policy/cpuinfo_max_freq")

		if [ "$core_cap" -eq "$core_max" ]; then
			uncapped="$uncapped $policy"
		fi
	done

	echo "$boost" >"$cpufreq/boost"

	# the kernel keeps the old limit as a cap when boost raises the hardware max
	for policy in $uncapped; do
		cat "$policy/cpuinfo_max_freq" >"$policy/scaling_max_freq"
	done
}

resetMax() {
	for policy in "$cpufreq"/policy*; do
		cat "$policy/cpuinfo_max_freq" >"$policy/scaling_max_freq"
	done
}

setMax() {
	case "$1" in
	'' | 0* | *[!0-9]* | ??????*) _error "usage: max <MHz>|reset, MHz is a whole number" ;;
	esac

	cap=$(($1 * 1000))
	lowest=$(sort -n "$cpufreq"/policy*/cpuinfo_min_freq | head -n 1)
	highest=$(sort -n "$cpufreq"/policy*/cpuinfo_max_freq | tail -n 1)

	if [ "$cap" -lt "$lowest" ] || [ "$cap" -gt "$highest" ]; then
		_error "$1 MHz is outside $(toMhz "$lowest")-$(toMhz "$highest") MHz"
	fi

	# cores can have different limits, so clamp the cap to each one
	for policy in "$cpufreq"/policy*; do
		core_cap=$cap
		core_min=$(cat "$policy/cpuinfo_min_freq")
		core_max=$(cat "$policy/cpuinfo_max_freq")

		if [ "$core_cap" -lt "$core_min" ]; then
			core_cap=$core_min
		elif [ "$core_cap" -gt "$core_max" ]; then
			core_cap=$core_max
		fi

		echo "$core_cap" >"$policy/scaling_max_freq"
	done
}

printBootConfig() {
	boost=$(cat "$cpufreq/boost")
	echo "# written by cpu-cap.sh on $(date -u "+%F %T")"
	echo "w $cpufreq/boost - - - - $boost"

	for policy in "$cpufreq"/policy*; do
		core_cap=$(cat "$policy/scaling_max_freq")
		echo "w $policy/scaling_max_freq - - - - $core_cap"
	done
}

persist() {
	boot_config=$(printBootConfig)
	echo "$boot_config" >"$conf"
	_info "saved $conf"
	cat "$conf"
}

unpersist() {
	rm -f "$conf"
	_info "removed $conf, current settings stay until reboot"
}

case "${1:-status}" in
status)
	showStatus
	;;
boost)
	needRoot "$@"
	setBoost "${2:-}"
	showStatus
	;;
max)
	needRoot "$@"
	if [ "${2:-}" = reset ]; then
		resetMax
	else
		setMax "${2:-}"
	fi
	showStatus
	;;
persist)
	needRoot "$@"
	persist
	;;
unpersist)
	needRoot "$@"
	unpersist
	;;
help | -h | --help)
	usage
	;;
*)
	usage >&2
	exit 1
	;;
esac
