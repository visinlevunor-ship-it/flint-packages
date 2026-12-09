#!/bin/sh
# brightnessctl: read and set the screen backlight and LEDs (static). Not setuid: on Flint,
# devd lets the video group write the backlight (the flint user is in it).
# Usage: ports/brightnessctl/build.sh OUTDIR
. "$(dirname "$0")/../common.sh"
ports_init brightnessctl "${1:?usage: build.sh OUTDIR}"
src=$(unpack "$(fetch universe/b/brightnessctl/brightnessctl_0.5.1.orig.tar.gz a68869e23f56ac4f2e28f1783002810ddbf10f95e1af9b48b2912fb169f46994)")
say "brightnessctl"
(cd "$src" && make brightnessctl CC="$CC" CFLAGS="$CFLAGS -std=c99 -DVERSION=\\\"0.5.1\\\" -D_POSIX_C_SOURCE=200809L" LDFLAGS="$LDFLAGS" >>"$LOG" 2>&1)
mkdir -p "$STAGE/usr/bin" "$STAGE/usr/share/licenses/brightnessctl"
install -m 0755 "$src/brightnessctl" "$STAGE/usr/bin/"
cp "$src/LICENSE" "$STAGE/usr/share/licenses/brightnessctl/"
ports_package 0.5.1 "Read and set the screen backlight"
