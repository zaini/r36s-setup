# R36S (Soy Sauce, Panel 2) setup notes

Notes from setting up a fresh SD card for my R36S handheld from a Mac, December 2026.
Written so I (or anyone with the same clone) can redo it without the research.

> **Status:** working. dArkOS4Clone boots to EmulationStation, `EASYROMS` was expanded to 51.8 GB, and about 8 GB of games is copied over (verified). PortMaster offline installer added to `ports/`.

## TL;DR

| | |
|---|---|
| Device | R36S **clone**, "Soy Sauce" board (Y3506), **Panel 2** |
| How identified | MD5 of the stock card's `rk3326-r35s-linux.dtb` matches *Soy Sauce Panel 2* in the ArkOS4Clone DTB database |
| Firmware | **dArkOS4Clone 20261126** ([lcdyk0517/arkos4clone](https://github.com/lcdyk0517/arkos4clone/releases)) |
| Kernel | 4.4 with the `arkos4clone_fix` battery driver |
| DTB | `consoles/sauce panel2/rk3326-r36s-sauce-panel2-linux.dtb` |
| Boot logo | `consoles/logo/480P/logo.bmp` |
| SD card | 64 GB (writes slowly, ~5 MB/s; 12.4 GB image took ~40 min) |

## Which firmware, and why

As of late 2026:

- **ArkOS** (christianhaitian / AeolusUX R3XS) is **archived** (June 2026). Still usable, no more updates.
- **dArkOSRE-R36** ([southoz](https://github.com/southoz/dArkOSRE-R36)): R36S-focused dArkOS build with an R36 Control Centre. Picked by motherboard ID. Last stable release was March 2026, with images on Mega and Google Drive.
- **(d)ArkOS4Clone** ([lcdyk0517](https://github.com/lcdyk0517/arkos4clone)): the most active option, with releases every few weeks and images on GitHub. Supports genuine R36S panels 0–4, Soy Sauce panels 1–5 and many clones. Ships current RetroArch and PPSSPP, plus an optional 5.10 kernel (Vulkan for PPSSPP and Flycast).
- **ROCKNIX** is the other main alternative.

I went with **dArkOS4Clone** (Debian-based dArkOS flavour, not the ArkOS flavour).

## 1. Identify the device (don't skip)

The wrong DTB gives a black screen or broken controls. Clones are common, and the "R36S" label tells you nothing.

1. Keep the **stock SD card**. Its `BOOT` partition has the DTB that matches your hardware.
2. Copy `rk3326-r35s-linux.dtb` (or `gameconsole-r36s.dtb`) off it.
3. Upload it to the maintainer's tool: <https://r36s.dpdns.org/dtbTools.html>
   - Or offline, compare the MD5 against `dtbTools/data/arkos4clone.json` from that site (see `scripts/identify-dtb.sh`).

Mine:

```
stock rk3326-r35s-linux.dtb  md5 0276a922c6206a81a67945b53c042c66
-> "SaySouce R36s -> Soy Sauce Panel 2"
   panel: elida,kd35t133-compatible, init sequence "05 96 01 11 05 32 01 29"
```

Hints on the stock card: a `R36S V5.txt` file. And if you see `rk3326-evb-lp3-v12-linux.dtb`, you have an EmuELEC-style clone.

## 2. Back up the stock card

The stock card is low quality. Mine already had unreadable folders, but those turned out to contain no games, only artwork and empty saves. Image the whole card before anything else (see the macOS note below for how to get raw access).

## 3. Prepare the image on a Mac (no Windows needed)

Download both `dArkOS4Clone-<date>.img.xz.7z.00x` parts, then:

```sh
brew install sevenzip xz dtc
7zz x dArkOS4Clone-20261126.img.xz.7z.001
xz -dk dArkOS4Clone-20261126.img.xz
```

Apply the device config **inside the image** before flashing, so the first boot is already right. This does exactly what the bundled `dtb_selector` does (read from its Go source):

```sh
hdiutil attach -imagekey diskimage-class=CRawDiskImage -nomount dArkOS4Clone-20261126.img
diskutil mount diskNs1          # the image's BOOT partition
cd /Volumes/BOOT
rm -f *.dtb *.ini
cp -X "consoles/sauce panel2/boot.ini" "consoles/sauce panel2/rk3326-r36s-sauce-panel2-linux.dtb" .
cp -X consoles/kernel/arkos4clone_fix/Image Image     # 4.4 kernel, fixed battery driver
cp -X consoles/logo/480P/logo.bmp .
cd ~ && diskutil unmount /Volumes/BOOT && hdiutil detach diskN
```

Kernel choice: the selector offers **4.4** (mature) or **5.10** (new, Vulkan, "not fully tested" per the maintainer). For 5.10, copy the DTB from `consoles/sauce panel2/5.10/` and the kernel from `consoles/kernel/5.10/Image`.

## 4. Flash from macOS

On recent macOS, `sudo dd of=/dev/rdiskN` fails with **"Operation not permitted"**, even as root, unless your terminal has Full Disk Access. Apple's `authopen` helper (the one imaging apps use) works without that. It shows a password prompt:

```sh
diskutil list                     # find the card, CHECK THE SIZE
diskutil unmountDisk /dev/diskN
dd if=dArkOS4Clone-20261126.img bs=4m | /usr/libexec/authopen -w /dev/rdiskN
```

Backing up a card works the same way: `/usr/libexec/authopen /dev/rdiskN > backup.img`

**Gotcha:** macOS automounts `BOOT` right after the write and drops `.fseventsd` and `.Spotlight-V100` on it, so a whole-card checksum won't match the image. Compare the BOOT files and the region before partition 1 instead, then delete those folders.

## 5. First boot

- Card in the OS slot, power on. ArkOS4Clone's wiki says **connect the charger**, and genuine units need the battery above 3.3 V.
- Hold the power button for a few seconds.
- The first anime-girl logo is U-Boot. After it, the first-boot script expands partition 3 to fill the card, formats it as exFAT `EASYROMS`, unpacks `roms.tar` and reboots. Its log goes to `BOOT/boot.log`.
- On a slow card the splash can sit for a long time. To see what it's doing, edit the `bootargs` line in `BOOT/boot.ini`: replace `quiet splash plymouth.ignore-serial-consoles` with `loglevel=7 ignore_loglevel plymouth.enable=0 console=tty0`.

### What actually happened on mine

1. **The first attempt hung on the splash for more than 10 minutes.** Afterwards there was no `BOOT/boot.log`, the partitions were unchanged, and the ext4 root was byte-identical to the image. So the first-boot script never ran, and the kernel never mounted root read-write.
2. **I rebooted with verbose boot and the splash program off (`plymouth.enable=0`), and it went straight through:** partition 3 expanded and was formatted exFAT, it rebooted, `roms.tar` unpacked, then `clone.sh` applied the device quirks. The whole thing took about 2 minutes.
3. From the log: `clone.sh` detects this DTB as `device=r36s`. It applies the dual-stick PPSSPP controls (`JOYSTICK_COUNT=2`), the `happy5` hotkey layout (`hotkey_btn=16`, the FN key), the R36S RetroArch configs and no screen rotation.
4. The final `bootargs` keep the splash program off but restore quiet mode:

```
... console=/dev/ttyFIQ0 quiet plymouth.enable=0 plymouth.ignore-serial-consoles consoleblank=0 max_cpufreq=1296 boot_cpufreq=1248 max_gpufreq=520 max_ddrfreq=666
```

5. **The clock was wrong after boot.** The log was stamped about 9 hours off, because there's no Wi-Fi for NTP. Set the time on the device, since some games (for example Pokémon's day/night cycle and berries) use the real-time clock.
6. After the first boot, the first 5 lines on the EmulationStation menu are only the bundled samples (American Laser Games, Wolfenstein, PyMO, …). That's normal: systems only appear once they have games in them.

## 6. ROMs, BIOS, apps

Copy games **after** the first boot, because it re-creates `EASYROMS`.

- ROM folders are the usual ArkOS names (`gba`, `nds`, `psp`, `psx`, `n64`, `snes`, `megadrive`, …). The full list is in `/etc/emulationstation/es_systems.cfg`.
- PSP: `.iso` / `.cso` / `.chd` / `.pbp` go in `psp/`. NDS: `nds/` (Drastic and DSperate are included).
- BIOS goes in `bios/`. PS1, GBA and NDS all run without real BIOS files (HLE), but real BIOS improves compatibility.
- Stock-card folders with no system in this firmware: `gbah`, `gbch`, `gbh`, `nesh`, `snesh`, `genh`, `gamegearh` (hack folders), `BGM` (old theme music), `tools` (old OS).
- **PortMaster**: no longer bundled up to date. Grab `Install.Full.PortMaster.sh` (the offline version, about 660 MB) from [PortMaster-GUI releases](https://github.com/PortsMaster/PortMaster-GUI/releases), drop it in `ports/`, and run it from the Ports menu. The R36S has no Wi-Fi without a USB dongle, hence the offline installer.
- On macOS, delete `._*` files after copying to exFAT. `scripts/copy-roms-macos.sh` does the copy and cleanup, and never overwrites the firmware's own config files.

## Performance expectations (RK3326)

- Perfect: everything up to GBA and PS1, most SNES and Genesis.
- Good: NDS (Drastic), lighter PSP games.
- Rough: heavy PSP games such as the GTA "Stories" games (around 15–25 fps with frameskip at 1x), most N64 beyond the classics, Dreamcast is hit and miss.

## What was special about my device

Things a generic "flash ArkOS" guide gets wrong for this unit:

1. **It's a clone, not a genuine R36S.** It's a Soy Sauce board (Y3506 family) with Panel 2. Generic ArkOS / dArkOS images and the R3XS "multipanel" picker don't have its DTB, so you need a clone-aware build (ArkOS4Clone, or dArkOSRE-R36's Soy Sauce support).
2. **The stock DTB isn't an exact match for the old AeolusUX identifier** (`dtbIdentify.htm` said "no match"). Only the newer ArkOS4Clone database recognised it, by MD5.
3. **The stock panel node is unusual.** `compatible = "elida,kd35t133", "simple-panel-dsi"` with a minimal init sequence (sleep-out and display-on only), plus red and blue LED GPIOs on the panel node. Matching on the panel-init-sequence alone points at "sauce panel2", which agrees with the MD5 result.
4. **No Windows was needed.** The `dtb_selector` steps were reproduced by hand on the Mac, inside the image, before flashing (step 3).
5. **macOS raw-disk access** needs `authopen` (step 4). `sudo dd` is blocked by TCC.
6. **First boot: charger on, splash program off.** dArkOSRE's guide says *charger off*, but ArkOS4Clone's says *charger on*, so follow the guide for the firmware you're actually using. On mine the first boot hung behind the splash, and booting with `plymouth.enable=0` fixed it (see "What actually happened on mine" in step 5).
7. **This 64 GB card writes slowly (~5 MB/s)**, so flashing the 12.4 GB image took about 40 minutes. The first-boot expansion itself took only about 2 minutes, once it actually ran.
8. **Stock-card damage:** `megadrive/` and `gamegear/` were unreadable through macOS's NTFS driver. Reading the NTFS partition from a full image with `7zz` showed they contained only gamelists, art and empty saves.

## Resources used

Guides I started from:
- r36sgameconsole.com setup guide: <https://r36sgameconsole.com/setup-guide/#quick-setup>
- r/R36S, "More detailed instructions for replacing SD cards": <https://www.reddit.com/r/R36S/comments/1o16era/more_detailed_instructions_for_replacing_sd_cards/>
- Handhelds wiki, R36S guides (archived Miraheze copy): <https://handhelds.miraheze.org/wiki/R36S_Guides_%E2%80%90_Tutorials_%E2%80%90_How%E2%80%90To%27s>, which moved to <https://handhelds.wiki/R36S_Guides_%E2%80%90_Tutorials_%E2%80%90_How%E2%80%90To%27s>
- Hobbyist Nirvana setup guide: <https://hobbyistnirvana.com/blogs/news/r36s-setup-guide>

Firmware and tools:
- ArkOS4Clone / dArkOS4Clone (used): <https://github.com/lcdyk0517/arkos4clone>, with [releases](https://github.com/lcdyk0517/arkos4clone/releases), the [wiki](https://github.com/lcdyk0517/arkos4clone/wiki) and the [installation page](https://github.com/lcdyk0517/arkos4clone/wiki/Installation)
- DTB identifier (newer, the one that matched): <https://r36s.dpdns.org/dtbTools.html>
- DTB customisation (joystick axes, battery, refresh rate): <https://lcdyk0517.github.io/tools/dtb-tools.html>
- AeolusUX ArkOS R3XS (archived) and the old screen identifier: <https://github.com/AeolusUX/ArkOS-R3XS>, <https://aeolusux.github.io/ArkOS-R3XS/tools/dtbIdentify.htm>
- AeolusUX R36S DTB collection: <https://github.com/AeolusUX/R36S-DTB>
- dArkOSRE-R36 (southoz) and its [firmware installation wiki](https://github.com/southoz/dArkOSRE-R36/wiki/Firmware-Installation): <https://github.com/southoz/dArkOSRE-R36>
- dArkOS upstream (christianhaitian): <https://github.com/christianhaitian/dArkOS>
- PortMaster: <https://github.com/PortsMaster/PortMaster-GUI/releases>
- Homebrew tools: `sevenzip` (`7zz`, which also reads NTFS images), `xz`, `dtc` (to decompile and compare DTBs)

Background reading:
- R36S firmware overview 2026: <https://techtactician.com/r36s-handheld-full-starter-guide/>, <https://r36sultra.com/r36s-firmware-update/>
- ArkOS4Clone issue tracker, for Soy Sauce reports: <https://github.com/lcdyk0517/arkos4clone/issues?q=sauce>
