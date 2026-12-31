# Ports

Recipes that turn third-party programs into Flint packages. Each one is a POSIX shell script:

```sh
ports/NAME/build.sh OUTDIR           # stages OUTDIR/control and OUTDIR/files/
pkg build OUTDIR x86_64/             # -> x86_64/NAME-VERSION.fpk
pkg index x86_64/ && pkg sign x86_64/ ~/flint-keys/flint.key
```

Every program is built **static** for x86-64 with musl, so a package needs nothing else on the
system to run. The exception is software that only ships built for glibc (Firefox): those
packages hold Ubuntu's own binaries, which Flint runs with flint-glibc (Flint 1.1 and later).

## Where sources come from

Every source is pinned, and a recipe refuses anything that doesn't match:

- **C programs:** release tarballs as Ubuntu's archive keeps them, checked against a SHA-256
  written in the recipe (Launchpad is the fallback mirror).
- **Rust programs:** crates from crates.io at a fixed version, built with the crate's own
  `Cargo.lock` (`--locked`). Cargo checks every crate's SHA-256.
- **Go programs:** GitHub at a tagged release, with the tag's commit checked. Modules are
  verified against the program's `go.sum`.
- **Programs built for glibc:** Ubuntu's binary packages (`.deb`), each pinned by SHA-256 in
  the recipe or in a list beside it (`ports/NAME/debs`, made by `ports/deb-closure.py`, which
  follows the dependencies). `deb_unpack` and `deb_unpack_list` fetch and unpack them; set
  `GLIBC=1` so `ports_package` accepts their binaries. Their libraries live in
  `/usr/lib/x86_64-linux-gnu`, which Flint's own programs never use.

## What a build host needs

A Linux machine (configure scripts run what they compile) with:

- **zig**, used as the C/C++ compiler (`zig cc -target x86_64-linux-musl`); `pip install ziglang`
  also works
- make, perl, xz, bzip2, autoconf, automake, bison, pkg-config, file and tic
- **cargo** for the Rust ports. If rustup has no `x86_64-unknown-linux-musl` target, std is
  built from source instead (needs the `rust-src` component).
- **go** and **git** for the Go ports
- for the X11 ports (xorg, dwm, st, dmenu): **meson**, **ninja** and **python3**; the X
  libraries they share are built once and kept in `~/.cache/flint-ports`
- for the glibc ports (gtk3-runtime, firefox): **ar** and **glib-compile-schemas**
  (Ubuntu: `libglib2.0-bin`)
- for `kernels/`: a built [flint-linux](https://github.com/visinlevunor-ship-it/flint-linux)
  checkout (`FLINT=/path/to/flint-linux`)

`common.sh` holds the shared parts: fetching and checking sources, the zig toolchain, the
libraries several ports share (ncurses, zlib, mbedTLS, curl, libevent, popt, the X client
libraries) and the Rust and
Go build steps.

## A Rust or Go program: one line

If a program is on crates.io, or a Go program on GitHub, and needs nothing special, a line in `programs` is
enough:

```
rust hexyl 0.17.0 hexyl | Hex viewer with colors
go gdu 6.0.0 dundee/gdu v6.0.0 87c07e3a4c8d8180b5ad7dde85ffaa81f88a8228 ./cmd/gdu | Fast disk usage analyzer
```

`ports/program/build.sh NAME OUTDIR` builds it, and `ports/check.sh OUTDIR` sees whether it starts.

## Writing a new port

Copy a recipe close to what you need:

| Kind | Example |
|---|---|
| autoconf C program | `nano`, `htop`, `strace` |
| plain Makefile | `tree`, `lua` |
| Rust crate | `ripgrep` (two lines) |
| Go program | `fzf`, `micro` |

The steps are: `ports_init NAME OUTDIR`, any `lib_*` it needs, the build into `$STAGE`, then
`ports_package VERSION "description" [config files]`. Put the program's license in
`$STAGE/usr/share/licenses/NAME/`.

A package that would be over 50 MB compressed calls `ports_split MAX_KIB` after
`ports_package`: it moves files into NAME-part1, NAME-part2... (separate directories next to OUTDIR)
and makes NAME depend on them, since GitHub refuses files over 100 MB. Run `pkg build` on
each of those directories.
