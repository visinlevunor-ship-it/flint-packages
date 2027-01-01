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
        # Some answer and still say they failed, or only want to talk to a terminal: they did start.
        if out=$(cd "$home" && timeout 15 env -i HOME="$home" PATH=/nowhere TERM=xterm "$f" $a </dev/null 2>&1) && [ -n "$out" ] \
            || echo "$out" | grep -qE "^$n v?[0-9]+\.[0-9]|not a (TTY|tty|terminal)"; then
            said=$(echo "$out" | sed '/^ *$/d' | head -n 1)
            break
        fi
    done
    # Some stop with an error because they miss git, a terminal or their settings here. They did run, which is
    # what counts, unless it is a crash or a part that was left out.
    if [ -z "$said" ]; then
        out=$(cd "$home" && timeout 15 env -i HOME="$home" PATH=/nowhere TERM=xterm "$f" --help </dev/null 2>&1) || true
        echo "$out" | grep -qiE 'panic|goroutine [0-9]|main\.main|cgo|segmentation|illegal|undefined symbol|core dumped' || said=$(echo "$out" | sed '/^ *$/d' | head -n 1)
    fi
    if [ -n "$said" ]; then echo "  $n $a: $said"; else echo "  $n does not start: $(echo "$out" | tail -n 2)"; bad=1; fi
done
rm -rf "$home"
exit $bad
