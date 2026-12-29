# CMP 170HX stuck at PCIe Gen1? A Gen2 fix for cmpunlocker

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor-GitHub-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/dconsorte)
[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-ffdd00?logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/consorte)
[![License: GPL v2](https://img.shields.io/badge/License-GPL%20v2-blue)](LICENSE)

This is a fork of [amoghmunikote/cmpunlocker](https://github.com/amoghmunikote/cmpunlocker), the driver
patch set that unlocks memory and other features on the NVIDIA CMP 170HX. It adds one driver patch for
cards that unlock their memory correctly but still run at **PCIe Gen1 (2.5 GT/s)** after a reboot.

On the test PC, two CMP 170HX cards that always came up at Gen1 x4 now come up at **Gen2 x4** on boot.

> **Buying, selling or identifying a card?** Run the free, read-only
> [CMP 170HX Fuse Check](https://github.com/dconsorte/cmp170hx-fuse-check) first. It shows how much memory
> and how many compute cores your card really has, and it changes nothing on the card.

> **Want to test the memory before you buy?** The [CMP 170HX Tester](https://github.com/dconsorte/cmp170hx-tester)
> is a bootable USB drive that checks the unlocked memory in about 4 minutes and scores the card.

> ⚠️ **Read [`DISCLAIMER.md`](DISCLAIMER.md) first.** Using this repo means you accept it. This is an
> unofficial driver modification. It can crash your PC, stop it from booting, corrupt data or damage hardware,
> and you run it entirely at your own risk.

## Do you have this problem?

After installing cmpunlocker and doing a cold boot, check:

```bash
nvidia-smi --query-gpu=name,pcie.link.gen.current,pcie.link.gen.max,pcie.link.width.current --format=csv
sudo dmesg | grep "CMP Gen2"
```

This fork is meant for you if the CMP 170HX stays at Gen `1`, even while it is working, and the log says:

```
CMP Gen2: PCIe retrain completed without Gen2 link (status=0x1041, ret=0)
```

If your cards already run at Gen2, you don't need this fork. Use upstream.

## What was wrong

During driver startup the card advertises Gen2, but on some systems only for a short time. The link has to
be retrained while that window is open. Two things can miss it:

- **The driver's own retrain** runs once, after GPU initialization has finished. That can be too late.
- **The `gen2.service` helper** starts later in the boot, and it uses `setpci`. With Secure Boot on, kernel
  lockdown refuses those writes.

## What the patch does

[`pcie-gen2-window-retrain.patch`](driver/patches/pcie-gen2-window-retrain.patch) changes one file, `nv.c`.
While a CMP 170HX initializes, a kernel thread checks about once a millisecond whether the card advertises
Gen2. When it does, the thread sets a Gen2 target on both ends of the link and retrains it every 50 ms, up to
40 times, until the link is at Gen2. The thread exits when initialization ends.

- It only acts on PCI IDs `10de:20c2` and `10de:2082`. Other GPUs are skipped.
- It works when the driver loads from the initramfs.
- Kernel lockdown doesn't block it, because it runs inside the driver.
- It sets the link speed only. It does not change lane count, fuses, voltage or firmware.

A successful boot logs something like this:

```
CMP Gen2: t+2804ms GPU advertises Gen2 (LnkCap=0x00456102)
CMP Gen2: t+2855ms link trained to Gen2 after 2 retrain(s) (LnkSta=0x1042)
```

## Test results so far

**Long-term stability is not proven yet.** Please report your own results, good or bad, in the Issues tab.

| | Before | After |
|---|---|---|
| Link, both cards | Gen1 x4 | Gen2 x4 |
| Copy to card | not measured | 1.59 GB/s |
| Copy from card | not measured | 1.71 GB/s |
| Data mismatches | not measured | 0 in about 35 GB copied per card |
| PCIe link errors | 0 | 0 |

- Both cards ran at full speed at the same time. A quick pattern check of 58 GiB on each card found no errors.
- Test system: two `10de:20c2` cards (64 GB unlocked) in chipset-connected M.2 slots through two different
  brands of M.2-to-PCIe riser, MSI MAG X870E TOMAHAWK WIFI, Ubuntu with kernel 6.14, nvidia-open 615.71.09.
- **Not tested on hardware:** the 10 GB card (`10de:2082`), Intel systems, and other driver versions. For the
  other versions in [`driver/VERSION`](driver/VERSION), the patch has only been checked to apply cleanly.
- The test PC was already running cmpunlocker, and the patched `nvidia.ko` was built, signed and installed on
  its own. This fork's full `install.sh` run has not been tested end to end.

## Install

You need everything upstream needs: Linux x86-64, a supported `nvidia-open` driver already installed, matching
kernel headers, Python 3 with PyYAML, and root.

**Secure Boot:** the Gen2 patch works with Secure Boot on, and that is how it runs on the test PC. The limit is
the installer: it builds unsigned modules, which Secure Boot won't load, so it stops if Secure Boot is on. Turn
Secure Boot off to install. To turn it back on afterwards, [sign the modules](#run-with-secure-boot-on) first.

Before you start, stop everything using your NVIDIA GPUs, and make sure you can get into the PC without the
NVIDIA driver (SSH or recovery mode).

```bash
git clone https://github.com/dconsorte/cmpunlocker-gen2
cd cmpunlocker-gen2
sudo ./install.sh
```

The installer asks you to type `I ACCEPT` once. For unattended use, run
`sudo ACCEPT_RISK=1 ./install.sh`. When it finishes, shut down fully:

```bash
sudo shutdown -h now
```

Power the PC back on, then check the result. This changes nothing:

```bash
./tools/gen2-status.sh
```

If you already run upstream cmpunlocker, the steps are the same. The installer replaces its modules. Run it
again after every kernel or NVIDIA driver update.

## Run with Secure Boot on

You need a Machine Owner Key (MOK) that is already enrolled on your PC. `mokutil --list-enrolled` shows the
enrolled keys. After running the installer with Secure Boot off, sign the modules with that key and rebuild the
boot image. These are the usual paths on Ubuntu, so change them if yours differ:

```bash
KEY=/var/lib/shim-signed/mok/MOK.priv
CERT=/var/lib/shim-signed/mok/MOK.der
for m in /lib/modules/$(uname -r)/updates/cmpunlocker/*.ko; do
    sudo /lib/modules/$(uname -r)/build/scripts/sign-file sha256 "$KEY" "$CERT" "$m"
done
sudo update-initramfs -u -k "$(uname -r)"
modinfo -F signer nvidia
```

The last command should print your key's name. If it does, turn Secure Boot back on in the BIOS. Sign again
each time you run the installer. The test PC uses modules signed this way, but these steps have not been run
straight after this fork's installer. The optional VM passthrough module is separate and isn't covered here.

## Roll back

- **Turn off only this fix:** add `nvidia.cmp_gen2_window=0` to the kernel command line. To do it for one
  boot, press `E` on the GRUB menu entry and add it to the end of the `linux` line. The switch has been
  tested in simulation, not on hardware.
- **Return to upstream cmpunlocker:** run `sudo ./install.sh` from an upstream clone, then cold boot.
- **Return to the stock NVIDIA driver:** run `sudo ./remove.sh --yes`, then cold boot.

## FAQ

### Why does my GPU show Gen1 when it's idle?

Many GPUs drop the link to Gen1 at idle to save power and speed up under load, so check while the card is
busy. The problem fixed here is different: the CMP 170HX stays at Gen1 even at full load.

### Can this give me Gen3, Gen4 or more lanes?

No. It only gets the link to the Gen2 speed that cmpunlocker already enables.

### It still says Gen1. What now?

Open an issue with the output of `./tools/gen2-status.sh`, your motherboard, the slot or riser you use, and
your kernel and driver versions. The log shows whether the card advertised Gen2 and how many retrains were
tried, which separates a missed window from a link that can't run at Gen2.

## Support this project

If this got your card to Gen2, a small sponsorship or a coffee helps pay for testing on more hardware.

[![Sponsor on GitHub](https://img.shields.io/badge/Sponsor-GitHub-ea4aaa?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/dconsorte)
[![Buy Me a Coffee](https://img.shields.io/badge/Buy%20Me%20a%20Coffee-ffdd00?logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/consorte)

<a href="https://buymeacoffee.com/consorte"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me A Coffee" height="48"></a>

These links support this fork, not the upstream project.

## Credits

The unlock itself is the work of [Amogh Munikote and the cmpunlocker contributors](https://github.com/amoghmunikote/cmpunlocker).
Two earlier upstream proposals worked on the same Gen2 problem and pointed the way:
[PR 35 by kmike](https://github.com/amoghmunikote/cmpunlocker/pull/35) and
[PR 65 by rjohny55](https://github.com/amoghmunikote/cmpunlocker/pull/65). See [CREDITS.md](CREDITS.md).

Forked from upstream commit `2c7e2ec`. The upstream README is kept in
[docs/UPSTREAM-README.md](docs/UPSTREAM-README.md), and this fork starts from a snapshot, so the full development history is in the upstream repo.
Please report problems with this fork here, not to upstream.

## License and disclaimer

[GPL-2.0](LICENSE), the same as upstream. This is an unofficial driver modification, provided "AS IS" with no
warranty and no liability for damaged hardware, lost data or anything else. By using it you accept
[`DISCLAIMER.md`](DISCLAIMER.md). Not affiliated with NVIDIA.
