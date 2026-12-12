# Things that did NOT work (Rocksmith 2014 + PipeASIO / AG06)

Save the next person time. These are the approaches/commands that were tried and failed, or that were only partially successful. The working setup is in `README.md`.

## WineASIO + JACK (the original approach) — did not work via Steam

- The Reddit r/rocksmith guide (KXStudio, `jackd`, `wineasio`, `threadirqs`) and the WineASIO + JACK stack never worked inside the Steam/Proton runtime.
- WineASIO loaded but could not reach the external `jackd` inside the Steam runtime (sandboxed `/dev/shm`), so ASIO init failed and the game reported "no audio output device".
- Outside the runtime (Proton 8.0 wine, `DISPLAY=:0`, `SteamAppId`/`SteamGameId` set), WineASIO enumerated 2/2 and created buffers, then aborted on a Wine 8.0 assertion:
  `ntdll/unix/virtual.c: create_view: Assertion '!((UINT_PTR)base & page_mask)' failed`.
  System Wine 11.23 and a Proton 11 attempt did not get past that either (no usable direct 32-bit setup).
- The `libjack9.so` stub repair (a 1-byte rename shift corrupted the stub, restored and re-patched exactly) did not lead to a stable Steam launch. Keep the legacy WineASIO/JACK files only as a fallback; they are not the working path.
- The runtime sandbox issue: even with a wrapper starting `jackd` inside the runtime, the reliable path became PipeASIO (no JACK).

## Old ASIO input mapping (`Input.0` empty / `Input.1` PipeASIO) — wrong

- The old Linux mapping (`Input.0` empty, `Input.1` = PipeASIO, sometimes `Input.1` = PipeASIO / `Mic` = PipeASIO) logged "logged IN 1" and did not map the guitar correctly.
- Working mapping: `[Asio.Input.0] Driver=PipeASIO Channel=0` and `[Asio.Input.Mic] Driver=PipeASIO Channel=1` (Input.0 ch0 / Mic ch1), with `Input.1` left empty (`Driver=` / `Channel=1`).
- Enabling `EnableWasapiOutputs`/`EnableWasapiInputs` (WASAPI instead of ASIO) was not the working path; keep them `0` so the game uses the ASIO driver.

## Launch option with literal `$HOME` — failed

- `PROTON_USE_WOW64=1 WINEDLLPATH=$HOME/.local/lib/wine %command%` (literal `$HOME`) did not make the game launch/show reliably.
- Working: the **absolute** path — `PROTON_USE_WOW64=1 WINEDLLPATH=/home/dta/.local/lib/wine %command%` (replace `/home/dta` with your home). The launch option in `localconfig.vdf` (line 252) had to be the absolute path.
- Also: `steam -applaunch` / `xdg-open steam://run/221680` can leave Steam runtime + Dolphin game-folder windows and no game. Use the Steam UI Play; if needed, clean restart via `/tmp/clean-steam.sh` (kill steamrt64/srt/pv/xdg-open/Dolphin, `steam -shutdown`, start normal `steam`).

## `pipeasio-manage` GUI without `libyaml-cpp.so.0.9` — failed to start

- `pipeasio-manage: error while loading shared libraries: libyaml-cpp.so.0.9: cannot open shared object file`.
- Fix: download the Arch `yaml-cpp` 0.9.0 x86_64 package from `archive.archlinux.org`, extract `usr/lib/libyaml-cpp.so.0.9.0` (350296 bytes) into `~/.local/lib/`, and symlink `libyaml-cpp.so.0.9 -> libyaml-cpp.so.0.9.0`. `ldd` then resolves; restart the manager with `~/.local/lib` on the loader path.
- `pacman -Sw` / `pacman -Si` were refused ("you cannot perform this operation unless you are root") — use the direct package download/extraction instead.
- A `patchelf` RUNPATH experiment failed and left a **0-byte** `libyaml-cpp.so.0.9.0`, making the manager unloadable. Remove/overwrite it with the correct 350296-byte file (the symlink then works).

## `umu-run` registration/install hangs — failed

- `WINE=umu-run PROTONPATH=...` / the manager `install`/`repair` via `umu-run` sat at 0 CPU in `steam.exe`, `regsvr32`, `pipeasio-check`, or `proton waitforexitandrun` for minutes. Kill those stuck processes.
- Working: `WINE="$PROTON/files/bin/wine"` (Proton 11.0-3) with `PIPEASIO_REGISTER_WITHOUT_LOADING=1` (registry-only) — completed in seconds (exit 0). The background manager install hit "Process timed out: .../umu-run" and `ok:false` after "Backing up existing PipeASIO files and registration"; the v1.9.1 registration works without the manager install.
- The manager `check` on the 221680 prefix says "Install or repair this prefix with the manager before checking it" and status `needs-repair` because the register-tool install is not manager-managed. The manager install would update to v1.10.1/manage but hangs on `umu-run`; it is optional. The working setup uses the register-tool registration + `~/.config/pipeasio/config.ini` + the launch option; no manager install needed.

## Stuck Steam launch / legacycompat evaluator / stale `pfx.lock` — caused "no game window"

- The Play click got stuck in the Proton legacycompat `iscriptevaluator.exe`, with leftover `pipeasio-check`/`umu-run`/`waitforexitandrun` processes and a stale `compatdata/221680/pfx.lock`; the game did not show a window.
- Fix: kill the stuck `pipeasio-check`/`umu-run`/`waitforexitandrun`/`iscriptevaluator`/`SteamLaunch` processes, remove the stale `pfx.lock` (only if no process holds it — `fuser` check), verify the absolute `WINEDLLPATH` launch option, and retry Play. `scripts/cleanup-stuck-launch.sh`.
- The `Proton: Error while copying to .../pfx/drive_c/windows/system32/amdxcffx64.dll: No such file or directory` in the Steam log was a symptom of the stuck launch, not the root cause — do not chase it as the cause.
- The `pfx.lock` removal/`fuser` check: the file can exist with no visible holder after a killed launch; removing it when nothing holds it is safe, but check first.

## `pipeasio-manage` GUI showing the input device as blank — wrong GUI / wrong settings location

- The blank input device in the `pipeasio-manage` GUI is the **target manager** GUI, not the PipeASIO driver settings. The driver settings are `~/.config/pipeasio/config.ini` (or the `pipeasio-settings` GUI).
- The input only worked after switching the PipeASIO input device from a **custom entry** to the **AG06** (`alsa_input.usb-Yamaha_Corporation_AG06_AG03-00.analog-stereo.2`). The custom entry did not carry the guitar signal. Friends must set their own device/channel manually.
- The `pipeasio-manage` target manager is for installing/managing prefixes (and its GUI/CLI needs the yaml-cpp fix); it is not where the ALSA input device is configured.

## Proton 9.0-203 / old prefix registration — did not show devices

- The prefix was still Proton 9.0-203 when the 64-bit `pipeasio64.dll` was copied to `system32` and the registry keys/defaults were set with Proton 9 wine; the game still saw 0 devices (`GetWineAsioInfo ... Not found`; PipeASIO requests failing).
- Working: Proton **11.0-3** with `PROTON_USE_WOW64=1` (new WoW64) and the 32-bit front end (`pipeasio32.dll` in `syswow64`) plus the registry keys and `DllOverrides`. The Proton 9 registration/64-bit-in-system32 approach is not the working path.
- The backups `221680.bak-proton11` / `221680.bak-proton11-live` are Proton 11.0-100 (Proton - Experimental), not the live Proton 11.0-3 prefix. The live prefix is 11.0-3 with the PipeASIO registration.
- `pipeasio-register` via `umu-run` hung; the Proton 11.0-3 wine + `PIPEASIO_REGISTER_WITHOUT_LOADING=1` is the working method.

## `RS_ASIO-log.txt` old entries / wrong driver

- Old log entries showing only `WineASIO`, PipeASIO requests "failed", and `0 render devices, 0 capture devices` are from the failed WineASIO/JACK/Proton 9 attempts. The working log shows the PipeASIO `in_1`/`in_2` channels, `input[0]`/`input[2]` OK, `1 render devices, 2 capture devices`, and the `ASIO IN 0`/`ASIO IN 2` capture with `NumFramesRead: 256`.
- The `amdxcffx64.dll` copy error and the old "No audio output device" screen are symptoms of the failed/stuck launch, not the final working state.

## FUBAR variant

- `Rocksmith2014FUBAR` has its own `RS_ASIO.ini` (the same PipeASIO mapping) but is a separate variant; the documented working target here is the main **221680** `Rocksmith2014`. The FUBAR log had the "needs new WoW64 / WINEDLLPATH" error; do not assume the FUBAR prefix/launch is configured the same way. The same ASIO/PipeASIO approach applies, but adjust the game dir/prefix/AppID as needed.

## Low volume

- Attributed to **hardware** (guitar/interface gain), not software/PipeASIO. Do not chase it in software; the working setup has input/output confirmed with the low volume present.

## Manager install to v1.10.1 — optional / hung

- The manager `install`/`repair` to PipeASIO v1.10.1 (from `~/.local/share/pipeasio/versions`) is not required and hung on `umu-run` (`Process timed out: .../umu-run`, `ok:false`). The tested working driver is v1.9.1-20261211 in `~/.local/lib/wine`. If you try v1.10.1, expect the same `umu-run` hang and use the Proton 11.0-3 wine + registry-only method / kill the stuck processes.
