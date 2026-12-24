# Disclaimer and Agreement

**Read this before building, installing, or running anything in this repository. By doing any of those
things, you agree to everything below. If you do not agree, do not use this repository.**

## Use entirely at your own risk

This repository provides an **unofficial, modified NVIDIA kernel driver**, plus scripts that install it as
root and change how your PC boots. Unlike a read-only diagnostic, **it changes your system and how your card
operates.** All of it is provided **"AS IS", without warranty of any kind**, express or implied, including but
not limited to the warranties of merchantability, fitness for a particular purpose, accuracy, and
non-infringement.

You are solely responsible for anything you do with this material. **You assume all risk.**

## No liability

To the maximum extent permitted by law, the author and contributors of this repository are **not liable** for
any damage or loss of any kind arising from the use of, or inability to use, this repository or anything it
links to, including but not limited to:

- **damaged, bricked, degraded, or destroyed hardware** (GPUs, cards, motherboards, power supplies, or
  anything else),
- a PC that will not boot, has no display, or needs its operating system repaired or reinstalled,
- data loss, data corruption, wrong computation results, downtime, lost work, or lost revenue,
- personal injury or property damage,
- any direct, indirect, incidental, special, consequential, or punitive damages.

This applies even if the author has been advised of the possibility of such damage.

## The information may be wrong

The register values, link behavior, and procedures here come from **community reverse-engineering, not from
NVIDIA documentation**, and may be incomplete, outdated, or simply **incorrect**. Hardware varies from card to
card and from motherboard to motherboard. Something that works on one system may fail on yours. Verify
everything independently before you rely on it.

## What this software does

- It **replaces your NVIDIA kernel modules** with modified ones and rebuilds the boot image. By default the
  installer also removes NVIDIA DKMS modules, installs system services, and edits the kernel command line.
- It **turns on features and memory that NVIDIA disabled** on this product, and it runs the PCIe link faster
  than the card normally allows. This can cause instability, link errors, crashes, or data corruption.
- Any kernel module can destabilize or crash a machine. **Back up your data first**, and make sure you can get
  into the PC without the NVIDIA driver.
- Turning Secure Boot off, or enrolling your own signing key, **weakens or changes your PC's boot security**.
  That decision and its consequences are yours.
- Rollback steps are provided as a convenience and are **not guaranteed to work**.

## Your responsibilities

Modifying drivers or hardware may **void warranties**, may **violate the manufacturer's terms or license
agreements**, and may be **restricted or illegal in your jurisdiction**. You are responsible for determining
what is lawful and permitted for you, and for complying with it. You represent that you own the hardware you
operate on, or have the owner's permission.

## Not professional advice

Nothing here is legal, financial, engineering, or other professional advice.

## Not affiliated

This is an independent community project. It is not affiliated with, endorsed by, or supported by NVIDIA or the
upstream cmpunlocker project.

## Agreement

**By building, installing, running, or otherwise using any part of this repository, you acknowledge that you
have read and understood this disclaimer and agree to be bound by it, and you release the author and
contributors from any and all liability arising from your use of it.**

The installer will ask you to confirm acceptance before it does anything.

The code is licensed under [GPL-2.0](LICENSE). Nothing here limits the rights that license gives you to copy,
modify, and share it.
