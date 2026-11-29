# GPU passthrough (VFIO)

`bind-gpu-vfio` reserves the NVIDIA GPU for `vfio-pci` at boot, so a VM can
use it. `unbind-gpu-vfio` gives it back to the host `nvidia` driver. Both
live in `.config/zsh/functions_gpu.zsh` and need a reboot to take effect.

While the GPU is bound, the host cannot use it: CUDA, vLLM and
`nvidia-smi` stop working until you unbind and reboot.

## Quick path

```sh
# Reserve the GPU for VFIO (asks for sudo), then reboot
bind-gpu-vfio && sudo reboot

# After the reboot: both functions must show vfio-pci
lspci -nnk -s 01:00

# Give the GPU back to the host, then reboot
unbind-gpu-vfio && sudo reboot
lspci -nnk -d 10de:   # expect: Kernel driver in use: nvidia
```

`bind-gpu-vfio` uses the first NVIDIA GPU that `lspci` lists. Pass a PCI
slot to pick another one: `bind-gpu-vfio 02:00`.

## Before you start

IOMMU must be on. Enable it in the BIOS, then check:

```sh
ls /sys/kernel/iommu_groups | wc -l   # must be greater than 0
```

If it prints `0`, add the kernel parameters to `/etc/default/grub`, then run
`sudo update-grub && sudo reboot`:

```sh
GRUB_CMDLINE_LINUX="intel_iommu=on iommu=pt"   # Intel
GRUB_CMDLINE_LINUX="amd_iommu=on iommu=pt"     # AMD
```

`bind-gpu-vfio` stops with these instructions when IOMMU is off. It never
edits GRUB.

## What the functions change

| File | `bind-gpu-vfio` | `unbind-gpu-vfio` |
| --- | --- | --- |
| `/etc/initramfs-tools/scripts/init-top/00_vfio_override` | Writes it with the slot's PCI functions | Deletes it |
| `/etc/initramfs-tools/modules` | Adds `vfio`, `vfio_iommu_type1`, `vfio_pci` between `# >>> dotfiles:vfio >>>` markers | Removes the marked block only |
| initramfs image | `update-initramfs -u` | `update-initramfs -u` |

Both functions are idempotent: running them twice leaves one block and one
script, and `unbind-gpu-vfio` prints `nothing to do` when nothing is bound.

## How it works

Boot sequence diagram:
[gpu-passthrough.excalidraw](gpu-passthrough.excalidraw) (open it at
<https://excalidraw.com>, File > Open).

1. `00_vfio_override` runs in the initramfs `init-top` stage. Scripts there
   run in name order, so it runs before `udev`.
2. It writes `vfio-pci` to `/sys/bus/pci/devices/<dev>/driver_override` for
   every function of the slot (GPU and HDMI audio), then loads `vfio-pci`.
3. udev then loads `nvidia`, `nvidia_drm` and the rest, in any order. The
   kernel lets only the driver named in `driver_override` bind a device, so
   `nvidia` skips the GPU and `vfio-pci` takes it.

The `vfio` block in `/etc/initramfs-tools/modules` makes `update-initramfs`
copy the vfio modules into the image; `/etc/modules-load.d` runs too late.

### Why not `softdep` or `install` rules

The usual guides add `softdep nvidia pre: vfio-pci` (or an `install` rule).
That does not work here: udev loads `nvidia_drm` early, kmod loads `nvidia`
as its dependency and does not apply rules written for `nvidia`, so `nvidia`
claims the GPU first. The NVIDIA driver also ships its own
`softdep nvidia pre:` line, and kmod keeps only one. `driver_override` does
not depend on load order.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| `01:00.0` still on `nvidia` after reboot | `cat /sys/bus/pci/devices/0000:01:00.0/driver_override` must print `vfio-pci`; if it prints `(null)`, the script did not run: `lsinitramfs /boot/initrd.img-$(uname -r) \| grep vfio_override` |
| `bind-gpu-vfio: command not found` | Open a new shell (`exec zsh`) after `mise bootstrap` |
| GPU moved to another PCI slot | Run `bind-gpu-vfio` again; the slot is fixed in the script |

Reference: [VFIO](https://docs.kernel.org/driver-api/vfio.html),
[`driver_override`](https://www.kernel.org/doc/Documentation/ABI/testing/sysfs-bus-pci).
