
## This box is a VM on a Mac

- It is ARM64 Ubuntu in Lima. Take `arm64` or `aarch64` downloads, not `amd64`.
- It cannot see the Mac's files, screen or apps. It has no graphics card, so 3D is slow.
- Do not run `t3os update`. Upstream releases are for Intel and AMD PCs. New versions
  come from the fork, with `mac/merge-upstream.sh` on the Mac.
