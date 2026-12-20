#!/usr/bin/env python3
"""Unpack GlobalPoint's game files (.partNofM.obb) without changing them.

usage: unpack-obb.py <folder with the .obb parts> <game storage "Local Store" folder> [--check]
Every file's checksum is verified while it is unpacked. Files already there with
the right size are skipped, so an interrupted run can be started again.
--check only compares the list and sizes of what is on disk.
"""
import bisect, glob, io, os, re, sys, time, zipfile

INDEX = "starpoint-obb-index.txt"


class Parts(io.RawIOBase):
    """The parts, read as one file."""
    def __init__(self, names):
        self.files = [open(n, "rb") for n in names]
        self.starts, at = [], 0
        for n in names:
            self.starts.append(at)
            at += os.path.getsize(n)
        self.size, self.pos = at, 0

    def readable(self): return True
    def seekable(self): return True
    def tell(self): return self.pos

    def seek(self, off, whence=0):
        self.pos = off + (0, self.pos, self.size)[whence]
        return self.pos

    def readinto(self, b):
        if self.pos >= self.size: return 0
        i = bisect.bisect_right(self.starts, self.pos) - 1
        f = self.files[i]
        f.seek(self.pos - self.starts[i])
        n = f.readinto(b)
        self.pos += n
        return n


def main():
    src, store = sys.argv[1], sys.argv[2]
    check = "--check" in sys.argv
    names = glob.glob(os.path.join(glob.escape(src), "*.obb"))
    part = {int(re.search(r"part(\d+)of(\d+)", n).group(1)): n for n in names}
    total = int(re.search(r"part\d+of(\d+)", names[0]).group(1))
    if sorted(part) != list(range(1, total + 1)):
        raise SystemExit("parts missing: have %s of %d" % (sorted(part), total))
    raw = Parts([part[i] for i in range(1, total + 1)])
    z = zipfile.ZipFile(io.BufferedReader(raw, 1 << 20))
    head = z.read(INDEX).split(b"\n", 1)[0].decode().split()
    if [int(x) for x in head[5:5 + total]] != [os.path.getsize(part[i]) for i in range(1, total + 1)]:
        raise SystemExit("part sizes do not match the index")
    dest = os.path.realpath(os.path.join(store, "asset", "asset_download", "dummy"))
    items = [i for i in z.infolist() if i.filename != INDEX and not i.is_dir()]
    # info.json last: it tells the game that the files are complete.
    items.sort(key=lambda i: (i.filename == "info.json", i.header_offset))
    print("%d files, %.2f GB -> %s" % (len(items), sum(i.file_size for i in items) / 1e9, dest), flush=True)
    made, bad, done, skipped, size, t = set(), 0, 0, 0, 0, time.time()
    for n, i in enumerate(items, 1):
        path = os.path.realpath(os.path.join(dest, i.filename)) if ".." in i.filename else os.path.join(dest, *i.filename.split("/"))
        if not path.startswith(dest + os.sep):
            raise SystemExit("unsafe path: " + i.filename)
        have = os.path.getsize(path) if os.path.isfile(path) else -1
        if have == i.file_size:
            skipped += 1
        elif check:
            bad += 1
        else:
            d = os.path.dirname(path)
            if d not in made:
                os.makedirs(d, exist_ok=True)
                made.add(d)
            data = z.read(i)  # raises on a bad checksum
            with open(path + ".part", "wb") as f:
                f.write(data)
            os.replace(path + ".part", path)
            done += 1
        size += i.file_size
        if n % 5000 == 0 and not check:
            print("%d / %d, %.2f GB, %ds" % (n, len(items), size / 1e9, time.time() - t), flush=True)
    print("DONE unpacked=%d already_there=%d missing_or_wrong_size=%d in %ds" % (done, skipped, bad, time.time() - t))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
