# shellcheck shell=bash disable=SC2154 # t3os-firstboot sets user
# In the VM this file takes the place of storage.sh, which t3os-firstboot loads after it defines
# name(). The Mac owns the disk layout and the VM's name, so those steps do less here.
storage() {
  [[ -e /swap.img ]] || {
    fallocate -l 8g /swap.img
    chmod 600 /swap.img
    mkswap -L swap /swap.img
  }
  grep -q '^/swap.img ' /etc/fstab || echo '/swap.img none swap sw 0 0' >>/etc/fstab
  swapon -a
}
name() { hostnamectl set-hostname "$T3OS_HOSTNAME"; }
