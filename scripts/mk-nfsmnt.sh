#!/bin/sh
#
# Creates systemd units that mount an NFS share at /mnt/<name> when it's used.
# Writes them to the current folder, move them to /etc/systemd/system.
#
# Usage: mk-nfsmnt.sh <name> <host:/path>

if [ $# -ne 2 ]; then
	echo "usage: $0 <name> <path>"
	echo ""
	echo "name: the name of the folder under /mnt"
	echo "path: the full nfs string example.com:/path/to/volume"
	exit 0
fi

name="$1"
path="$2"

# systemd needs the unit name to match the path, which other characters break
case "$name" in
"" | *[!a-zA-Z0-9_]*)
	echo "!! name can only have letters, numbers and _"
	exit 1
	;;
esac

# Generate .mount file
cat >"mnt-${name}.mount" <<EOF
[Unit]
Description=Mount ${name}
After=network-online.target
Wants=network-online.target

[Mount]
What=${path}
Where=/mnt/${name}
Type=nfs
Options=vers=4.1,_netdev
TimeoutSec=10
ForceUnmount=true

[Install]
WantedBy=multi-user.target
EOF

# Generate .automount file
cat >"mnt-${name}.automount" <<EOF
[Unit]
Description=Automount ${name}
After=network-online.target

[Automount]
Where=/mnt/${name}
TimeoutIdleSec=600

[Install]
WantedBy=multi-user.target
EOF

echo "Created mnt-${name}.mount and mnt-${name}.automount"
