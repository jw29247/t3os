# t3os in a VM on a Mac with Apple silicon

An unofficial addition to [t3os](https://github.com/pingdotgg/t3os), which itself only supports
Intel and AMD PCs. The VM runs ARM64 Ubuntu at full speed and cannot see the Mac's files.

```sh
brew install lima
mac/create.sh          # makes and sets up the VM. CPUS=8 MEMORY=12 DISK=120 change its size.
                       # Without them it gets half of the Mac's RAM
limactl shell t3os     # opens a shell in it
limactl stop t3os      # turns it off, `start` turns it on
```

T3 Code in the VM answers at `http://localhost:13773`.

## Overload

This fork ends runaway jobs before they freeze the machine, also on a PC. The limits are shares of
the RAM, so they fit small and large machines. They are in the files `90-t3os-limits.conf` and
`90-limit.conf` below `stick/root/etc/systemd`. When the memory for screens is used up, the next
agent gets an answer that says so. Tested on 2 cores with 4 GB of RAM, which has room for 3 screens.

## New versions of t3os

The `main` branch is a copy of upstream. The changes for the Mac are on the `mac` branch: this
folder, and a few lines that choose downloads by processor. `mac/merge-upstream.sh` merges the
newest upstream, and stops if it added something that only works on Intel and AMD. It does not
change a VM that you already have.
