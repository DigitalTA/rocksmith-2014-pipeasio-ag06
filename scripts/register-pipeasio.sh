#!/usr/bin/env bash
# Register PipeASIO in the Rocksmith 2014 (AppID 221680) Proton 11.0-3 prefix.
# Tested: PipeASIO v1.9.1-20261211, Proton 11.0-3, prefix .../compatdata/221680/pfx.
#
# IMPORTANT: do NOT use umu-run for this. umu-run/regsvr32/pipeasio-check hangs.
# Use the Proton 11.0-3 wine and, if using the register tool, PIPEASIO_REGISTER_WITHOUT_LOADING=1.
#
# Adjust the paths/Proton version for your machine. The input device is separate
# (see ~/.config/pipeasio/config.ini); this script only installs/registers the driver.
set -euo pipefail

PROTON="${PROTON:-$HOME/.local/share/Steam/steamapps/common/Proton 11.0}"
PFX="${PFX:-$HOME/.local/share/Steam/steamapps/compatdata/221680/pfx}"
PIPEASIO_LIB="${PIPEASIO_LIB:-$HOME/.local/lib/wine}"
WINE="$PROTON/files/bin/wine"
REGISTER_TOOL="${REGISTER_TOOL:-$HOME/.local/bin/pipeasio-register}"

echo "== Proton: $PROTON"
echo "== prefix: $PFX"
echo "== PipeASIO lib: $PIPEASIO_LIB"
echo "== wine: $WINE"

# 1) Copy the 64-bit front end into system32 and the 32-bit front end into syswow64.
install -Dm755 "$PIPEASIO_LIB/x86_64-windows/pipeasio64.dll" "$PFX/drive_c/windows/system32/pipeasio64.dll"
install -Dm755 "$PIPEASIO_LIB/i386-windows/pipeasio32.dll"  "$PFX/drive_c/windows/syswow64/pipeasio32.dll"

# 2) Register the ASIO keys (64-bit and Wow6432Node) and the DLL overrides.
export WINEPREFIX="$PFX"
"$WINE" reg add 'HKLM\SOFTWARE\ASIO\PipeASIO' /v CLSID /t REG_SZ /d '{2D3CA9E2-1193-4C5D-B5FD-38798F3DC074}' /f
"$WINE" reg add 'HKLM\SOFTWARE\ASIO\PipeASIO' /v Description /t REG_SZ /d 'PipeASIO Driver' /f
"$WINE" reg add 'HKLM\SOFTWARE\Wow6432Node\ASIO\PipeASIO' /v CLSID /t REG_SZ /d '{2D3CA9E2-1193-4C5D-B5FD-38798F3DC074}' /f
"$WINE" reg add 'HKLM\SOFTWARE\Wow6432Node\ASIO\PipeASIO' /v Description /t REG_SZ /d 'PipeASIO Driver' /f
"$WINE" reg add 'HKCU\Software\Wine\DllOverrides' /v pipeasio32 /t REG_SZ /d builtin /f
"$WINE" reg add 'HKCU\Software\Wine\DllOverrides' /v pipeasio64 /t REG_SZ /d builtin /f

# 3) Preferred: use the PipeASIO register tool with the Proton wine and no loading.
#    (It copies the DLLs/registers in one step and completed in seconds with the
#    Proton 11.0-3 wine + PIPEASIO_REGISTER_WITHOUT_LOADING=1.)
if [ -x "$REGISTER_TOOL" ]; then
  echo "== running pipeasio-register (Proton wine, registry-only) =="
  PIPEASIO_REGISTER_WITHOUT_LOADING=1 WINE="$WINE" WINEPREFIX="$PFX" "$REGISTER_TOOL"
else
  echo "== register tool not found; manual reg commands above are the fallback =="
fi

echo "== done. Verify with:"
echo "   WINEPREFIX=$PFX $WINE reg query 'HKLM\\SOFTWARE\\Wow6432Node\\ASIO\\PipeASIO'"
echo "   WINEPREFIX=$PFX $WINE reg query 'HKCU\\Software\\Wine\\DllOverrides' | grep -i pipeasio"
