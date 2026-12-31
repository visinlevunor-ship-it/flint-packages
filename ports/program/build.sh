#!/bin/sh
# One of the programs in ports/programs (static Rust and Go builds that need no recipe of their own).
# Usage: ports/program/build.sh NAME OUTDIR. Needs cargo or go, and git.
name=${1:?usage: build.sh NAME OUTDIR}
. "$(dirname "$0")/../common.sh"
line=$(awk -v n="$name" '($1 == "rust" || $1 == "rust-git" || $1 == "go") && $2 == n' "$PORTS/programs")
[ -n "$line" ] || die "$name is not in ports/programs"
ports_init "$name" "${2:?usage: build.sh NAME OUTDIR}"
desc=${line#* | }
# shellcheck disable=SC2086
set -- ${line%% | *}
kind=$1 version=$3
if [ "$kind" = rust ]; then
    crate=$4
    shift 4
    rust_crate "$crate" "$version" "$@"
else
    repo=$4 tag=$5 commit=$6 packages=$7
    shift 7
    GOTAGS='' generate=
    for o in "$@"; do
        case $o in
            tags=*) GOTAGS=${o#*=} ;;
            generate=*) generate=${o#*=} ;;
            *) die "$name: what is $o?" ;;
        esac
    done
    export GOTAGS
    src="$WORK/src/$name"
    git_clone "$repo" "$tag" "$commit" "$src"
    say "$name $version"
    mkdir -p "$STAGE/usr/bin" "$STAGE/usr/share/licenses/$name"
fi
if [ "$kind" = rust-git ]; then
    rust_git "$src" "$packages"
elif [ "$kind" = go ]; then
    # Files the program makes out of others before it can be compiled, such as its web page
    [ -z "$generate" ] || (cd "$src" && GOPATH="$WORK/gopath" GOCACHE="$WORK/gocache" GOFLAGS=-mod=mod CGO_ENABLED=0 go generate "$generate") >>"$LOG" 2>&1 || die "go generate failed"
    # Most programs keep their version in one of these variables.
    mod=$(sed -n 's/^module //p' "$src/go.mod")
    ld=""
    for v in main.version main.Version main.buildVersion "$mod/version.Version" "$mod/internal/version.Version" "$mod/cmd.version" "$mod/cmd.Version" "$mod/build.Version" "$mod/internal/build.Version"; do
        ld="$ld -X $v=$version"
    done
    ld="$ld -X $mod/lib/build.Version=$tag"
    for p in $(echo "$packages" | tr ',' ' '); do
        case $p in
            *=*) prog=${p#*=} p=${p%%=*} ;;
            .) prog=$name ;;
            *) prog=${p##*/} ;;
        esac
        # In some programs one of those names is not a text: then it goes without.
        (go_program "$src" "$p" "$STAGE/usr/bin/$prog" "$ld") || go_program "$src" "$p" "$STAGE/usr/bin/$prog"
    done
fi
if [ "$kind" != rust ]; then
    for f in "$src"/LICENSE* "$src"/LICENCE* "$src"/COPYING* "$src"/NOTICE*; do
        [ -f "$f" ] && cp "$f" "$STAGE/usr/share/licenses/$name/"
    done
fi
ls "$STAGE/usr/share/licenses/$name/"* >/dev/null 2>&1 || die "$name has no license file"
ports_package "$version" "$desc"
