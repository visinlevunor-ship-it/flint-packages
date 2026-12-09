#!/bin/sh
# GNU wget (static, TLS by OpenSSL), with Debian's patches. Usage: ports/wget/build.sh OUTDIR
. "$(dirname "$0")/../common.sh"
ports_init wget "${1:?usage: build.sh OUTDIR}"
lib_zlib
lib_openssl
src=$(unpack "$(fetch main/w/wget/wget_1.25.0.orig.tar.gz 766e48423e79359ea31e41db9e5c289675947a7fcf2efdcedb726ac9d0da3784)")
debian_patches main/w/wget/wget_1.25.0-3ubuntu1.debian.tar.xz cec6aa42a7b6b130e9f1e16adf2a664f27c3eeaa8ba9543c5a72a365c44ec4df "$src"
say "wget"
(cd "$src" && ./configure $HOSTFLAGS --prefix=/usr --sysconfdir=/etc --with-ssl=openssl --with-libssl-prefix="$SYSROOT" \
    --with-zlib --without-libpsl --disable-iri --disable-pcre --disable-pcre2 --without-metalink --without-libuuid \
    --disable-nls --disable-rpath \
    OPENSSL_CFLAGS="-I$SYSROOT/include" OPENSSL_LIBS="-lssl -lcrypto" >>"$LOG" 2>&1 \
    && make -j"$JOBS" >>"$LOG" 2>&1 && make install DESTDIR="$STAGE" >>"$LOG" 2>&1)
rm -rf "$STAGE/usr/share/info" "$STAGE/usr/share/man" "$STAGE/usr/share/locale"
mkdir -p "$STAGE/usr/share/licenses/wget" && cp "$src/COPYING" "$STAGE/usr/share/licenses/wget/"
ports_package 1.25.0 "Download files over HTTP and HTTPS" etc/wgetrc
echo "depends: ca-certificates" >> "$OUT/control"
