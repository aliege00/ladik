#!/usr/bin/env python3
"""Pansiyon dokuları: 512x512'ye kadar, kodla üretilmiş kusursuz (seamless) PNG'ler.

Kullanım: python3 tools/gen_pansiyon_textures.py
Çıktı: assets/textures/pansiyon/*.png (RGB, alfa yok; Godot VRAM sıkıştırması için uygun).
"""
import math
import os
import struct
import zlib

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "pansiyon")


def clamp(v, a=0.0, b=1.0):
    return a if v < a else (b if v > b else v)


def lerp(a, b, t):
    return a + (b - a) * t


def smooth(t):
    t = clamp(t)
    return t * t * (3.0 - 2.0 * t)


def ihash(x, y, seed=0):
    n = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    n = (n ^ (n >> 16)) & 0xFFFFFFFF
    return n / 0xFFFFFFFF


def grain(x, y, seed=0):
    return ihash(x, y, seed) * 2.0 - 1.0


def vnoise(x, y, period, seed=0):
    """Döngüsel değer gürültüsü; 0..1."""
    gx = x / period
    gy = y / period
    x0 = int(math.floor(gx))
    y0 = int(math.floor(gy))
    tx = smooth(gx - x0)
    ty = smooth(gy - y0)
    p = max(1, int(512 / period))
    a = ihash(x0 % p, y0 % p, seed)
    b = ihash((x0 + 1) % p, y0 % p, seed)
    c = ihash(x0 % p, (y0 + 1) % p, seed)
    d = ihash((x0 + 1) % p, (y0 + 1) % p, seed)
    return lerp(lerp(a, b, tx), lerp(c, d, tx), ty)


def fbm(x, y, seed=0, octaves=4, base=64):
    total = 0.0
    amp = 1.0
    norm = 0.0
    p = base
    for i in range(octaves):
        total += vnoise(x, y, p, seed + i * 17) * amp
        norm += amp
        amp *= 0.5
        p *= 0.5
    return total / norm


def write_png(name, size, pixel_fn):
    os.makedirs(OUT, exist_ok=True)
    raw = bytearray()
    for y in range(size):
        raw.append(0)
        for x in range(size):
            r, g, b = pixel_fn(x, y)
            raw.extend((
                int(clamp(r) * 255.0 + 0.5),
                int(clamp(g) * 255.0 + 0.5),
                int(clamp(b) * 255.0 + 0.5),
            ))
    path = os.path.join(OUT, name)
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")

        def chunk(tag, data):
            f.write(struct.pack(">I", len(data)))
            f.write(tag)
            f.write(data)
            f.write(struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))

        chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
        chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        chunk(b"IEND", b"")
    print("wrote", path)


def tile_texture(name, size, grid, base, grout, variation, seed, kind="ceramic"):
    cell = size / grid
    def px(x, y):
        tx = int(x // cell)
        ty = int(y // cell)
        lx = (x % cell) / cell
        ly = (y % cell) / cell
        edge = min(lx, 1.0 - lx, ly, 1.0 - ly) * cell
        grout_w = 2.6 if kind == "ceramic" else 3.4
        n = grain(x, y, seed) * 0.025 + (fbm(x, y, seed + 5, 3, 32) - 0.5) * 0.07
        if kind == "ceramic":
            # Parlak seramik: ince pah ve hafif parlama.
            bevel = smooth((edge - grout_w) / 4.0)
            tone = 0.90 + 0.10 * bevel
            if lx < 0.5 and ly < 0.5:
                tone += 0.015
            c = base
            r = c[0] * tone + n * variation
            g = c[1] * tone + n * variation
            b = c[2] * tone + n * variation
            # karo başına hafif renk farkı
            tv = (ihash(tx, ty, seed) - 0.5) * 0.10
            r += tv * variation
            g += tv * variation
            b += tv * variation
            # küçük benekler
            if ihash(x, y, seed + 9) > 0.997:
                r -= 0.04
                g -= 0.04
                b -= 0.04
            if edge <= grout_w:
                gn = grain(x, y, seed + 3) * 0.03
                return (grout[0] + gn, grout[1] + gn, grout[2] + gn)
            return (r, g, b)
        else:
            # Mat karo: daha yumuşak pah, hafif lekeli doku.
            bevel = smooth((edge - grout_w) / 5.0)
            tone = 0.92 + 0.08 * bevel
            tex = (fbm(x, y, seed + 1, 3, 24) - 0.5) * 0.10
            tv = (ihash(tx, ty, seed) - 0.5) * 0.06
            if edge <= grout_w:
                gn = grain(x, y, seed + 3) * 0.035
                return (grout[0] + gn, grout[1] + gn, grout[2] + gn)
            r = base[0] * tone + tex + tv
            g = base[1] * tone + tex + tv
            b = base[2] * tone + tex + tv
            return (r, g, b)
    write_png(name, size, px)


def wall_tile(size=512):
    grid = 8
    cell = size / grid
    base = (0.88, 0.90, 0.88)
    grout = (0.62, 0.65, 0.65)
    def px(x, y):
        tx = int(x // cell)
        ty = int(y // cell)
        lx = (x % cell) / cell
        ly = (y % cell) / cell
        edge = min(lx, 1.0 - lx, ly, 1.0 - ly) * cell
        if edge <= 2.2:
            gn = grain(x, y, 31) * 0.03
            return (grout[0] + gn, grout[1] + gn, grout[2] + gn)
        bevel = smooth((edge - 2.2) / 5.0)
        shine = 0.88 + 0.12 * bevel
        if lx < 0.5 and ly < 0.5:
            shine += 0.025
        tv = (ihash(tx, ty, 7) - 0.5) * 0.035
        n = grain(x, y, 5) * 0.008 + tv
        return (base[0] * shine + n, base[1] * shine + n, base[2] * shine + n)
    write_png("tile_white.png", size, px)


def plaster(size=512):
    def px(x, y):
        trowel = (fbm(x, y, 11, 4, 64) - 0.5) * 0.10
        fine = (fbm(x, y, 21, 2, 8) - 0.5) * 0.045
        g = grain(x, y, 3) * 0.022
        v = 0.945 + trowel + fine + g
        # hafif yatay mala izleri
        v += 0.012 * math.sin(y * 2 * math.pi * 6.0 / size + fbm(x, y, 33, 2, 64) * 2.0)
        v = clamp(v, 0.78, 1.0)
        return (v, v * 0.997, v * 0.988)
    write_png("plaster.png", size, px)


def wood(size=512):
    def px(x, y):
        xn = x / size * 2 * math.pi
        yn = y / size * 2 * math.pi
        # yatay damarlar (x boyunca uzanır)
        flow = 0.55 * math.sin(xn * 2.0 + 0.8 * math.sin(yn * 2.0))
        flow += 0.25 * math.sin(xn * 5.0 + 1.7 * math.sin(yn * 3.0 + 0.6))
        rings = math.sin(yn * 22.0 + flow * 3.4)
        rings += 0.45 * math.sin(yn * 47.0 + flow * 5.0 + 0.9)
        rings += 0.22 * math.sin(yn * 93.0 + flow * 2.0)
        v = 0.86 + rings * 0.055
        streaks = (fbm(x, y, 41, 3, 48) - 0.5) * 0.10
        pore = grain(x // 2, y, 13) * 0.025
        v = clamp(v + streaks + pore, 0.62, 1.0)
        return (v, v * 0.985, v * 0.955)
    write_png("wood.png", size, px)


def marble(size=512):
    def px(x, y):
        xn = x / size * 2 * math.pi
        yn = y / size * 2 * math.pi
        cloud = fbm(x, y, 51, 4, 96)
        # birkaç yönlü damar
        w1 = abs(math.sin(xn * 2.0 + yn * 1.0 + 2.1 * math.sin(yn * 3.0 + cloud * 4.0)))
        w2 = abs(math.sin(yn * 3.0 - xn * 1.0 + 2.8 * math.sin(xn * 2.0)))
        w3 = abs(math.sin((xn + yn) * 4.0 + 3.5 * math.sin(xn * 3.0 - yn * 2.0)))
        vein = (w1 ** 7) * 0.55 + (w2 ** 9) * 0.35 + (w3 ** 12) * 0.25
        vein = clamp(vein)
        base = 0.84 + (cloud - 0.5) * 0.10
        g = grain(x, y, 61) * 0.012
        v = clamp(base + g - vein * 0.28, 0.45, 0.98)
        # sıcak krem-gri mermer
        return (v * 0.99, v * 0.98, v * 0.955)
    write_png("marble.png", size, px)


def fabric(size=256):
    def px(x, y):
        # 4 piksel iplik dokuması, çapraz hafif gölge
        ix = x % 8
        iy = y % 8
        warp = 1.0 if ix < 4 else 0.90
        weft = 1.0 if iy < 4 else 0.93
        if ix < 4 and iy < 4:
            weave = 1.0
        elif ix >= 4 and iy >= 4:
            weave = 0.94
        else:
            weave = 0.97
        v = warp * weft * weave
        v += grain(x, y, 71) * 0.025
        v += (fbm(x, y, 73, 2, 32) - 0.5) * 0.05
        v = clamp(v, 0.78, 1.0)
        return (v, v, v)
    write_png("fabric.png", size, px)


def carpet(size=512):
    def px(x, y):
        n = grain(x, y, 81) * 0.035
        f = fbm(x, y, 83, 3, 32)
        base = (0.105 + f * 0.04, 0.29 + f * 0.06, 0.18 + f * 0.04)
        # koyu yeşil üzerine açık yeşil eşkenar dörtgen motif
        px8 = x % 64
        py8 = y % 64
        d = abs(px8 - 32) + abs(py8 - 32)
        if d < 18 and d > 13:
            base = (0.22, 0.44, 0.28)
        elif d < 6:
            base = (0.30, 0.52, 0.34)
        # ince dokuma çizgileri
        if (x + y) % 4 == 0:
            base = (base[0] * 1.08, base[1] * 1.08, base[2] * 1.08)
        return (base[0] + n, base[1] + n, base[2] + n)
    write_png("carpet.png", size, px)


def checker(size=512):
    grid = 4
    cell = size / grid
    a = (0.34, 0.23, 0.14)
    b = (0.73, 0.64, 0.50)
    def px(x, y):
        tx = int(x // cell)
        ty = int(y // cell)
        c = a if (tx + ty) % 2 == 0 else b
        lx = (x % cell) / cell
        ly = (y % cell) / cell
        edge = min(lx, 1.0 - lx, ly, 1.0 - ly) * cell
        if edge <= 2.0:
            return (0.18, 0.13, 0.09)
        grainv = 0.94 + 0.06 * math.sin((y * 0.35) + 2.0 * math.sin(x * 0.05))
        grainv += (fbm(x, y, 91, 3, 48) - 0.5) * 0.08
        n = grain(x, y, 93) * 0.025
        return (c[0] * grainv + n, c[1] * grainv + n, c[2] * grainv + n)
    write_png("checker.png", size, px)


def sky(size=512):
    clouds = [(90, 80, 55), (170, 100, 40), (330, 300, 70), (410, 340, 45), (210, 430, 60), (60, 390, 40)]
    def px(x, y):
        t = y / (size - 1)
        c = (lerp(0.18, 0.44, t), lerp(0.40, 0.68, t), lerp(0.82, 0.96, t))
        for cx, cy, rad in clouds:
            dx = abs(x - cx)
            dx = min(dx, size - dx)
            dy = abs(y - cy)
            dy = min(dy, size - dy)
            dist = math.sqrt(dx * dx + dy * dy)
            w = clamp(1.0 - dist / rad, 0.0, 1.0)
            w = smooth(w) * 0.85
            c = (lerp(c[0], 0.97, w), lerp(c[1], 0.98, w), lerp(c[2], 1.0, w))
        n = grain(x, y, 99) * 0.012
        return (c[0] + n, c[1] + n, c[2] + n)
    write_png("sky.png", size, px)


def main():
    tile_texture("tile_red.png", 512, 4, (0.55, 0.20, 0.145), (0.68, 0.61, 0.54), 0.08, 1, "mat")
    tile_texture("tile_gray.png", 512, 4, (0.54, 0.55, 0.54), (0.35, 0.36, 0.35), 0.07, 2, "ceramic")
    tile_texture("tile_beige.png", 512, 4, (0.76, 0.68, 0.54), (0.60, 0.53, 0.42), 0.07, 3, "ceramic")
    wall_tile(512)
    plaster(512)
    wood(512)
    marble(512)
    fabric(256)
    carpet(512)
    checker(512)
    sky(512)


if __name__ == "__main__":
    main()
