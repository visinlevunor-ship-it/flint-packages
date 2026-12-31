#!/usr/bin/env python3
"""Put new packages into the repository directory: merge.py NEW_DIR REPOSITORY_DIR

An older version of the same package goes. The name is what stands in front of the last "-" that a digit
follows, and pkg itself says so in the package's control file, which is what counts here.
"""
import gzip, os, shutil, sys, tarfile

new, repo = sys.argv[1:]


def name(path):
    with open(path, "rb") as f:
        packed = f.read(2) == b"\x1f\x8b"
    with (gzip.open(path) if packed else open(path, "rb")) as f, tarfile.open(fileobj=f, mode="r|") as t:
        first = next(iter(t))
        for line in t.extractfile(first).read().decode().splitlines():
            if line.startswith("name: "):
                return line[6:].strip()
    raise SystemExit(f"{path}: no name")


have = {}
for f in os.listdir(repo):
    if f.endswith(".fpk"):
        have.setdefault(name(os.path.join(repo, f)), []).append(f)
for f in sorted(os.listdir(new)):
    if not f.endswith(".fpk"):
        continue
    n = name(os.path.join(new, f))
    if have.get(n) == [f]:
        continue
    for old in have.get(n, []):
        os.remove(os.path.join(repo, old))
        print(f"{old} -> {f}")
    if n not in have:
        print(f"new: {f}")
    have[n] = [f]
    shutil.copy(os.path.join(new, f), os.path.join(repo, f))
