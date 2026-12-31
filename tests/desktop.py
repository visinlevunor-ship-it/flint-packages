#!/usr/bin/env python3
"""dwm and st with `pkg config`, on a virtual screen: do the settings show at once, and correctly?

  tests/desktop.py PKG_BINARY PICTURES_DIR

Needs Xvfb and ImageMagick; dwm-1 and st-1 installed in / (their files copied there).
"""
import os, shutil, signal, struct, subprocess, sys, tempfile, time

PKG, OUT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
os.makedirs(OUT, exist_ok=True)
home = tempfile.mkdtemp(prefix="flint-desktop-")
W, H = 1280, 800
env = {"HOME": home, "PATH": "/usr/bin:/bin", "DISPLAY": ":9", "SHELL": "/bin/sh", "TERM": "xterm", "PS1": "root@flint:~# ", "LANG": "C.UTF-8"}
procs, failed = [], []


def start(*args):
    p = subprocess.Popen(args, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    procs.append(p)
    return p


def config(line, good=True):
    r = subprocess.run([PKG, "config", *line.split()], env=env, capture_output=True, text=True, stdin=subprocess.DEVNULL)
    if (r.returncode == 0) != good:
        failed.append(f"pkg config {line}: {r.returncode} {r.stdout} {r.stderr}")
    time.sleep(1.0)
    return r.stdout + r.stderr


def raw(source, *more):
    return subprocess.check_output(["convert", source, *more, "-depth", "8", "rgb:-"])


def shot(name):
    path = f"{OUT}/{name}.png"
    subprocess.check_call(["import", "-window", "root", path], env=env)
    data = raw(path)
    return lambda x, y: tuple(data[(y * W + x) * 3:][:3])


def near(what, got, color, most=6):
    want = tuple(int(color[i:i + 2], 16) for i in (1, 3, 5))
    ok = all(abs(a - b) <= most for a, b in zip(got, want))
    print(("ok   " if ok else "FAIL ") + f"{what}: #{'%02x%02x%02x' % tuple(got)}" + ("" if ok else f", expected {color}"), flush=True)
    if not ok:
        failed.append(what)


def check(what, ok):
    print(("ok   " if ok else "FAIL ") + what, flush=True)
    if not ok:
        failed.append(what)


try:
    start("Xvfb", ":9", "-screen", "0", f"{W}x{H}x24", "-nocursor")
    time.sleep(2)
    dwm = start("dwm")
    time.sleep(1)
    start("flint-status")
    p = shot("0-empty")
    near("the bar, by default", p(700, 3), "#0b0b0c")
    near("the wallpaper, by default", p(640, 400), "#0b0b0c")
    st = [start("st", "-e", "sh", "-c", "printf '\\033[33mflint\\033[0m %s\\n' one two three; exec sleep 1000") for _ in range(1)]
    time.sleep(1.5)
    st.append(start("st", "-e", "sh", "-c", "ls --color /; exec sleep 1000"))
    time.sleep(1.5)
    p = shot("1-default")
    # The newest window is the master, on the left, 10 pixels from the edge, and has the focus.
    near("the focused window's border", p(10, 400), "#ffc94a")
    near("the other window's border", p(W - 11, 400), "#3a3d44")
    near("inside a terminal", p(300, 700), "#0b0b0c")

    config("all install theme ocean")
    p = shot("2-ocean")
    near("ocean: the bar", p(700, 3), "#0b132b")
    near("ocean: inside a terminal", p(300, 700), "#0b132b")
    near("ocean: the other border", p(W - 11, 400), "#1c2541")
    bar = next(y for y in range(5, 60) if p(3, y) != p(3, 4))
    near("ocean: the wallpaper's start", p(3, bar + 1), "#0b132b", 12)
    near("ocean: the wallpaper's end", p(W - 3, H - 3), "#5fa8d3", 12)
    near("ocean: the gradient border at the top left", p(10, bar + 11), "#4cc9f0", 14)
    check("ocean: the gradient border changes along the way", p(10, bar + 11) != p(10, H - 12))

    config("dwm set gaps 40")
    p = shot("3-gaps")
    near("gaps of 40", p(40, 400), "#466ae8", 90)
    near("nothing at 10 any more: wallpaper", p(10, H - 60), "#1b4965", 60)

    config("dwm set color ff5577")
    p = shot("4-color")
    near("one color again", p(40, 400), "#ff5577")
    for theme in ("sunset", "forest", "light", "mono", "flint"):
        config(f"all install theme {theme}")
        p = shot(f"5-{theme}")
        # "flint" in yellow has to be readable on every background: enough of a difference in brightness
        light = lambda c: c[0] * 0.3 + c[1] * 0.59 + c[2] * 0.11
        words = [light(p(x, y)) for x in range(750, 805) for y in range(85, 150)]
        check(f"{theme}: colored text stands out, {max(words) - min(words):.0f}", max(words) - min(words) > 90)

    # Pictures: what pkg reads has to be what ImageMagick reads.
    photo = f"{home}/photo.png"
    subprocess.check_call(["convert", "-size", "900x700", "-seed", "7", "plasma:orange-navy", "-blur", "0x1", photo])
    kinds = {
        "rgb.png": [], "alpha.png": ["-alpha", "off"], "gray.png": ["-colorspace", "Gray"], "palette.png": ["-colors", "200", "-type", "Palette"],
        "two.png": ["-colorspace", "Gray", "-threshold", "50%", "-depth", "1"], "sixteen.png": ["-depth", "16"], "interlaced.png": ["-interlace", "PNG"],
        "odd-interlaced.png": ["-resize", "13x9!", "-interlace", "PNG"], "one.png": ["-resize", "1x1!"],
        "photo.jpg": ["-quality", "88"], "progressive.jpg": ["-quality", "88", "-interlace", "JPEG"], "full.jpg": ["-quality", "95", "-sampling-factor", "4:4:4"],
        "wide.jpg": ["-quality", "80", "-sampling-factor", "4:2:2", "-interlace", "JPEG"], "gray.jpg": ["-colorspace", "Gray", "-quality", "85"],
        "odd.jpg": ["-resize", "123x77!", "-quality", "85"], "restart.jpg": ["-quality", "85", "-define", "jpeg:restart-interval=3"], "low.jpg": ["-quality", "20", "-interlace", "JPEG"],
    }
    for name, how in kinds.items():
        f = f"{home}/{name}"
        subprocess.check_call(["convert", photo, *how, f])
        said = config(f"dwm set wallpaper {f}")
        try:
            data = open(f"{home}/.cache/flint/wallpaper", "rb").read()
            w, h = struct.unpack("<II", data[8:16])
            want = raw(f, "-colorspace", "sRGB", "-type", "TrueColor")
            diff = [abs(a - b) for a, b in zip(data[16:], want)]
            mean = sum(diff) / max(1, len(diff))
            check(f"{name}: {w}x{h}, differs by {mean:.2f} on average, {max(diff)} at most", len(want) == len(data) - 16 and mean < (1.6 if name.endswith("jpg") else 0.6))
        except (OSError, ValueError, struct.error) as e:
            check(f"{name}: {e} {said}", False)
    config(f"dwm set wallpaper {home}/photo.jpg")
    config("dwm set gaps 60")
    shot("6-picture")
    before = open(f"{home}/.config/flint/dwm").read()
    open(f"{home}/broken.png", "wb").write(open(photo, "rb").read()[:3000])
    config(f"dwm set wallpaper {home}/broken.png", good=False)
    check("a damaged picture changes nothing", open(f"{home}/.config/flint/dwm").read() == before)

    subprocess.run([PKG, "config", "dwm", "delete"], env=env, input="Y\nY\n", text=True, check=True, stdout=subprocess.DEVNULL)
    time.sleep(1)
    near("deleted: the default border is back", shot("7-deleted")(10, 400), "#ffc94a")
    for _ in range(30):  # many changes at once
        os.kill(dwm.pid, signal.SIGURG)
        for s in st:
            os.kill(s.pid, signal.SIGURG)
    time.sleep(1)
    check("dwm still runs", dwm.poll() is None)
    check("both terminals still run", all(s.poll() is None for s in st))
finally:
    for p in reversed(procs):
        p.kill()
    shutil.rmtree(home, ignore_errors=True)
if failed:
    print(f"\n{len(failed)} FAILED")
    if os.environ.get("GITHUB_ACTIONS"):
        print("::error title=desktop::" + "%0A".join(f.replace("%", "%25").replace("\n", " ")[:300] for f in failed[:30]))
    sys.exit(1)
print("\nDESKTOP WORKS")
