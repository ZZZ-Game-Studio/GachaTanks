from __future__ import annotations

import argparse
import base64
import binascii
import json
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent.parent
CATALOG = json.loads((HERE / "references/catalog.json").read_text(encoding="utf-8"))
FORMAT = CATALOG["format"]
TYPES, FIELDS = CATALOG["types"], CATALOG["fields"]
LIMITS = CATALOG["limits"]
REF = re.compile(r"@[A-Za-z_][A-Za-z0-9_]{0,10}")
BY_KEY = {kind: {f[0]: f for f in fields} for kind, fields in FIELDS.items()}


class Invalid(ValueError):
    pass


def require(condition, hint):
    if not condition:
        raise Invalid(hint)


def read_file(path, limit):
    path = Path(path)
    require(path.is_file(), f"{path} is not a file")
    with path.open("rb") as opened:
        value = opened.read(limit + 1)
    require(0 < len(value) <= limit, f"{path} must be 1..{limit} bytes")
    return value


def pairs(items):
    obj = dict(items)
    require(len(obj) == len(items), "duplicate JSON key")
    return obj


def reject_constant(value):
    raise Invalid(f"invalid JSON number {value}")


def read_json(path):
    raw = read_file(path, LIMITS["file_bytes"])
    return json.loads(raw.decode("utf-8-sig"), object_pairs_hook=pairs, parse_constant=reject_constant)


def u16(b, pos, order="little"):
    require(0 <= pos <= len(b) - 2, "incomplete image dimensions")
    return int.from_bytes(b[pos:pos+2], order)


def gif_shape(b):
    w, h = u16(b, 6), u16(b, 8)
    require(0 < min(w, h) and max(w, h) <= LIMITS["gif_side"], "GIF sides must be 1..512")
    require(len(b) >= 14, "GIF has no screen descriptor")

    def table(flag):
        return (6 << (flag & 7)) if flag & 128 else 0

    p, frames = 13 + table(b[10]), 0
    while p < len(b):
        block, p = b[p], p + 1
        if block == 59:
            require(frames, "empty GIF")
            return w, h, frames
        if block == 33:
            require(p < len(b) and b[p] != 1, "unsupported GIF text extension")
            p += 1
        elif block == 44:
            require(p + 9 < len(b), "missing GIF frame descriptor")
            x, y, width, height = (u16(b, p + k) for k in (0, 2, 4, 6))
            require(width and height and x+width <= w and y+height <= h, "GIF frame leaves canvas")
            p += 9 + table(b[p+8])
            require(p < len(b) and 2 <= b[p] <= 8, "invalid GIF LZW size")
            p += 1
            frames += 1
            require(frames <= LIMITS["gif_frames"] and frames*w*h <= LIMITS["gif_pixels"],
                    "GIF too large, try 128×128 and at most 48 frames")
        else:
            raise Invalid("unrecognised GIF block")
        while p < len(b) and b[p]:
            p += 1 + b[p]
        require(p < len(b), "truncated GIF data")
        p += 1
    raise Invalid("missing GIF trailer")


def jpeg_shape(b):
    p = 2
    while p+4 <= len(b) and b[p] == 255:
        while p < len(b) and b[p] == 255:
            p += 1
        require(p+3 <= len(b), "incomplete JPEG marker")
        marker, p = b[p], p+1
        n = u16(b, p, "big")
        require(n >= 2 and p+n <= len(b), "truncated JPEG segment")
        if marker in (192, 193, 194) and n >= 8:
            return u16(b, p+5, "big"), u16(b, p+3, "big"), 1
        if marker in (217, 218):
            break
        p += n
    raise Invalid("unsupported JPEG")


def webp_shape(b):
    require(int.from_bytes(b[4:8], "little")+8 == len(b), "truncated WebP")
    p, canvas = 12, None
    while p+8 <= len(b):
        tag, n = b[p:p+4], int.from_bytes(b[p+4:p+8], "little")
        p += 8
        require(p+n <= len(b), "truncated WebP data")
        if tag == b"VP8X" and n == 10:
            require(not b[p] & 2, "animated WebP unsupported, use GIF")
            canvas = (int.from_bytes(b[p+4:p+7], "little")+1, int.from_bytes(b[p+7:p+10], "little")+1)
        elif tag == b"VP8L" and n >= 5 and b[p] == 47:
            bits = int.from_bytes(b[p+1:p+5], "little")
            size = 1+(bits & 16383), 1+((bits >> 14) & 16383)
            require(canvas in (None, size), "WebP canvas mismatch")
            return *size, 1
        elif tag == b"VP8 " and n >= 10:
            size = u16(b, p+6) & 16383, u16(b, p+8) & 16383
            require(canvas in (None, size), "WebP canvas mismatch")
            return *size, 1
        p += n + (n & 1)
    raise Invalid("unsupported WebP")


def image_shape(value):
    require(isinstance(value, str) and 0 < len(value) <= 1398104 and len(value) % 4 == 0,
            "embed the image using build --asset @id.body=FILE, no URLs or local paths")
    try:
        data = base64.b64decode(value, validate=True)
    except (ValueError, binascii.Error) as exc:
        raise Invalid("invalid image base64") from exc
    require(14 <= len(data) <= LIMITS["image_bytes"], "image must be at most 1 MiB")
    if data.startswith((b"GIF87a", b"GIF89a")):
        return gif_shape(data)
    if data[:16].hex() == "89504e470d0a1a0a0000000d49484452" and len(data) >= 45:
        w, h, n = int.from_bytes(data[16:20], "big"), int.from_bytes(data[20:24], "big"), 1
        pos = 33
        while pos+12 <= len(data):
            tag = data[pos+4:pos+8]
            require(tag != b"acTL", "APNG unsupported, use GIF")
            if tag == b"IDAT":
                break
            pos += 12 + int.from_bytes(data[pos:pos+4], "big")
    elif data.startswith(bytes([255, 216])):
        w, h, n = jpeg_shape(data)
    elif data.startswith(b"RIFF") and data[8:12] == b"WEBP":
        w, h, n = webp_shape(data)
    else:
        raise Invalid("expected PNG, JPEG, static WebP or GIF")
    require(0 < min(w,h) and max(w,h) <= LIMITS["side"], "image sides must be 1..1024")
    return w, h, n


def numeric(v, low, high, integral=True):
    return (type(v) in (int, float) and low <= v <= high and math.isfinite(v)
            and (not integral or int(v) == v))


def select(source, which=None, assets=(), exact=True):
    require(isinstance(source, dict) and set(source) == {"format", "root", "items"},
            "expected an object with exactly format, root, items")
    require(source["format"] == FORMAT, f"use format {FORMAT}")
    root, items = which or source["root"], source["items"]
    require(isinstance(items, dict) and 1 <= len(items) <= LIMITS["records"], "need 1..180 items")
    require(isinstance(root, str) and root in items, "root must match an item ID")
    for key, entry in items.items():
        require(isinstance(key, str) and REF.fullmatch(key), f"bad ID {str(key)[:40]}, use @ followed by 1..11 identifier characters")
        require(isinstance(entry, dict) and isinstance(entry.get("kind"), str) and entry["kind"] in TYPES, f"{key} unknown kind")
    items = {key: value.copy() for key, value in items.items()}
    assigned, embedded = set(), 0
    for arg in assets:
        spec, eq, filename = arg.partition("=")
        key, dot, slot = spec.partition(".")
        require(eq and dot and key in items and filename, "expected --asset @id.SLOT=FILE such as @port.backdrop=sky.png")
        field = BY_KEY[items[key]["kind"]].get(slot)
        require(field and field[2] == "image" and spec not in assigned, f"{spec} is not a unique image slot")
        items[key][slot] = base64.b64encode(read_file(filename, LIMITS["image_bytes"])).decode("ascii")
        embedded += len(items[key][slot])
        require(embedded<=LIMITS["file_bytes"], "embedded images exceed 12 MiB")
        assigned.add(spec)
    needed, queue, images = {}, [root], {}
    while queue:
        key = queue.pop()
        if key in needed:
            continue
        record = items[key]
        kind, name = record["kind"], record.get("name")
        require(isinstance(name, str) and 1 <= len(name) <= 20 and name == name.strip() and all(ord(c) >= 32 for c in name),
                f"{key}.name needs 1..20 characters, no outer spaces or newlines")
        fields = BY_KEY[kind]
        unknown = set(record).difference(fields, {"kind","name"})
        require(not unknown, f"{key} unknown fields {sorted(unknown)}")
        needed[key] = record
        for slot, field in fields.items():
            if slot not in record:
                continue
            value, ref, default = record[slot], field[2], field[3]
            context = f"{key}.{slot}"
            if ref == "number":
                require(numeric(value, field[4], field[5], len(field)==6),
                        f"{context} requires {'an integer' if len(field)==6 else 'a number'} in {field[4]}..{field[5]}")
            elif ref == "terrain":
                require(isinstance(value, list) and len(value) in (0, LIMITS["heights"]) and all(numeric(v,264,536) for v in value),
                        f"{context} must be [] or 65 integers from 264 to 536")
            elif ref == "image":
                if value == "":
                    continue
                require(isinstance(value, str), f"{context} should be an image")
                if value not in images:
                    try:
                        images[value] = image_shape(value)
                    except Invalid as exc:
                        raise Invalid(f"{context} {exc}") from exc
                    require(sum(w*h*n for w,h,n in images.values()) <= LIMITS["pixels"], "combined image pixel budget exceeded")
            else:
                multi = isinstance(default, list)
                if multi:
                    require(isinstance(value, list) and len(value) <= field[4], f"{context} needs a list of at most {field[4]}")
                seen = set()
                for token in (value if multi else [value]):
                    require(isinstance(token, str), f"{context} needs a {ref} ID")
                    require(ref in ("stage","enemy") or token not in seen, f"{context} repeats {token}")
                    seen.add(token)
                    if token.startswith("@"):
                        require(token in items and items[token]["kind"] == ref, f"{context} missing {ref} {token}")
                        queue.append(token)
                    else:
                        require(token in CATALOG["choices"].get(ref, {}), f"{context} unknown {ref} {token!r}. Run find {ref}")
        if kind == "stage":
            bosses = sum(items.get(t, {}).get("role", t) == "boss" for t in record.get("enemies", []))
            require(bosses == 0 or (bosses == 1 and record.get("goal", "battle") == "battle"),
                    f"{key} needs at most one boss and goal battle")
    extras = sorted(set(items)-set(needed))
    require(not exact or not extras, f"unreferenced items {extras}. Select an explicit --root per share")
    require(all(s.split('.')[0] in needed for s in assigned), "asset is outside the requested root")
    result = {"format": FORMAT, "root": root, "items": needed}
    require(len(encoded(result))<=LIMITS["file_bytes"], "share exceeds 12 MiB")
    return result


def encoded(data):
    return (json.dumps(data, ensure_ascii=False, allow_nan=False, separators=(",", ":"))+"\n").encode("utf-8")


def write_bytes(raw, output, replace):
    path = Path(output)
    require(replace or not path.exists(), f"{path} exists, choose a new file or add --replace")
    if replace:
        fd, temp = tempfile.mkstemp(dir=path.parent)
        try:
            with os.fdopen(fd, "wb") as f:
                f.write(raw)
            os.replace(temp, path)
        finally:
            Path(temp).unlink(missing_ok=True)
    else:
        with path.open("xb") as f:
            f.write(raw)


def write(data, output, replace):
    raw = encoded(data)
    require(len(raw) <= LIMITS["file_bytes"], "share exceeds 12 MiB")
    path = Path(output)
    write_bytes(raw, path, replace)
    print(f"{path}  {len(raw)} bytes  {len(data['items'])} records  root {data['root']}")


def unpack(share, output):

    draft = select(read_json(share))
    folder = Path(output)
    require(not folder.exists(), "unpack needs a new folder")
    images, mapping = {}, {}
    folder.mkdir()
    try:
        for key, record in draft["items"].items():
            for slot, _, ref, *_ in FIELDS[record["kind"]]:
                if ref != "image" or not record.get(slot):
                    continue
                value = record[slot]
                if value not in images:
                    raw = base64.b64decode(value, validate=True)
                    suffix = ("gif" if raw.startswith(b"GIF") else "png" if raw.startswith(b"\x89PNG")
                              else "webp" if raw.startswith(b"RIFF") else "jpg")
                    filename = f"image-{1 + len(images):03d}.{suffix}"
                    images[value] = filename
                    write_bytes(raw, folder / filename, False)
                mapping[f"{key}.{slot}"] = images[value]
                record[slot] = ""
        for filename, contents in (("source.json", draft), ("assets.json", mapping)):
            data = (json.dumps(contents, ensure_ascii=False, indent=2)+"\n").encode()
            if len(data)>LIMITS["file_bytes"]:
                data = encoded(contents)
            write_bytes(data, folder / filename, False)
    except Exception:

        shutil.rmtree(folder)
        raise
    print(f"{folder}  {len(draft['items'])} records  {len(mapping)} slots  {len(images)} images")


def reattach(source, folder):

    folder = Path(folder)
    index = folder / "assets.json"
    require(not index.is_symlink(), "asset index must be a regular local file")
    mapping = read_json(index)
    require(isinstance(mapping, dict) and len(mapping)<=2*LIMITS["records"], "bad asset index")
    source = select(source)
    total, cache = 0, {}
    for spec, name in mapping.items():
        key, dot, slot = spec.partition(".")
        rec = source["items"].get(key)
        field = BY_KEY[rec["kind"]].get(slot) if rec else None
        require(dot and field and field[2]=="image" and not rec.get(slot), f"invalid or occupied slot {spec}")
        require(isinstance(name,str) and re.fullmatch(r"image-[0-9]{3}\.(png|jpg|gif|webp)",name), "invalid generated asset name")
        file = folder / name
        require(not file.is_symlink(), "image must be a regular local file")
        if name not in cache:
            cache[name] = base64.b64encode(read_file(file,LIMITS["image_bytes"])).decode("ascii")
        total += len(cache[name])
        require(total <= LIMITS["file_bytes"], "embedded images exceed 12 MiB")
        rec[slot] = cache[name]
    return select(source)


def engine(args):
    project = Path(args.project).resolve()
    script = project / "tools/community_kit.gd"
    require(script.is_file() and (project/"project.godot").is_file(), "point --project to the trusted GachaTanks project")
    binary = shutil.which(args.godot)
    require(binary, "Godot not found, supply --godot /path/to/godot")
    cmd = [binary, "--headless", "--fixed-fps", "60", "--path", str(project), "--script", "res://tools/community_kit.gd", "--"]
    want_schema = args.command == "check-schema"
    if args.command=="prepare":
        kind, dot, slot = args.slot.partition(".")
        field = BY_KEY.get(kind,{}).get(slot)
        require(dot and field and field[2]=="image", "use a real slot such as stage.backdrop or pilot.portrait")
        require(args.frame is None or 1<=args.frame<=LIMITS["gif_frames"], "frames start at 1")
        require(1<=args.zoom<=4 and all(0<=p<=1 for p in args.focus), "zoom must be 1..4 and focus coordinates 0..1")
        require(args.fit=="crop" or (args.zoom==1 and tuple(args.focus)==(.5,.5)), "--zoom and --focus require --fit crop")
        src = Path(args.source).resolve()
        require(src.is_file() and src!=Path(args.out).resolve(), "select an existing image and a separate output")
        cmd += ["prepare",str(src),kind,slot,args.fit,str(args.frame or 0),*(str(p) for p in args.focus),str(args.zoom)]
    elif want_schema:
        cmd += ["schema"]
    else:
        cmd += ["verify", *(str(Path(p).resolve()) for p in args.shares)]
    with tempfile.TemporaryDirectory(prefix="gt-creator-") as folder:
        env = os.environ.copy()
        for name in ("HOME","XDG_DATA_HOME","XDG_CACHE_HOME","XDG_CONFIG_HOME","APPDATA","LOCALAPPDATA"):
            env[name] = str(Path(folder) / name)
            Path(env[name]).mkdir()
        run = subprocess.run(cmd, env=env, capture_output=True, encoding="utf-8", errors="replace", timeout=240, cwd=project)
    text = run.stdout+"\n"+run.stderr
    if run.returncode!=0 or "ERROR:" in text or "SCRIPT ERROR" in text:
        details = "\n".join(line for line in text.splitlines() if not line.startswith("GT_IMAGE "))
        raise Invalid("Godot reported a failure. Import the trusted project first if needed.\n"+details[-2500:])
    if args.command=="prepare":
        replies = [json.loads(line[9:]) for line in text.splitlines() if line.startswith("GT_IMAGE ")]
        require(len(replies)==1, "no image response from the editor")
        result = replies[0]
        ext = result["format"].lower()
        require(Path(args.out).suffix.lower() in ({"."+ext,".jpeg"} if ext=="jpg" else {"."+ext}),
                f"use .{ext} for this output")
        dims = image_shape(result["encoded"])
        require(dims==(result["width"],result["height"],result["frames"]), "image metadata mismatch")
        raw = base64.b64decode(result["encoded"],validate=True)
        write_bytes(raw,args.out,args.replace)
        print(f"{args.out}  {result['format']}  {dims[0]}x{dims[1]}  {dims[2]} frames  {len(raw)} bytes")
        return
    if want_schema:
        schemas = [json.loads(line[10:]) for line in text.splitlines() if line.startswith("GT_SCHEMA ")]
        require(schemas == [CATALOG], "catalog drift. Regenerate references/catalog.json from the GT_SCHEMA line")
        print(f"{FORMAT} matches the editor")
        return
    results = [json.loads(line[7:]) for line in text.splitlines() if line.startswith("GT_KIT ")]
    require(len(results) == len(args.shares), "missing engine responses")
    for result in results:
        require(result.get("roundtrip") and result.get("stages"), "engine validation failed")
        print(f"Godot OK  {result['file']}  {result['records']} records  {len(result['stages'])} battle scenes")


def main(argv=None):
    parser = argparse.ArgumentParser(description="Build and check Gacha Tanks community packs.")
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("types")
    split = sub.add_parser("unpack", help="extract a validated share into a new editable directory")
    split.add_argument("share")
    split.add_argument("-o","--out",required=True)
    fields = sub.add_parser("fields")
    fields.add_argument("kind", choices=TYPES)
    finder = sub.add_parser("find")
    finder.add_argument("list", choices=CATALOG["choices"])
    finder.add_argument("text", nargs="?", default="")
    for action in ("new","build"):
        task = sub.add_parser(action)
        if action == "new":
            task.add_argument("kind", choices=TYPES)
            task.add_argument("name")
        else:
            task.add_argument("source")
            task.add_argument("--root", help="export just this item and its dependencies")
            task.add_argument("--media", metavar="FOLDER", help="reattach the images saved by unpack")
            task.add_argument("--asset", action="append", default=[], metavar="@id.body=FILE")
        task.add_argument("-o","--out", required=True)
        task.add_argument("--replace", action="store_true", help="allow replacing the named output")
    lint = sub.add_parser("lint")
    lint.add_argument("shares", nargs="+")
    for action in ("engine", "check-schema","prepare"):
        task = sub.add_parser(action)
        task.add_argument("--project", required=True)
        task.add_argument("--godot", default="godot")
        if action == "engine":
            task.add_argument("shares", nargs="+")
        elif action=="prepare":
            task.add_argument("source")
            task.add_argument("--slot",required=True,metavar="KIND.SLOT")
            task.add_argument("--fit",choices=("keep","crop","pad"),default="keep",
                              help="keep original dimensions, crop all GIF frames or pad a still")
            task.add_argument("--frame",type=int,help="extract a single GIF frame, starting at 1")
            task.add_argument("--focus",type=float,nargs=2,default=(.5,.5),metavar=("X","Y"))
            task.add_argument("--zoom",type=float,default=1.)
            task.add_argument("-o","--out",required=True)
            task.add_argument("--replace",action="store_true")
    args = parser.parse_args(argv)
    if args.command == "types":
        for key, label in TYPES.items():
            print(f"{key:<9} {label}  {CATALOG['tips'][key]}")
    elif args.command == "fields":
        print("Always include kind and name. Omitted fields inherit the editor defaults.")
        for key, title, ref, default, *bounds in FIELDS[args.kind]:
            if ref == "number":
                hint = f"{bounds[0]}..{bounds[1]} step {bounds[2] if len(bounds)>2 else 1}"
            elif ref == "terrain":
                hint = "[] or 65 heights in 264..536"
            elif ref == "image":
                hint = "build --asset"
            else:
                hint = f"max {bounds[0]}" if bounds else ""
            print(f"{key:<12} {title}  {ref}  default={json.dumps(default,ensure_ascii=False)}  {hint}")
    elif args.command == "find":
        for key, label in CATALOG["choices"][args.list].items():
            if args.text.casefold() in (key+" "+label).casefold():
                print(key+"\t"+label)
    elif args.command == "new":
        obj = {"format": FORMAT, "root": "@new", "items": {"@new": {"name": args.name, "kind": args.kind}}}
        write(select(obj), args.out, args.replace)
    elif args.command == "build":
        source = read_json(args.source)
        if args.media:
            source = reattach(source, args.media)
        built = select(source, args.root, args.asset, exact=args.root is None)
        write(built, args.out, args.replace)
    elif args.command == "unpack":
        unpack(args.share, args.out)
    elif args.command == "lint":
        for path in args.shares:
            obj = select(read_json(path))
            print(f"Preflight OK  {path}  {len(obj['items'])} records  {obj['root']}")
    else:
        engine(args)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RecursionError, subprocess.TimeoutExpired) as exc:
        print("kit:", exc, file=sys.stderr)
        sys.exit(2)
