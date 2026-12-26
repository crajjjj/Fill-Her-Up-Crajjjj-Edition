"""Make the OStim-only plugin out of sr_FillHerUp.esp.

    python tools/make_ostim_plugin.py            writes "OStim only/sr_FillHerUp.esp"
    python tools/make_ostim_plugin.py --check    only says whether that file is up to date

The main plugin has SexLab.esm and SexLabAroused.esm as masters, so the game refuses it
without them. This writes a copy that needs neither. The copy keeps every FormID: saves,
the SEQ file and the plugins of other mods fit both. The two master slots are therefore not
removed but given to HearthFires.esm (every game has it) and OStim.esp (what the copy is for).

What the copy loses, all of it things that only exist with SexLab:
- script properties filled with SexLab's quest, faction and plug keywords. The scripts look
  them up themselves on every load (sr_inflateQuest.FindSexLab)
- in the comments of NPCs, the conditions on SexLab's cum effects. How full she is, which
  each of these lines tests as well, decides alone
- SexLab's sound category on ten sounds, now the game's own voice category

Anything else that reaches into the two masters stops this script. The old copy is deleted
then: Pyro builds the zip whatever this script answers, and a missing file shows where an
outdated one would not.
"""
import pathlib
import struct
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MAIN = ROOT / "sr_FillHerUp.esp"
COPY = ROOT / "OStim only" / "sr_FillHerUp.esp"

GONE = {4: (b"SexLab.esm", b"HearthFires.esm"), 5: (b"SexLabAroused.esm", b"OStim.esp")}
VOICE_CATEGORY = 0x000876BD  # Skyrim.esm AudioCategoryVOCGeneral
HAS_MAGIC_EFFECT = 214
COMPRESSED = 0x00040000

# What is expected to go, counted: a change in the main plugin that touches SexLab has to be
# looked at by a person, not swept along.
EXPECTED = {"properties": 7, "conditions": 107 * 7, "sound categories": 10}


class Refused(Exception):
    pass


def gone(form_id):
    return form_id >> 24 in GONE


def subrecords(data, where):
    at = 0
    while at < len(data):
        kind, size = data[at:at + 4], struct.unpack_from("<H", data, at + 4)[0]
        if kind == b"XXXX":
            raise Refused(f"{where}: an oversized field, which this script does not handle")
        yield kind, data[at + 6:at + 6 + size]
        at += 6 + size


def packed(kind, data):
    return kind + struct.pack("<H", len(data)) + data


class Reader:
    def __init__(self, data):
        self.data, self.at = data, 0

    def take(self, size):
        out = self.data[self.at:self.at + size]
        if len(out) != size:
            raise Refused("a script block ends too early")
        self.at += size
        return out

    def number(self, form):
        return struct.unpack(form, self.take(struct.calcsize(form)))[0]

    def text(self):
        return self.take(self.number("<H")).decode("cp1252")


def property_value(reader, kind, object_format):
    """Moves past one value and returns the forms it names."""
    if kind == 1:
        raw = reader.take(8)
        return [struct.unpack_from("<I", raw, 4 if object_format == 2 else 0)[0]]
    if kind == 2:
        reader.text()
    elif kind in (3, 4):
        reader.take(4)
    elif kind == 5:
        reader.take(1)
    elif 11 <= kind <= 15:
        return [form for _ in range(reader.number("<I")) for form in property_value(reader, kind - 10, object_format)]
    elif kind != 0:
        raise Refused(f"a script property of unknown type {kind}")
    return []


def scripts_without(data, where, done):
    """The VMAD field without the properties that name a form of a master that goes."""
    reader = Reader(data)
    version, object_format, count = reader.number("<h"), reader.number("<h"), reader.number("<H")
    out = bytearray(struct.pack("<hhH", version, object_format, count))
    for _ in range(count):
        start = reader.at
        reader.text()
        reader.take(1)
        out += data[start:reader.at]
        kept = []
        for _ in range(reader.number("<H")):
            start = reader.at
            name = reader.text()
            kind = reader.number("<B")
            reader.take(1)
            forms = property_value(reader, kind, object_format)
            if any(map(gone, forms)):
                if len(forms) != 1:
                    raise Refused(f"{where}: property {name} is a list with a SexLab form in it")
                done["properties"] += 1
            else:
                kept.append(data[start:reader.at])
        out += struct.pack("<H", len(kept)) + b"".join(kept)
    return bytes(out + data[reader.at:])  # quest fragments and alias scripts, as they are


def record(kind, form_id, data, done):
    where = f"{kind.decode()} {form_id:08X}"
    out, conditions = [], []
    for field, value in subrecords(data, where):
        if field == b"VMAD":
            value = scripts_without(value, where, done)
        elif field == b"GNAM" and kind == b"SNDR" and gone(struct.unpack("<I", value)[0]):
            value = struct.pack("<I", VOICE_CATEGORY)
            done["sound categories"] += 1
        elif field == b"CTDA":
            function, first = struct.unpack_from("<H2xI", value, 8)
            conditions.append(gone(first))
            if gone(first):
                if kind != b"INFO" or function != HAS_MAGIC_EFFECT:
                    raise Refused(f"{where}: a condition on SexLab that is not about its cum effects")
                done["conditions"] += 1
                continue
            last_kept_or = value[0] & 1
        out.append(packed(field, value))
    if any(conditions):
        # The seven conditions on the cum effects are one group at the end. What stays in
        # front of it has to end in AND, or it was an alternative to the group.
        first = conditions.index(True)
        if not all(conditions[first:]) or first == 0 or last_kept_or:
            raise Refused(f"{where}: the conditions on the cum effects are not a group of their own at the end")
    return b"".join(out)


def group(data, done):
    out, at = [], 0
    while at < len(data):
        kind, size = data[at:at + 4], struct.unpack_from("<I", data, at + 4)[0]
        if kind == b"GRUP":
            inner = group(data[at + 24:at + size], done)
            out.append(kind + struct.pack("<I", len(inner) + 24) + data[at + 8:at + 24] + inner)
            at += size
            continue
        flags, form_id = struct.unpack_from("<II", data, at + 8)
        body = data[at + 24:at + 24 + size]
        if not flags & COMPRESSED:
            body = record(kind, form_id, body, done)
        out.append(kind + struct.pack("<I", len(body)) + data[at + 8:at + 24] + body)
        at += 24 + size
    return b"".join(out)


def header(data):
    out, index = [], 0
    for field, value in subrecords(data, "the file header"):
        if field == b"MAST":
            if index in GONE:
                old, new = GONE[index]
                if value != old + b"\0":
                    raise Refused(f"master {index} is {value!r}, not {old.decode()}")
                value = new + b"\0"
            index += 1
        elif field == b"ONAM":
            raise Refused("the file header lists overridden forms, which this script does not handle")
        out.append(packed(field, value))
    if index != 6:
        raise Refused(f"{index} masters instead of 6")
    return b"".join(out)


def converted(data):
    if data[:4] != b"TES4":
        raise Refused("not a plugin")
    size = struct.unpack_from("<I", data, 4)[0]
    done = dict.fromkeys(EXPECTED, 0)
    head = header(data[24:24 + size])
    body = group(data[24 + size:], done)
    if done != EXPECTED:
        raise Refused(f"found {done}, expected {EXPECTED}: the main plugin changed where it touches SexLab")
    return b"TES4" + struct.pack("<I", len(head)) + data[8:24] + head + body


def main():
    try:
        result = converted(MAIN.read_bytes())
    except Refused as problem:
        if "--check" not in sys.argv[1:]:
            COPY.unlink(missing_ok=True)
        sys.exit(f"make_ostim_plugin: {problem}. There is no OStim-only plugin until this is solved.")
    current = COPY.read_bytes() if COPY.exists() else b""
    if "--check" in sys.argv[1:]:
        if current != result:
            sys.exit(f"make_ostim_plugin: {COPY} is out of date")
        print("The OStim-only plugin is up to date.")
    elif current == result:
        print("The OStim-only plugin is up to date.")
    else:
        COPY.parent.mkdir(exist_ok=True)
        COPY.write_bytes(result)
        print(f"Wrote {COPY} ({len(result)} bytes)")


if __name__ == "__main__":
    main()
