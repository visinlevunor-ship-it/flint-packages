#!/bin/sh
# unzip, extracts .zip archives (static), with Debian's patches. Usage: ports/unzip/build.sh OUTDIR
. "$(dirname "$0")/../common.sh"
ports_init unzip "${1:?usage: build.sh OUTDIR}"
src=$(unpack "$(fetch main/u/unzip/unzip_6.0.orig.tar.gz 036d96991646d0449ed0aa952e4fbe21b476ce994abc276e49d30e686708bd37)")
debian_patches main/u/unzip/unzip_6.0-31ubuntu1.debian.tar.xz 7a39f16123ec664073b997690bddd68f5e9d1c8cc36e8b2a249c3ba8b73b221c "$src"
say "unzip"
# As Debian builds it: large files, Unicode names, no bzip2.
defs="-DACORN_FTYPE_NFS -DWILD_STOP_AT_DIR -DLARGE_FILE_SUPPORT -DUNICODE_SUPPORT -DUNICODE_WCHAR -DUTF8_MAYBE_NATIVE -DNO_LCHMOD -DDATE_FORMAT=DF_YMD -DNOMEMCPY -DNO_WORKING_ISPRINT"
(cd "$src" && make -f unix/Makefile unzips CC="$CC" LD="$CC" CF="$CFLAGS -I. $defs" LF2="$LDFLAGS" \
    AS="$CC -c" CRCA_O= >>"$LOG" 2>&1)
mkdir -p "$STAGE/usr/bin" "$STAGE/usr/share/licenses/unzip"
for b in unzip funzip unzipsfx; do cp "$src/$b" "$STAGE/usr/bin/"; done
ln -s unzip "$STAGE/usr/bin/zipinfo"
cp "$src/LICENSE" "$STAGE/usr/share/licenses/unzip/"
ports_package 6.0-31 "Extract .zip archives"
