#!/bin/bash
# Runs in the VM as root, from the files that mac/create.sh copied there. Does what late.sh does
# on a PC, without the parts for real hardware.
#   install.sh setup <user> <hostname> <commit>    puts the files in and starts first boot
#   install.sh notes                               changes what differs in a Mac VM
set -euo pipefail
umask 022
here=$(cd "$(dirname "$0")/.." && pwd)

# desktop.sh copies the upstream files again, so this runs after it too.
notes() {
  # Upstream releases are for PCs. This VM gets them through the fork.
  sed -i 's|/usr/local/bin/t3os update --notice|true|' /etc/claude-code/managed-settings.json /etc/codex/hooks.json
  # A PC's graphics driver can load late, so the screens wait 30 seconds for it. A VM has none.
  sed -i 's/seq 60)/seq 1)/' /etc/systemd/user/t3os-display.service
  grep -q '^## This box is a VM on a Mac' /etc/t3os/AGENTS.md || cat "$here/mac/AGENTS-vm.md" >>/etc/t3os/AGENTS.md
}
if [[ $1 == notes ]]; then
  notes
  exec /usr/local/sbin/t3os-desktop-setup
fi

[[ $(uname -m) == aarch64 && $(systemd-detect-virt) != none ]] || { echo "install.sh: only for the ARM64 VM" >&2; exit 1; }
user=$2 host=$3 commit=$4
files=$(mktemp -d)
cp -R "$here/stick/root/." "$files/"
# The kernel, Wi-Fi, the watchdogs, SSH and cloud-init belong to a PC or to Lima.
(cd "$files" && rm -rf etc/ssh etc/cloud etc/apt/sources.list.d etc/apt/preferences.d/t3os-kernel \
  etc/apt/apt.conf.d/52t3os-kernel etc/modprobe.d etc/networkd-dispatcher etc/chrony \
  etc/systemd/system/{cpu-performance,hw-watchdog-load,net-watchdog,t3os-kernel-check,t3os-wifi}.service \
  etc/systemd/system/net-watchdog.timer etc/systemd/system/chrony-wait.service.d etc/tmpfiles.d/90-t3os-battery.conf \
  usr/local/sbin/{net-watchdog,t3os-wifi,t3os-kernel-check})
chmod -R u=rwX,go=rX "$files"
cp -R --no-preserve=ownership "$files/." /
rm -rf "$files"
chmod 755 /usr/local/sbin/t3os-* /usr/local/bin/{google-chrome,t3os,t3os-space,t3os-update-agents} \
  /usr/local/lib/t3os/{release,console,panel} /etc/update-motd.d/01-t3os
install -m 644 "$here/mac/vm.sh" /usr/local/lib/t3os/storage.sh
# The cloud image's own kernel. t3os takes a newer one for new PCs, from an Intel-only source.
echo 'kernel_package=linux-image-virtual # mac/install.sh' >>/usr/local/lib/t3os/packages.sh
install -D -m 755 "$here/bin/t3os-doctor" /usr/local/bin/t3os-doctor
install -D -m 644 "$here/stick/install-linux-user.sh" /usr/local/share/t3os/install-linux-user.sh
cat >/etc/t3os/settings <<S
T3OS_USER=$user
T3OS_HOSTNAME=$host
T3OS_HOSTNAME_PREFIX=t3os
T3CODE_CHANNEL=${T3CODE_CHANNEL:-stable}
T3OS_INSTALL_PING=0
T3OS_LOCK_PASSWORD=0
S
mkdir -p /var/lib/t3os
printf '{"time":"%s","kind":"install","version":"%s","stage":"alpha","commit":"%s","modified":true,"build":"mac-vm"}\n' \
  "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(sed -n 's/^version=//p' "$here/VERSION")" "$commit" >/var/lib/t3os/history.jsonl
echo "$user ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/90-t3os
chmod 440 /etc/sudoers.d/90-t3os
notes
command -v nft >/dev/null || { apt-get update -q && apt-get install -yq nftables; }
sysctl --system >/dev/null
systemctl daemon-reload
# Agents fill /tmp, and Ubuntu keeps it in memory. From the restart after first boot it is on disk.
systemctl mask tmp.mount sleep.target suspend.target hibernate.target hybrid-sleep.target
systemctl enable t3os-vm-power-key.service t3os-firstboot.service
systemctl enable --now t3os-firewall.service
systemctl start --no-block t3os-firstboot.service
echo "install.sh: first boot started"
