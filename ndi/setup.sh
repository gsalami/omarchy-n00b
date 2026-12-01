#!/bin/bash
# Richtet NDI für «Bildschirm senden» ein:
#   1. NDI SDK (libndi) als Paket, falls noch nicht installiert
#   2. den kleinen Sender n00b-ndi-send nach ~/.local/bin bauen
#
# Das NDI SDK darf nicht mitgeliefert werden (NDI-Lizenz). Es wird deshalb direkt bei NDI
# heruntergeladen; mit der Installation akzeptierst du die NDI SDK License Agreement.
#
# Wir bauen das AUR-Paket «ndi-sdk» lokal mit zwei Anpassungen:
#   - aarch64 (z. B. Asahi auf Apple Silicon): nimmt die ARM64-Bibliothek aus dem SDK
#   - NDI tauscht die Datei unter derselben Adresse aus, die AUR-Prüfsumme veraltet dadurch
#     regelmässig; geprüft wird stattdessen, dass libndi tatsächlich startet.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

if ! pacman -Q ndi-sdk >/dev/null 2>&1 && [[ ! -e /usr/lib/libndi.so ]]; then
  for tool in git makepkg cc; do
    command -v "$tool" >/dev/null || { echo "NDI: $tool fehlt (base-devel installieren)." >&2; exit 1; }
  done
  build=$(mktemp -d)
  trap 'rm -rf "$build"' EXIT
  git clone -q https://aur.archlinux.org/ndi-sdk.git "$build/ndi-sdk"
  cd "$build/ndi-sdk"
  python3 - <<'PY'
from pathlib import Path
p = Path("PKGBUILD")
s = p.read_text()
s = s.replace("arch=('x86_64')", "arch=('x86_64' 'aarch64')")
s = s.replace('package() {\n    local _sdkdir',
              'package() {\n    local _ndiarch="${CARCH}-linux-gnu"\n'
              '    [[ $CARCH == aarch64 ]] && _ndiarch="aarch64-rpi4-linux-gnueabi"\n    local _sdkdir', 1)
s = s.replace("bin/${CARCH}-linux-gnu/", "bin/${_ndiarch}/").replace("lib/${CARCH}-linux-gnu/", "lib/${_ndiarch}/")
p.write_text(s)
PY
  echo "NDI SDK wird heruntergeladen und gebaut …"
  makepkg -f --skipchecksums --noconfirm >/dev/null
  echo "NDI SDK wird installiert (Passwortfenster) …"
  pkexec pacman -U --noconfirm ./ndi-sdk-*.pkg.tar.*
  cd "$here"
fi

mkdir -p ~/.local/bin
cc -O2 -Wall -o ~/.local/bin/n00b-ndi-send "$here/ndi-send.c" -lndi

# Kurztest: startet libndi auf diesem Rechner?
test_dir=$(mktemp -d)
printf '#include <Processing.NDI.Lib.h>\nint main(){return NDIlib_initialize()?0:1;}\n' >"$test_dir/t.c"
if cc -o "$test_dir/t" "$test_dir/t.c" -lndi && "$test_dir/t"; then
  echo "NDI bereit."
else
  echo "NDI: libndi startet auf diesem Rechner nicht." >&2
  rm -rf "$test_dir"
  exit 1
fi
rm -rf "$test_dir"
