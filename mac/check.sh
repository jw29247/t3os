#!/usr/bin/env bash
# Finds what upstream added that only works on Intel and AMD, then runs the tests.
set -euo pipefail
cd "$(dirname "$0")/.."
# The lines that choose by processor, and the kernel source that the VM leaves out, are fine.
if git grep -nE 'amd64|x86_64|linux-x64|linux64' -- stick/root stick/install-linux-user.sh |
  grep -vE '"Linux x86_64"\)|^stick/install-linux-user.sh:[0-9]+:#|t3os-kernel\.sources|and ARM64 Linux only'; then
  echo "check.sh: these lines need an ARM64 version" >&2
  exit 1
fi
# mac/install.sh and mac/vm.sh depend on these.
for text in '. /usr/local/lib/t3os/storage.sh' 'step storage ' 'step name ' '"$kernel_package"'; do
  grep -qF -- "$text" stick/root/usr/local/sbin/t3os-firstboot || { echo "check.sh: t3os-firstboot lost: $text" >&2; exit 1; }
done
# The newest Python, because the tests of the agent screens skip a Mac's own 3.9.
py=python3
for v in 3.13 3.14 3.15; do ! command -v "python$v" >/dev/null || py=python$v; done
# A process for each file, four at a time, like CI. One failure fails the check.
printf '%s\n' tests/test_*.py | sed 's|^tests/||' | xargs -P 4 -n 1 "$py" -m unittest discover tests -p
tests/private-check.sh
echo "check.sh: ok"
