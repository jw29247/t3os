#!/usr/bin/env bash
# Makes a t3os VM on a Mac with Apple silicon, and waits until it is ready.
#   mac/create.sh [name]       default: t3os. CPUS, MEMORY and DISK (in GiB) change the size.
#                              Without them, the VM gets half of the Mac's RAM and most of its cores.
# Run it again to continue after a failure. It never deletes a VM.
set -euo pipefail
name=${1:-t3os}
here=$(cd "$(dirname "$0")/.." && pwd)
[[ $(uname -sm) == "Darwin arm64" ]] || { echo "create.sh: needs a Mac with Apple silicon" >&2; exit 1; }
command -v limactl >/dev/null || { echo "create.sh: run 'brew install lima' first" >&2; exit 1; }
export LIMA_HOME=${LIMA_HOME:-$HOME/.lima}
if [[ ! -d $LIMA_HOME/$name ]]; then
  : "${MEMORY:=$(($(sysctl -n hw.memsize) / 2147483648))}" "${CPUS:=$(($(sysctl -n hw.ncpu) * 6 / 10))}"
  limactl create --tty=false --name="$name" --cpus="$CPUS" --memory="$MEMORY" --disk="${DISK:-80}" "$here/mac/t3os.yaml"
fi
limactl start --tty=false "$name"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# desktop.sh calls plain ssh. This one knows Lima's host names, so ~/.ssh/config stays as it is.
printf '#!/bin/sh\nexec /usr/bin/ssh -F "%s" "$@"\n' "$LIMA_HOME/$name/ssh.config" >"$work/ssh"
chmod 755 "$work/ssh"
export PATH="$work:$PATH"
box=lima-$name
ready() { ssh -o ConnectTimeout=5 "$box" 'test -e /var/lib/t3os/done && ! systemctl is-active -q t3os-firstboot' 2>/dev/null; }

ssh "$box" 'rm -rf ~/.t3os-src && mkdir ~/.t3os-src'
COPYFILE_DISABLE=1 tar -C "$here" -cf - VERSION bin stick mac | ssh "$box" 'tar -C ~/.t3os-src -xf - 2>/dev/null'
if ! ssh "$box" 'test -e /etc/t3os/settings'; then
  ssh "$box" "sudo T3CODE_CHANNEL='${T3CODE_CHANNEL:-stable}' bash .t3os-src/mac/install.sh setup \$(id -un) '$name' '$(git -C "$here" rev-parse HEAD)'"
fi
last=
for ((i = 0; i < 540; i++)); do
  ready && break
  now=$(ssh -o ConnectTimeout=5 "$box" 'sudo journalctl -u t3os-firstboot -o cat --no-pager 2>/dev/null | grep "^t3os: " | tail -n 1' 2>/dev/null || true)
  [[ -z $now || $now == "$last" ]] || echo "$(date +%H:%M:%S) $now"
  last=${now:-$last}
  sleep 10
done
ready || { echo "create.sh: first boot is not done after 90 minutes. See: limactl shell $name sudo journalctl -u t3os-firstboot" >&2; exit 1; }
"$here/stick/desktop.sh" "$box"
ssh "$box" 'sudo bash .t3os-src/mac/install.sh notes >/dev/null && rm -rf ~/.t3os-src'
echo "ready: limactl shell $name"
