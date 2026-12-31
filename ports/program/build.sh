#!/bin/sh
# One of the programs in ports/programs (static Rust and Go builds that need no recipe of their own).
# Usage: ports/program/build.sh NAME OUTDIR. Needs cargo or go, and git.
name=${1:?usage: build.sh NAME OUTDIR}
. "$(dirname "$0")/../common.sh"
line=$(awk -v n="$name" '($1 == "rust" || $1 == "go") && $2 == n' "$PORTS/programs")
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
    src="$WORK/src/$name"
    git_clone "$repo" "$tag" "$commit" "$src"
    say "$name $version"
    mkdir -p "$STAGE/usr/bin" "$STAGE/usr/share/licenses/$name"
    # Most programs keep their version in one of these variables.
    mod=$(sed -n 's/^module //p' "$src/go.mod")
    ld=""
    for v in main.version main.Version main.buildVersion "$mod/version.Version" "$mod/internal/version.Version" "$mod/cmd.version" "$mod/cmd.Version" "$mod/build.Version" "$mod/internal/build.Version"; do
        ld="$ld -X $v=$version"
    done
    for p in $(echo "$packages" | tr ',' ' '); do
        case $p in
            *=*) prog=${p#*=} p=${p%%=*} ;;
            .) prog=$name ;;
            *) prog=${p##*/} ;;
        esac
        # In some programs one of those names is not a text: then it goes without.
        (go_program "$src" "$p" "$STAGE/usr/bin/$prog" "$ld") || go_program "$src" "$p" "$STAGE/usr/bin/$prog"
    done
    for f in "$src"/LICENSE* "$src"/LICENCE* "$src"/COPYING* "$src"/NOTICE*; do
        [ -f "$f" ] && cp "$f" "$STAGE/usr/share/licenses/$name/"
    done
fi
ls "$STAGE/usr/share/licenses/$name/"* >/dev/null 2>&1 || die "$name has no license file"
ports_package "$version" "$desc"
