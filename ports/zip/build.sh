#!/bin/sh
# zip, makes .zip archives (static), with Debian's patches. Usage: ports/zip/build.sh OUTDIR
. "$(dirname "$0")/../common.sh"
ports_init zip "${1:?usage: build.sh OUTDIR}"
src=$(unpack "$(fetch main/z/zip/zip_3.0.orig.tar.gz f0e8bb1f9b7eb0b01285495a2699df3a4b766784c1765a8f1aeedf63c0806369)")
debian_patches main/z/zip/zip_3.0-16ubuntu1.debian.tar.xz 1b22a263b096d2ed230fcaef9d884f068d118100242d6bf28b650f33aab7a327 "$src"
say "zip"
(cd "$src" && make -f unix/Makefile generic CC="$CC" CFLAGS="$CFLAGS" LFLAGS1="$LDFLAGS" >>"$LOG" 2>&1)
mkdir -p "$STAGE/usr/bin" "$STAGE/usr/share/licenses/zip"
for b in zip zipcloak zipnote zipsplit; do cp "$src/$b" "$STAGE/usr/bin/"; done
cp "$src/LICENSE" "$STAGE/usr/share/licenses/zip/"
ports_package 3.0-16 "Make .zip archives"
