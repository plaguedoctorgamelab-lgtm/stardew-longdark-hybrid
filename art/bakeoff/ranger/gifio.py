"""A tiny animated GIF writer (standard library only)."""
import struct


def _lzw(indices, min_size):
    clear, end = 1 << min_size, (1 << min_size) + 1
    size = min_size + 1
    table = {(i,): i for i in range(clear)}
    nxt = end + 1
    out, bits, nbits = bytearray(), 0, 0

    def put(code):
        nonlocal bits, nbits
        bits |= code << nbits
        nbits += size
        while nbits >= 8:
            out.append(bits & 255)
            bits >>= 8
            nbits -= 8
    put(clear)
    w = ()
    for k in indices:
        wk = w + (k,)
        if wk in table:
            w = wk
            continue
        put(table[w])
        if nxt < 4096:
            table[wk] = nxt
            nxt += 1
            if nxt > (1 << size) and size < 12:
                size += 1
        else:
            put(clear)
            table = {(i,): i for i in range(clear)}
            nxt = end + 1
            size = min_size + 1
        w = (k,)
    if w:
        put(table[w])
    put(end)
    if nbits:
        out.append(bits & 255)
    return bytes(out)


def write_gif(path, frames, delay_cs=15):
    """frames: list of Pic objects of one size (RGBA; alpha 0 = clear)."""
    w, h = frames[0].w, frames[0].h
    colors = []
    seen = {}
    for f in frames:
        for c in f.px:
            if c[3] and c[:3] not in seen:
                seen[c[:3]] = len(colors) + 1
                colors.append(c[:3])
    assert len(colors) < 256, "too many colours for a GIF"
    bits = max(1, (len(colors)).bit_length())
    n = 1 << bits
    pal = [(0, 0, 0)] + colors + [(0, 0, 0)] * (n - 1 - len(colors))
    out = bytearray(b"GIF89a")
    out += struct.pack("<HHBBB", w, h, 0x80 | (bits - 1), 0, 0)
    for c in pal:
        out += bytes(c)
    out += b"\x21\xff\x0bNETSCAPE2.0\x03\x01\x00\x00\x00"
    for f in frames:
        out += b"\x21\xf9\x04\x09" + struct.pack("<H", delay_cs) + b"\x00\x00"
        out += b"\x2c" + struct.pack("<HHHHB", 0, 0, w, h, 0)
        idx = [seen[c[:3]] if c[3] else 0 for c in f.px]
        ms = max(2, bits)
        data = _lzw(idx, ms)
        out.append(ms)
        for i in range(0, len(data), 255):
            blk = data[i:i + 255]
            out.append(len(blk))
            out += blk
        out.append(0)
    out.append(0x3B)
    with open(path, "wb") as f:
        f.write(out)
