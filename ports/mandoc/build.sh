#!/bin/sh
# mandoc: man, apropos and the manual page formatter (static). Usage: ports/mandoc/build.sh OUTDIR
. "$(dirname "$0")/../common.sh"
ports_init mandoc "${1:?usage: build.sh OUTDIR}"
lib_zlib
src=$(unpack "$(fetch universe/m/mdocml/mdocml_1.14.6.orig.tar.gz 8bf0d570f01e70a6e124884088870cbed7537f36328d512909eb10cd53179d9c)")
say "mandoc"
cat > "$src/configure.local" <<EOC
PREFIX=/usr
BINDIR=/usr/bin
SBINDIR=/usr/sbin
MANDIR=/usr/share/man
MANPATH_DEFAULT=/usr/share/man:/usr/local/share/man
CC="$CC"
CFLAGS="$CFLAGS"
LDFLAGS="$LDFLAGS"
STATIC=-static
LD_OHASH=
HAVE_WCHAR=1
UTF8_LOCALE=C.UTF-8
BINM_MAN=man
BINM_APROPOS=apropos
BINM_WHATIS=whatis
BINM_MAKEWHATIS=makewhatis
BINM_SOELIM=soelim
MANM_MAN=man
MANM_MDOC=mdoc
MANM_ROFF=roff
MANM_EQN=eqn
MANM_TBL=tbl
INSTALL_PROGRAM="install -m 0755"
EOC
(cd "$src" && ./configure >>"$LOG" 2>&1 && make -j"$JOBS" >>"$LOG" 2>&1 && make install DESTDIR="$STAGE" >>"$LOG" 2>&1)
rm -rf "$STAGE/usr/lib" "$STAGE/usr/include"
# No search database is installed: man finds pages without one; makewhatis makes one for apropos.
mkdir -p "$STAGE/usr/share/licenses/mandoc" && cp "$src/LICENSE" "$STAGE/usr/share/licenses/mandoc/"
ports_package 1.14.6 "man, apropos and the manual page formatter"
