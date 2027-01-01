# Flint Linux packages

The package repository for [Flint Linux](https://github.com/visinlevunor-ship-it/flint-linux),
and the recipes (`ports/`) that build it.

Flint's `pkg` reads it from
`https://raw.githubusercontent.com/visinlevunor-ship-it/flint-packages/main/x86_64`:

```sh
pkg install ripgrep zsh neovim
```

Every package is a **static** x86-64 build, so it runs on any Flint system with nothing else
installed. `x86_64/INDEX` lists each package with its size and SHA-256, and `x86_64/INDEX.sig`
is its Ed25519 signature. pkg installs nothing unless that signature matches a key in
`/etc/flint/keys/`.

Since 2026-12-31 the repository is signed with a new key,
`ed25519 88516079f4751d4dc8ac4c57934710b2c97f0a96c9c2bb3a6f6238a3d9763392 flint` (the earlier
keys, `2f20b14a…` and `f2d81aa1…`, were lost). Systems from older images reject the new
signature: put that line in `/etc/flint/keys/flint.pub`, or use an image built from flint-linux
after that date.

## How packages get here

- **Recipes** in `ports/NAME/`, for programs that need care of their own.
- **One line each** in [`ports/programs`](ports/programs), for more than 650 Rust and Go programs.

GitHub builds all of them from their own source code (the *Programs* workflow), and each program has to
start before it counts. The *Publish* workflow then signs the package list, installs the new programs
together the way Flint does, and only then puts them online. See [`ports/README.md`](ports/README.md).

## Packages

The most useful ones; `pkg search WORD` finds the rest.


**Shells and terminal**

| Package | Version | |
|---|---|---|
| zsh | 5.9.2 | Z shell, with completion and a default `/etc/zsh/zshrc` |
| bash | 5.3 | GNU Bourne-Again shell |
| tmux | 3.8 | terminal multiplexer |
| fzf | 0.75.0 | fuzzy finder; shell key bindings in `/usr/share/fzf` |
| zoxide | 0.10.0 | smarter `cd` that learns where you go |

**Editors**

| Package | Version | |
|---|---|---|
| neovim | 0.12.4 | Vim-based editor, tree-sitter parsers built in |
| micro | 2.0.15 | modern terminal editor with mouse support |
| nano | 9.3 | simple editor, syntax highlighting on |

**Files and search**

| Package | Version | |
|---|---|---|
| ripgrep | 15.2.0 | `rg`: fast recursive search |
| fd | 10.5.2 | fast, friendly `find` |
| bat | 0.26.1 | `cat` with syntax highlighting |
| eza | 0.23.5 | modern `ls` |
| tree | 2.3.2 | directory trees |
| dust | 1.2.7 | what takes the disk space |
| ncdu | 1.22 | disk usage browser |
| sd | 1.0.0 | find and replace |
| jq | 1.8.2 | JSON processor |

**System**

| Package | Version | |
|---|---|---|
| htop | 3.5.3 | process viewer |
| btop | 1.4.7 | resource monitor |
| procs | 0.14.12 | modern `ps` |
| strace | 7.2 | trace system calls |
| fastfetch | 2.71.0 | system information, with the Flint logo |
| mandoc | 1.14.6 | `man`, `apropos`, `whatis`: manual pages |
| brightnessctl | 0.5.1 | screen backlight, without root (the `video` group) |

**Network**

| Package | Version | |
|---|---|---|
| openssh | 10.5p1 | `ssh`, `scp`, `sftp`, `ssh-keygen`, `ssh-agent` |
| rsync | 3.5.2 | incremental file copying, locally and over ssh |
| curl | 8.23.0 | transfers over HTTP(S) and more |
| wget | 1.25.0 | downloads over HTTP(S) (TLS by OpenSSL) |
| git | 2.55.0 | version control |
| ca-certificates | 20260816 | Mozilla's CA list, for curl, wget and git |

**Archives and compression**

| Package | Version | |
|---|---|---|
| libarchive | 3.8.11-1 | `bsdtar` (tar, zip, 7z, iso…), `bsdunzip`, `bsdcpio`, `bsdcat` |
| zip | 3.0-16 | `zip`, `zipcloak`, `zipnote`, `zipsplit` (Info-ZIP, Debian's patches) |
| unzip | 6.0-31 | `unzip`, `zipinfo`, `funzip` (Info-ZIP, Debian's patches) |
| 7zip | 26.06 | `7z` / `7zz`: 7-Zip, every format but RAR (replaces p7zip) |
| zstd | 1.5.7 | Zstandard |
| xz | 5.8.4 | XZ / LZMA |

**Desktop (X11)**

| Package | Version | |
|---|---|---|
| xorg | 21.1.26.6 | X server with built-in modesetting and libinput drivers; `startx`, keyboard layouts |
| dwm | 6.8 | dwm as suckless ships it (`config-of: dwm`) |
| dwm-1 | 6.8-2 | configuration 1 of dwm: gaps, Super keys, gold on black, status bar |
| st | 0.9.3 | st as suckless ships it (`config-of: st`) |
| st-1 | 0.9.3 | configuration 1 of st: scrollback, JetBrains Mono and Flint's colors |
| dmenu | 5.4 | menu and program launcher |
| fonts-jetbrains-mono | 2.304 | JetBrains Mono |

**Programs built for glibc** (need Flint 1.1, which brings flint-glibc)

| Package | Version | |
|---|---|---|
| firefox | 136.0 | Firefox, Ubuntu's build (with its parts `firefox-part1`, `firefox-part2`) |
| gtk3-runtime | 3.24.41 | GTK 3 and the libraries it needs, from Ubuntu 24.04 |
| mesa-gl | 25.2.8 | Mesa's OpenGL and Vulkan: AMD, Intel and NVIDIA (nouveau) GPUs, llvmpipe without one |
| xorg-gl | 21.1.12 | Ubuntu's X server, for GLX and GPU acceleration (startx uses it once installed) |
| openjdk-21 | 21.0.13 | OpenJDK 21 Java runtime |
| prismlauncher | 11.1.1 | Prism Launcher for Minecraft |

```sh
pkg install firefox              # with dwm-1: Super+w, or `firefox`
pkg install prismlauncher xorg-gl   # Minecraft; restart X afterwards so it runs with OpenGL
```

This Firefox is Ubuntu 20.04's last .deb build (later Ubuntu releases ship Firefox as a snap),
so it gets no more security updates; it is the first step toward a Firefox kept current.
With `xorg-gl` installed, OpenGL programs (Minecraft) use the GPU through Mesa when the
kernel has a driver for it, and llvmpipe on the CPU otherwise.

```sh
pkg config install dwm-1        # dwm, configuration 1; pulls in xorg, dmenu and the font
pkg config install st-1         # st, configuration 1
startx                          # on a console (tty1, ...); Super+/ lists the keys
pkg config dwm                  # dwm's configurations; plain dwm: pkg config install dwm
```

X runs as the user who starts it: that user must be in the `video` and `input` groups
(the `flint` user is, on images built after this change). On an older install, add these two lines to
`/etc/group` as root and reboot:

```
video:x:44:flint
input:x:105:flint
```

Rendering is done by the CPU (no OpenGL yet): fine for a tiling desktop, terminals and
browsing, not for games.

**Development**

| Package | Version | |
|---|---|---|
| make | 4.4.1 | GNU make |
| lua | 5.4.9 | Lua interpreter and compiler |
| hyperfine | 2.0.0 | command-line benchmarking |
| tokei | 15.0.0 | count lines of code |

Kernels (`pkg kernels install zen|lts|upstream`) and the base system (`flint-update`) come
from this repository too, once they are published here.

## Building and publishing

The recipes are in [`ports/`](ports/README.md). To add or update a package:

```sh
ports/NAME/build.sh /tmp/NAME           # build it
pkg build /tmp/NAME x86_64/              # -> x86_64/NAME-VERSION.fpk
pkg index x86_64/                        # update INDEX
pkg sign x86_64/ ~/flint-keys/flint.key  # sign it (after every index)
git add -A && git commit && git push
```

dwm and st are configured by recompiling, so each configuration is a package of its own, built
from `ports/dwm/configs/N` (or `ports/st/configs/N`): `ports/dwm/build.sh /tmp/dwm-1 1`.
Add the next number there to publish another configuration; `pkg config install dwm-N` swaps it in.

Kernel packages need a built flint-linux checkout:

```sh
FLINT=../flint-linux ports/kernels/build.sh zen /tmp/zen && pkg build /tmp/zen x86_64/
```

Each program's license is installed with it, in `/usr/share/licenses/NAME/`.
