# Rocksmith 2014 Remastered + PipeASIO + Yamaha AG06 on Linux

Archival record of a working setup for **Rocksmith 2014 Remastered** (Steam AppID **221680**) on **CachyOS/Arch** using **PipeASIO** (M0n7y5/pipeasio) on **Proton 11.0-3**, with the **Yamaha AG06/AG03 USB interface** as both output and guitar input. Verified 2026-12-12. This repository and the work documented here were created with Hermes agent.

> **YOUR SOUND DEVICE IS MANUAL AND USER-SPECIFIC.** The PipeASIO input device in `~/.config/pipeasio/config.ini` (or the `pipeasio-settings` GUI) must be set to *your* device. The example in this repo is the AG06's PipeWire/PulseAudio source name (`alsa_input.usb-Yamaha_Corporation_AG06_AG03-00.analog-stereo`). Note that `arecord -l` shows the ALSA card/device (`card 5: AG06AG03 ... device 0`, i.e. `hw:5,0`), while the PipeASIO input_device is the PipeWire/PulseAudio source name — different namings for the same device; the config uses the source name (no `.2` suffix). In this setup the input only worked after switching the PipeASIO input device from a custom entry to the AG06 — you must do the equivalent for your interface. The blank input device shown by the `pipeasio-manage` *target manager* GUI is the wrong GUI; the driver settings live in `~/.config/pipeasio/config.ini` / the `pipeasio-settings` GUI.

> **Low volume is a hardware issue, not a software/PipeASIO issue.** In this setup Rocksmith complained about low volume after input started working; it is attributed to the guitar/interface gain (hardware), not to the ASIO/PipeASIO stack. Do not spend hours chasing it in software.

## What works

- The game launches and shows the Rocksmith window via the **Steam UI Play** (not `steam -applaunch`).
- Audio output through the AG06 (PipeASIO -> PipeWire/ALSA -> AG06).
- Guitar input through the AG06 (PipeASIO `input_device` set to the AG06; `Input.0` Channel=0 / `Mic` Channel=1 mapping). After swapping the PipeASIO input device from a custom entry to the AG06, audio in worked.
- `RS_ASIO-log.txt` shows the PipeASIO ASIO input channels `in_1`/`in_2`, the game capturing `ASIO IN 0` / `ASIO IN 2`, `NumFramesRead: 256`; audio in/out confirmed.
- The low volume is hardware (see above).

## Target / versions

- Rocksmith 2014 Remastered, Steam AppID **221680**.
- **Proton 11.0-3** (`proton-11.0-3-x86_64`), CachyOS/Arch. Proton 9/8 with the new-WoW64 PipeASIO path did not work.
- **PipeASIO v1.9.1-20261211** (the tested files in `~/.local/lib/wine`). The manager's v1.10.1 is optional; its install hangs on `umu-run` (see `THINGS-THAT-DID-NOT-WORK.md`).
- RS-ASIO (the game's ASIO wrapper) with the `RS_ASIO.ini` below.

## Prerequisites

- PipeASIO v1.9.1 (or v1.10.1) files: `i386-windows/pipeasio32.dll`, `x86_64-windows/pipeasio64.dll`, `x86_64-unix/pipeasio32.so`, `pipeasio64.so`. From the [M0n7y5/pipeasio](https://github.com/M0n7y5/pipeasio) releases (or the manager's `~/.local/share/pipeasio/versions`).
- rs_asio files (the Rocksmith ASIO wrapper) from https://github.com/mdias/rs_asio — installed previously; keep them with the game/prefix as needed.
- Steam with **Proton 11.0-3** selected for 221680 (Properties > Compatibility).
- Your audio interface connected; know its ALSA input device name (`arecord -l` / `arecord -L` / `pactl list sources`).
- For the optional `pipeasio-manage` CLI/GUI: the Arch `yaml-cpp` 0.9.0 `libyaml-cpp.so.0.9.0` in `~/.local/lib` with a `libyaml-cpp.so.0.9` symlink (see `THINGS-THAT-DID-NOT-WORK.md`). The working setup below does **not** require the manager.
- No root/sudo is needed; everything is user-local (`~/.local`, the Steam compatdata prefix).

## Packages (CachyOS/Arch)

Required:
- **PipeASIO** v1.9.1-20261211 (or v1.10.1): the M0n7y5/pipeasio **GitHub releases** (the DLLs/so files) installed to `~/.local/lib/wine`, as done here. It is also in the **AUR** as `pipeasio` (build), `pipeasio-bin` (prebuilt), or `pipeasio-git` (git master) — e.g. `paru -S pipeasio` / `yay -S pipeasio-bin`; the AUR package installs system-wide under `/usr`, including the 32-bit WoW64 front end since 1.8.1-2. This setup used the GitHub release files, not the AUR/system-wide install.
- **Steam + Proton 11.0-3** for 221680: the Steam client (native on CachyOS) with the Proton 11.0-3 compatibility tool selected; the Proton is the Steam compatibility tool, not a separate package in this setup.
- **Rocksmith 2014 Remastered** (Steam AppID 221680).

Optional / helper packages (standard Arch repos unless noted):
- `yaml-cpp` (Arch **standard repo**; provides `libyaml-cpp.so.0.9`) — only for the optional `pipeasio-manage` CLI/GUI. (The 0.9.0 package was downloaded from the Arch archive, standard repo, not AUR.)
- `alsa-utils` (Arch **standard repo**) — `arecord -l` / `arecord -L` / `aplay -l` to find the ALSA input device.
- `psmisc` (Arch **standard repo**) — `fuser` in `scripts/cleanup-stuck-launch.sh`.
- `git` / `gh` (Arch **standard repos**) — clone/push this repo (the `gh` for the GitHub).
- An AUR helper (`paru` / `yay`) only if you choose the AUR PipeASIO package above. (`paru` is in the Arch extra/standard repos; `yay` is commonly installed from the AUR — check your mirror.)

## Steps

1. **Select Proton 11.0-3** for 221680 in Steam (Properties > Compatibility). Proton 11.0-3 supports the new WoW64 32-bit front end that Rocksmith (32-bit) needs.
2. **Install PipeASIO v1.9.1** to `~/.local/lib/wine/`:
   - `i386-windows/pipeasio32.dll`
   - `x86_64-windows/pipeasio64.dll`
   - `x86_64-unix/pipeasio32.so`
   - `x86_64-unix/pipeasio64.so`
3. **Set the launch option** (Steam > Properties > Launch Options). Use the **absolute** path — the literal `$HOME` in the launch option did not work:
   ```
   PROTON_USE_WOW64=1 WINEDLLPATH=/home/dta/.local/lib/wine %command%
   ```
   Replace `/home/dta` with your home directory. This is stored in `userdata/<id>/config/localconfig.vdf` under the game's `LaunchOptions` (line 252 here).
4. **Register PipeASIO in the 221680 prefix.** Use the Proton 11.0-3 wine, **not** `umu-run` (it hangs):
   - Copy `pipeasio64.dll` to `.../compatdata/221680/pfx/drive_c/windows/system32/pipeasio64.dll`
   - Copy `pipeasio32.dll` to `.../compatdata/221680/pfx/drive_c/windows/syswow64/pipeasio32.dll`
   - Register `HKLM\SOFTWARE\ASIO\PipeASIO` and `HKLM\SOFTWARE\Wow6432Node\ASIO\PipeASIO` with CLSID `{2D3CA9E2-1193-4C5D-B5FD-38798F3DC074}` and Description `PipeASIO Driver`
   - Register `HKCU\Software\Wine\DllOverrides` `pipeasio32=builtin` and `pipeasio64=builtin`
   - Preferred: `PIPEASIO_REGISTER_WITHOUT_LOADING=1 WINE="$PROTON/files/bin/wine" WINEPREFIX="$PFX" ~/.local/bin/pipeasio-register` (completed in seconds with Proton 11.0-3). The manual equivalent is in `scripts/register-pipeasio.sh`. If a registration/install hangs in `umu-run`/`regsvr32`/`pipeasio-check`, kill those stuck processes and retry with the Proton wine + registry-only mode.
5. **Set the game's `RS_ASIO.ini`** (in the Rocksmith2014 game dir) to the working content in `configs/RS_ASIO.ini`:
   - `EnableAsio=1`, `EnableWasapiOutputs=0`, `EnableWasapiInputs=0`
   - `[Asio.Output] Driver=PipeASIO`, `BaseChannel=0`
   - `[Asio.Input.0] Driver=PipeASIO`, `Channel=0`
   - `[Asio.Input.Mic] Driver=PipeASIO`, `Channel=1`
   - The old `Input.0`-empty / `Input.1`-PipeASIO mapping was wrong; the working mapping is `Input.0` ch0 / `Mic` ch1.
6. **Set the PipeASIO input device MANUALLY.** In `~/.config/pipeasio/config.ini` (or the `pipeasio-settings` GUI):
   ```
   [pipeasio]
   inputs = 2
   outputs = 2
   buffer_size = 256
   fixed_buffer_size = 1
   sample_rate = 48000
   auto_connect = 1
   follow_device_clock = 0
   realtime = 0
   output_device =
   input_device = <your ALSA input device>
   node_name =
   ```
   The example here is `alsa_input.usb-Yamaha_Corporation_AG06_AG03-00.analog-stereo` (the AG06; the PipeWire/PulseAudio source name — `arecord -l` shows the ALSA card/device `card 5 ... device 0` = `hw:5,0`, a different naming for the same device; no `.2` suffix). **You must replace this with your own device/channel** — the input only worked after switching from a custom entry to the AG06. The `pipeasio-manage` *target manager* GUI showing the input device blank is the wrong GUI; the driver settings are `~/.config/pipeasio/config.ini` / the `pipeasio-settings` GUI.
7. **Launch with the Steam UI Play** (not `steam -applaunch`; that can leave Steam runtime + Dolphin windows and no game). If the window does not appear:
   - Kill the stuck `umu-run` / `pipeasio-check` / `regsvr32` / `waitforexitandrun` / `iscriptevaluator` / `SteamLaunch` processes for 221680.
   - Remove the stale `compatdata/221680/pfx.lock` only if no process holds it (`fuser` check).
   - Verify the launch option is the absolute `WINEDLLPATH` (not `$HOME`), then retry Play.
   - `scripts/cleanup-stuck-launch.sh` does the cleanup.
8. **Verify:** `RS_ASIO-log.txt` should show the PipeASIO `ASIO IN 0` / `ASIO IN 2` capture and `NumFramesRead: 256` (see `logs/RS_ASIO-log-working-excerpt.txt`). Audio in/out works. The low volume is hardware.
9. **Optional manager:** the `pipeasio-manage` CLI works after the yaml-cpp fix; the Rocksmith target is `steam:781ff3db26c8c09447ab17b4`, status `needs-repair` (the register-tool install is not manager-managed). The manager install/repair to v1.10.1 hangs on `umu-run`; the working setup does not need it. The manager GUI needs the yaml-cpp lib on the loader path/restart; its blank input device is the wrong GUI.

## Files

- `configs/RS_ASIO.ini` — the working game ini (Input.0 ch0 / Mic ch1).
- `configs/pipeasio-config.ini` — the working `~/.config/pipeasio/config.ini` (AG06 example; **replace `input_device` with yours**).
- `scripts/register-pipeasio.sh` — the registration commands (Proton 11.0-3 wine; no `umu-run`).
- `scripts/cleanup-stuck-launch.sh` — kill stuck launch processes / remove a stale `pfx.lock`.
- `logs/RS_ASIO-log-working-excerpt.txt` — the working log excerpt (the ASIO IN 0/2 capture, 256 frames).

## Links

- PipeASIO: https://github.com/M0n7y5/pipeasio
- rs_asio issue #629 (32-bit / new WoW64 requirement): https://github.com/mdias/rs_asio/issues/629
- rs_asio (the Rocksmith ASIO wrapper/driver files — installed previously): https://github.com/mdias/rs_asio
- The older Reddit guide (WineASIO/JACK approach — see what did not work): the r/rocksmith thread referenced in the session history.
- Arch `yaml-cpp` package (for the optional manager): https://archive.archlinux.org/packages/extra/yaml-cpp/
- AUR `pipeasio` / `pipeasio-bin` / `pipeasio-git`: https://aur.archlinux.org/packages?query=pipeasio

## Low volume

Hardware (guitar/interface gain), not a software/PipeASIO issue. See the note at the top.

See `THINGS-THAT-DID-NOT-WORK.md` for the failed approaches and commands so the next person does not repeat them.
