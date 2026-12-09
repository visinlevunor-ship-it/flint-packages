#!/bin/sh
# 7-Zip (7zz, also as 7z), with Debian's patches; the maintained successor to p7zip. Every
# format 7-Zip reads, except RAR (left out of Debian's source). Static.
# Usage: ports/7zip/build.sh OUTDIR
. "$(dirname "$0")/../common.sh"
ports_init 7zip "${1:?usage: build.sh OUTDIR}"
src=$(unpack "$(fetch universe/7/7zip/7zip_26.06+dfsg.orig.tar.xz a7840bea960366d153359863732dc216b518f223c0d0e666921be726e9996e7c)")
debian_patches universe/7/7zip/7zip_26.06+dfsg-1.debian.tar.xz 45ccbfb7858f0e395f968ed0c268d8f870b00a4954c1b68cd831d73414c6a78c "$src"
# Debian's getcwd patch only lets glibc and Apple ask getcwd(NULL, 0) for the directory;
# musl allocates it too. Without this, 7z cannot create an archive given a relative path.
grep -q 'defined(__GLIBC__) || defined(__APPLE__)' "$src/CPP/Windows/FileDir.cpp" || die "the getcwd code changed"
sed -i 's/defined(__GLIBC__) || defined(__APPLE__)/defined(__GLIBC__) || defined(__APPLE__) || defined(__linux__)/' "$src/CPP/Windows/FileDir.cpp"
say "7zip"
# zig's C compiler is clang: 7-Zip's clang settings, without -Werror (newer clang warns more).
(cd "$src" && make -j"$JOBS" -C CPP/7zip/Bundles/Alone2 -f ../../cmpl_clang.mak CC="$CC" CXX="$CXX" \
    CFLAGS_WARN_WALL="-Wall" DISABLE_RAR=1 DEB_7Z_CFLAGS="$CFLAGS" DEB_7Z_CXXFLAGS="$CXXFLAGS" DEB_7Z_CPPFLAGS="$CPPFLAGS" \
    DEB_7Z_LDFLAGS="$LDFLAGS" >>"$LOG" 2>&1)
mkdir -p "$STAGE/usr/bin" "$STAGE/usr/share/licenses/7zip"
install -m 0755 "$(find "$src/CPP/7zip/Bundles/Alone2/b" -name 7zz -type f)" "$STAGE/usr/bin/7zz"
ln -s 7zz "$STAGE/usr/bin/7z"
cp "$src/DOC/License.txt" "$STAGE/usr/share/licenses/7zip/"
ports_package 26.06 "7-Zip: .7z, .zip, .tar, .xz, .iso and many more archive formats"
