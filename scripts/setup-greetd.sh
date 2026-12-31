#!/bin/sh
#
# setup-greetd.sh - greetd + tuigreet login screen for sway on debian
#
# safe to rerun, only takes effect on the next boot
# undo: sudo systemctl disable greetd

set -eu

conf=/etc/greetd/config.toml
dropin=/etc/systemd/system/greetd.service.d/quiet-status.conf
launcher=/usr/local/bin/start-sway

# no --cmd, so tuigreet uses the entry in /usr/share/wayland-sessions and the
# session is registered as wayland. the default power commands use shutdown,
# which isn't in the greeter's PATH on debian
greeter="tuigreet --time --remember --asterisks"
greeter="$greeter --power-shutdown 'systemctl poweroff'"
greeter="$greeter --power-reboot 'systemctl reboot'"
greeter="$greeter --session-wrapper $launcher"

. /etc/os-release
if [ "$ID" != "debian" ]; then
	echo "unsupported distro: $ID"
	exit 1
fi

sudo apt install -y greetd tuigreet

# greetd config, the packaged one with our greeter command
if [ ! -e "$conf.orig" ]; then
	sudo cp "$conf" "$conf.orig"
fi

sed "s|^command = .*|command = \"$greeter\"|" "$conf.orig" |
	sudo install -m 0644 /dev/stdin "$conf"

if ! grep -qF "$greeter" "$conf"; then
	echo "couldn't set the greeter command in $conf"
	exit 1
fi

# session wrapper
sudo install -m 0755 /dev/stdin "$launcher" <<'EOF'
#!/bin/sh
#
# written by setup-greetd.sh, usage: start-sway sway
#
# greetd doesn't read ~/.bashrc, go through bash so sway gets its PATH (mise)
# and exports. output goes to the journal: journalctl -b -t sway

exec bash -ic 'exec systemd-cat -t sway "$@"' bash "$@"
EOF

# greetd starts before boot has finished, stop systemd printing its status
# messages over the prompt. they still go to the journal
sudo install -D -m 0644 /dev/stdin "$dropin" <<'EOF'
# written by setup-greetd.sh
# SIGRTMIN+21 disables status messages on the console, see systemd(1)

[Service]
ExecStartPre=-/usr/bin/kill -s RTMIN+21 1
EOF

sudo systemctl daemon-reload
sudo systemctl enable greetd.service

echo "done, reboot to use it. tty1 is still a normal login (ctrl+alt+f1)"
