#!/bin/bash
# Exits 10 if something is downloading, 0 if not.
# Usage: download-check.sh [seconds] [min KB/s]

sample=${1:-60}
min_kbps=${2:-250}

# physical interfaces only, so VPN traffic isn't counted twice
rx_bytes() {
  local dev total=0 bytes
  for dev in /sys/class/net/*; do
    [[ -e $dev/device ]] || continue
    read -r bytes <"$dev/statistics/rx_bytes" || continue
    total=$((total + bytes))
  done
  echo "$total"
}

# part files changed in the last 3 minutes, for slow downloads and Steam unpacking
recent_partial() {
  local vdf="$HOME/.local/share/Steam/steamapps/libraryfolders.vdf" library
  local downloads
  downloads=$(xdg-user-dir DOWNLOAD 2>/dev/null)
  [[ -n $downloads && $downloads != "$HOME" ]] || downloads="$HOME/Downloads"

  timeout 10 find "$downloads" -maxdepth 2 -type f \
    \( -name '*.crdownload' -o -name '*.part' -o -name '*.aria2' \) \
    -mmin -3 -print -quit 2>/dev/null

  [[ -r $vdf ]] || return 0
  while IFS= read -r library; do
    timeout 10 find "$library/steamapps/downloading" -type f -mmin -3 -print -quit 2>/dev/null
  done < <(sed -nE 's/^[[:space:]]*"path"[[:space:]]+"(.*)"$/\1/p' "$vdf")
}

partial=$(recent_partial | head -n 1)
if [[ -n $partial ]]; then
  echo "file still being written: $partial"
  exit 10
fi

before=$(rx_bytes)
sleep "$sample"
after=$(rx_bytes)
kbps=$(((after - before) / 1024 / sample))
if ((kbps >= min_kbps)); then
  echo "network receiving $kbps KB/s"
  exit 10
fi
echo "quiet: $kbps KB/s"
exit 0
