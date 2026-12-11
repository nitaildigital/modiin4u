#!/usr/bin/env python3
"""Measures every article's main picture, and enlarges those a little short of
1200 px, for Google Discover (the client's Discover & AI tasks, 10 Dec).

Discover shows a story large only with a picture at least 1200 px wide, and
the site prints each picture's size in its share tags and its feed from the
`image_sizes` table (migration 00091). The panel records the size of every
picture saved from now on; this measures the ones already there.

1. **Measure** (always). Each published article's `featured_image` and
   `og_image`, once per address: only the start of the file is read (the
   size is in its header), one at a time with a pause, so storage is asked
   gently. Measurements are kept in a cache file beside this one, so a run
   after the first reads only what is new. Supabase's image resizing is never
   used: each original is an ordinary download.

2. **Record** (`--apply`). The sizes are upserted into `image_sizes`. Nothing
   on `articles` changes: writing there would move every story's "updated"
   date.

3. **Enlarge** (`--enlarge`, with `--apply`). A picture in our storage at
   least 800 px wide but under 1200 is scaled up to 1200 wide, keeping its
   shape, and written back over the same file, so no article changes and its
   address stays the same. The original is first copied to
   `articles/originals/<its path>`; `--restore` puts every original back.
   Narrower pictures are only listed: enlarged that far they look soft, and
   are worth replacing with a larger photo. `--small` enlarges them too (the
   client's developer asked for it, 11 Dec, rather than wait for new photos).

    python3 tool/article_image_sizes.py                      # measure, report
    python3 tool/article_image_sizes.py --apply              # + record sizes
    python3 tool/article_image_sizes.py --apply --enlarge    # + enlarge 800–1199
    python3 tool/article_image_sizes.py --apply --enlarge --small   # + under 800
    python3 tool/article_image_sizes.py --apply --restore    # put originals back

Reads SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY from .env.local (never
printed). Needs Pillow.
"""

import io
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

from PIL import Image, ImageFile, ImageOps

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "article_image_sizes.cache.json")
BUCKET = "media"
TARGET = 1200
ENLARGE_FROM = 800
BACKUP_PREFIX = "articles/originals/"
PAUSE = 0.25


def env(name):
    with open(os.path.join(ROOT, ".env.local"), encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line.startswith(name + "="):
                return line.split("=", 1)[1].strip().strip('"').strip("'")
    sys.exit(f"{name} is not in .env.local")


URL = env("SUPABASE_URL").rstrip("/")
KEY = env("SUPABASE_SERVICE_ROLE_KEY")
REST = {"apikey": KEY, "Authorization": f"Bearer {KEY}"}
PUBLIC = f"{URL}/storage/v1/object/public/{BUCKET}/"
UA = {"User-Agent": "modiin4u-image-sizes"}


def rest_get(path):
    req = urllib.request.Request(f"{URL}/rest/v1/{path}", headers=REST)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read())


def articles():
    """Every published article's two pictures, a thousand rows at a time."""
    out, start = [], 0
    while True:
        req = urllib.request.Request(
            f"{URL}/rest/v1/articles?select=slug,featured_image,og_image&status=eq.published&order=id",
            headers={**REST, "Range-Unit": "items", "Range": f"{start}-{start + 999}"},
        )
        with urllib.request.urlopen(req, timeout=60) as r:
            rows = json.loads(r.read())
        out += rows
        if len(rows) < 1000:
            return out
        start += 1000


def ascii_url(url):
    """The address as a request needs it: a Hebrew file name (the old
    WordPress uploads) percent-encoded, what is already encoded left alone."""
    return urllib.parse.quote(url, safe=":/?&=%#+,;@")


def measure(url):
    """(width, height) from the start of the file, else from all of it; None
    when it cannot be read as a picture."""
    url = ascii_url(url)
    parser = ImageFile.Parser()
    req = urllib.request.Request(url, headers={**UA, "Range": "bytes=0-262143"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            while True:
                chunk = r.read(16384)
                if not chunk:
                    break
                parser.feed(chunk)
                if parser.image:
                    return parser.image.size
    except (urllib.error.URLError, OSError, ValueError):
        return None
    # The header was further in (a photo with a large EXIF block): the whole file.
    try:
        with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=120) as r:
            return Image.open(io.BytesIO(r.read())).size
    except Exception:
        return None


def storage_path(url):
    """The file's path in our bucket, or None for a picture elsewhere."""
    if not url or not url.startswith(PUBLIC):
        return None
    return urllib.parse.unquote(url[len(PUBLIC):].split("?")[0])


def download(path):
    req = urllib.request.Request(PUBLIC + urllib.parse.quote(path), headers=UA)
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read(), r.headers.get("Content-Type", "image/jpeg")


def upload(path, data, content_type, overwrite):
    req = urllib.request.Request(
        f"{URL}/storage/v1/object/{BUCKET}/{urllib.parse.quote(path)}",
        data=data,
        method="PUT" if overwrite else "POST",
        headers={**REST, "Content-Type": content_type, "x-upsert": "true" if overwrite else "false",
                 "cache-control": "3600"},
    )
    with urllib.request.urlopen(req, timeout=120) as r:
        r.read()


def exists(path):
    req = urllib.request.Request(PUBLIC + urllib.parse.quote(path), headers=UA, method="HEAD")
    try:
        with urllib.request.urlopen(req, timeout=30):
            return True
    except urllib.error.HTTPError as e:
        if e.code in (400, 404):
            return False
        raise


def record(sizes):
    """Upserts {url: (w, h)} into image_sizes, a hundred at a time."""
    rows = [{"url": u, "width": w, "height": h} for u, (w, h) in sizes.items()]
    for i in range(0, len(rows), 100):
        req = urllib.request.Request(
            f"{URL}/rest/v1/image_sizes?on_conflict=url",
            data=json.dumps(rows[i:i + 100]).encode(),
            method="POST",
            headers={**REST, "Content-Type": "application/json",
                     "Prefer": "resolution=merge-duplicates,return=minimal"},
        )
        with urllib.request.urlopen(req, timeout=60) as r:
            r.read()


def enlarge(path):
    """Backs the original up, scales it to TARGET wide and writes it back over
    the same file. Returns the new size, or None when it is left alone."""
    data, ctype = download(path)
    img = Image.open(io.BytesIO(data))
    if getattr(img, "is_animated", False):
        return None
    fmt = (img.format or "JPEG").upper()
    icc = img.info.get("icc_profile")
    # Upright first: a phone photo is stored on its side with an EXIF tag that
    # turns it, and the tag does not survive the re-save. The width a reader
    # sees is the one after turning.
    img = ImageOps.exif_transpose(img)
    w, h = img.size
    if w >= TARGET:
        return None
    backup = BACKUP_PREFIX + path
    if not exists(backup):
        upload(backup, data, ctype, overwrite=False)
    new = (TARGET, round(h * TARGET / w))
    if img.mode not in ("RGB", "RGBA", "L"):
        img = img.convert("RGBA" if "A" in img.mode else "RGB")
    out = io.BytesIO()
    big = img.resize(new, Image.LANCZOS)
    extra = {"icc_profile": icc} if icc else {}
    if fmt == "PNG":
        big.save(out, "PNG", optimize=True, **extra)
        ctype = "image/png"
    elif fmt == "WEBP":
        big.save(out, "WEBP", quality=90, **extra)
        ctype = "image/webp"
    else:
        (big.convert("RGB") if big.mode != "RGB" else big).save(out, "JPEG", quality=90, optimize=True, progressive=True, **extra)
        ctype = "image/jpeg"
    upload(path, out.getvalue(), ctype, overwrite=True)
    return new


def restore():
    """Every backed-up original over its enlarged copy, with its size."""
    # The listing is per folder; walk them.
    todo, files = [BACKUP_PREFIX.rstrip("/")], []
    while todo:
        prefix = todo.pop()
        req = urllib.request.Request(
            f"{URL}/storage/v1/object/list/{BUCKET}",
            data=json.dumps({"prefix": prefix, "limit": 1000, "offset": 0}).encode(),
            method="POST", headers={**REST, "Content-Type": "application/json"},
        )
        with urllib.request.urlopen(req, timeout=60) as r:
            for item in json.loads(r.read()):
                full = f"{prefix}/{item['name']}"
                (files if item.get("id") else todo).append(full)
    sizes = {}
    for backup in files:
        path = backup[len(BACKUP_PREFIX):]
        data, ctype = download(backup)
        upload(path, data, ctype, overwrite=True)
        sizes[PUBLIC + urllib.parse.quote(path)] = Image.open(io.BytesIO(data)).size
        print(f"  restored {path}")
        time.sleep(PAUSE)
    record(sizes)
    print(f"{len(files)} originals put back.")


def main():
    apply = "--apply" in sys.argv
    if "--restore" in sys.argv:
        if not apply:
            sys.exit("--restore writes to storage: add --apply.")
        restore()
        return

    cache = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
    rows = articles()
    urls = sorted({u for a in rows for u in (a["featured_image"], a["og_image"]) if u})
    todo = [u for u in urls if u not in cache]
    print(f"{len(rows)} published articles, {len(urls)} pictures, {len(todo)} to measure.")
    for i, u in enumerate(todo, 1):
        size = measure(u)
        cache[u] = list(size) if size else None
        if i % 25 == 0:
            print(f"  {i}/{len(todo)}")
            json.dump(cache, open(CACHE, "w"))
        time.sleep(PAUSE)
    json.dump(cache, open(CACHE, "w"))

    main_pics = {a["slug"]: a["featured_image"] for a in rows if a["featured_image"]}
    wide = [s for s, u in main_pics.items() if cache.get(u) and cache[u][0] >= TARGET]
    near = [s for s, u in main_pics.items() if cache.get(u) and ENLARGE_FROM <= cache[u][0] < TARGET]
    small = [s for s, u in main_pics.items() if cache.get(u) and cache[u][0] < ENLARGE_FROM]
    unknown = [s for s, u in main_pics.items() if not cache.get(u)]
    print(f"Main pictures: {len(wide)} at {TARGET}px or wider, {len(near)} between {ENLARGE_FROM} and {TARGET - 1}, "
          f"{len(small)} under {ENLARGE_FROM}, {len(unknown)} unreadable; "
          f"{len(rows) - len(main_pics)} articles have none.")
    for label, slugs in (("Under 800px (worth replacing)", small), ("Unreadable", unknown)):
        if slugs:
            print(f"{label}:")
            for s in sorted(slugs):
                print(f"  /news/{s}/  {cache.get(main_pics[s])}")

    if not apply:
        print("Dry run: nothing written. --apply records the sizes.")
        return

    record({u: tuple(s) for u, s in cache.items() if s})
    print(f"Recorded {sum(1 for s in cache.values() if s)} sizes in image_sizes.")

    if "--enlarge" not in sys.argv:
        return
    done, seen, failed = 0, set(), []
    for slug in sorted(near + (small if "--small" in sys.argv else [])):
        url = main_pics[slug]
        # A picture two articles share is enlarged once.
        if url in seen:
            continue
        seen.add(url)
        path = storage_path(url)
        if not path:
            print(f"  skipped /news/{slug}/: not in our storage")
            continue
        try:
            new = enlarge(path)
        except Exception as e:  # one bad file does not stop the rest
            failed.append(slug)
            print(f"  FAILED /news/{slug}/: {type(e).__name__}: {e}")
            continue
        if not new:
            print(f"  left /news/{slug}/: animated, or wide enough once turned upright")
            continue
        cache[url] = list(new)
        record({url: new})
        done += 1
        print(f"  enlarged /news/{slug}/ to {new[0]}x{new[1]}")
        time.sleep(PAUSE)
    if failed:
        print(f"{len(failed)} failed: {', '.join(failed)}")
    json.dump(cache, open(CACHE, "w"))
    print(f"Enlarged {done}; originals kept under {BACKUP_PREFIX}.")


if __name__ == "__main__":
    main()
