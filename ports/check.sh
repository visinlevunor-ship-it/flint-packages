#!/bin/sh
# Do the programs of a staged package start? Usage: ports/check.sh OUTDIR
# Each one has to answer --version, --help or the like, with nothing but itself to run on.
dir=$(cd "${1:?usage: check.sh OUTDIR}" && pwd)
home=$(mktemp -d)
bad=0
for f in "$dir"/files/usr/bin/*; do
    n=${f##*/}
    said=
    for a in --version --help version help -h -V; do
        if out=$(cd "$home" && env -i HOME="$home" PATH=/nowhere TERM=xterm timeout 15 "$f" $a </dev/null 2>&1) && [ -n "$out" ]; then
            said=$(echo "$out" | sed '/^ *$/d' | head -n 1)
            break
        fi
    done
    if [ -n "$said" ]; then echo "  $n $a: $said"; else echo "  $n does not start: $(echo "$out" | tail -n 2)"; bad=1; fi
done
rm -rf "$home"
exit $bad
