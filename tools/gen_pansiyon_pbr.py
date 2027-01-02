#!/usr/bin/env python3
"""Pansiyon PBR dokuları (CC0, kodla üretilmiş, 512x512):
albedo + normal + roughness. Karo derzi, fayans, sıva, tuğla, ahşap, mermer, kar.
Kullanım: python3 tools/gen_pansiyon_pbr.py
"""
import os, struct, zlib
import numpy as np

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures", "pansiyon")
S = 512
yy, xx = np.mgrid[0:S, 0:S].astype(np.float64)

def smooth(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)

def value_noise(period, seed):
    p = max(1, int(round(S / period)))
    rng = np.random.default_rng(seed)
    vals = rng.random((p, p))
    gx = xx / period; gy = yy / period
    x0 = np.floor(gx).astype(int); y0 = np.floor(gy).astype(int)
    tx = smooth(gx - x0); ty = smooth(gy - y0)
    a = vals[y0 % p, x0 % p]; b = vals[y0 % p, (x0 + 1) % p]
    c = vals[(y0 + 1) % p, x0 % p]; d = vals[(y0 + 1) % p, (x0 + 1) % p]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty

def fbm(seed, octaves=4, base=64):
    total = np.zeros((S, S)); amp = 1.0; norm = 0.0; p = base
    for i in range(octaves):
        total += value_noise(p, seed + i * 17) * amp; norm += amp; amp *= 0.5; p *= 0.5
    return total / norm

def grain(seed):
    rng = np.random.default_rng(seed)
    return rng.random((S, S)) * 2.0 - 1.0

def write_png(name, arr):
    os.makedirs(OUT, exist_ok=True)
    a = (np.clip(arr, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    if a.ndim == 2:
        a = np.repeat(a[:, :, None], 3, axis=2)
    raw = bytearray()
    for y in range(S):
        raw.append(0); raw.extend(a[y].tobytes())
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n")
        def chunk(tag, data):
            f.write(struct.pack(">I", len(data))); f.write(tag); f.write(data)
            f.write(struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))
        chunk(b"IHDR", struct.pack(">IIBBBBB", S, S, 8, 2, 0, 0, 0))
        chunk(b"IDAT", zlib.compress(bytes(raw), 6)); chunk(b"IEND", b"")
    print("wrote", os.path.join(OUT, name))

def maps(name, height, rough, albedo=None, strength=2.4):
    H = height
    hx = np.roll(H, -1, axis=1) - np.roll(H, 1, axis=1)
    hy = np.roll(H, -1, axis=0) - np.roll(H, 1, axis=0)
    nx = -hx * strength; ny = hy * strength; nz = np.ones_like(H)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    write_png(name + "_n.png", np.stack([nx / l * 0.5 + 0.5, ny / l * 0.5 + 0.5, nz / l * 0.5 + 0.5], axis=2))
    write_png(name + "_r.png", np.clip(rough, 0, 1))
    if albedo is not None:
        write_png(name + ".png", np.stack(albedo, axis=2))

def tile_maps(name, grid, grout_w, mat):
    cell = S / grid
    lx = (xx % cell) / cell; ly = (yy % cell) / cell
    edge = np.minimum(np.minimum(lx, 1 - lx), np.minimum(ly, 1 - ly)) * cell
    bevel = smooth((edge - grout_w) / 4.5)
    height = bevel * 0.72 + 0.28 * (fbm(13, 2, 32) - 0.5) * bevel + 0.04 * grain(3)
    tv = (value_noise(cell, 11) - 0.5) * 0.10
    rough = np.where(edge <= grout_w, 0.88 + 0.04 * grain(5),
                     (0.58 if mat else 0.24) + tv + 0.06 * (fbm(17, 2, 32) - 0.5))
    maps(name, height, rough, None, 2.8)

for nm, grid, gw, mat in [("tile_red", 4, 3.4, True), ("tile_gray", 4, 2.6, False),
                          ("tile_beige", 4, 2.6, False), ("tile_white", 8, 2.2, False)]:
    tile_maps(nm, grid, gw, mat)

# Sıva
plaster_h = 0.5 + (fbm(21, 4, 128) - 0.5) * 0.55 + 0.08 * np.sin(yy * 2 * np.pi * 6 / S + fbm(33, 2, 64) * 2) + (fbm(23, 2, 16) - 0.5) * 0.22
plaster_r = 0.90 + 0.07 * (fbm(25, 3, 64) - 0.5) + 0.02 * grain(27)
maps("plaster", plaster_h, plaster_r, None, 1.1)

# Ahşap
xn = xx / S * 2 * np.pi; yn = yy / S * 2 * np.pi
flow = 0.55 * np.sin(xn * 2 + 0.8 * np.sin(yn * 2)) + 0.25 * np.sin(xn * 5 + 1.7 * np.sin(yn * 3 + 0.6))
rings = np.sin(yn * 22 + flow * 3.4) * 0.5 + 0.45 * np.sin(yn * 47 + flow * 5 + 0.9) * 0.5
wood_h = 0.5 + rings * 0.22 + (fbm(41, 3, 48) - 0.5) * 0.20 + 0.05 * np.roll(grain(13), 1, axis=1)
wood_r = 0.62 + 0.12 * (fbm(43, 3, 48) - 0.5) + 0.08 * np.sin(yn * 10)
maps("wood", wood_h, wood_r, None, 1.8)

# Mermer
cloud = fbm(51, 4, 96)
w1 = np.abs(np.sin(xn * 2 + yn + 2.1 * np.sin(yn * 3 + cloud * 4)))
marble_h = 0.5 + (cloud - 0.5) * 0.25 - (w1 ** 7) * 0.18
marble_r = 0.30 + 0.12 * (fbm(53, 3, 64) - 0.5)
maps("marble", marble_h, marble_r, None, 1.4)

# Damalı giriş zemini
cell = S / 4
lx = (xx % cell) / cell; ly = (yy % cell) / cell
edge = np.minimum(np.minimum(lx, 1 - lx), np.minimum(ly, 1 - ly)) * cell
checker_h = smooth((edge - 2.0) / 4.0) * 0.7 + 0.05 * np.sin(yy * 0.35 + 2 * np.sin(xx * 0.05)) + 0.1 * (fbm(91, 3, 48) - 0.5)
checker_r = np.where(edge <= 2.0, 0.55, 0.36 + 0.08 * (fbm(93, 2, 48) - 0.5))
maps("checker", checker_h, checker_r, None, 1.6)

# Tuğla: 8 sıra, 4 sütun, şaşırtmalı derz
ROWS, COLS = 8, 4
BH = S / ROWS; BW = S / COLS; MORTAR = 4.0
row = np.floor(yy / BH).astype(int)
off = (row % 2) * BW * 0.5
bx = (xx + off) % S
col = np.floor(bx / BW).astype(int)
blx = bx % BW; bly = yy % BH
dist = np.minimum(np.minimum(blx, BW - blx), np.minimum(bly, BH - bly))
is_mortar = dist <= MORTAR
bevel = smooth((dist - MORTAR) / 4.0)
brick_h = np.where(is_mortar, 0.14 + 0.06 * grain(131),
                   0.24 + 0.62 * bevel * (0.72 + 0.10 * (fbm(133, 3, 32) - 0.5) + 0.05 * grain(135)))
brick_r = np.where(is_mortar, 0.95 + 0.03 * grain(137),
                   0.72 + 0.12 * (fbm(139, 2, 32) - 0.5) + 0.05 * grain(141))
palette = np.array([(0.56, 0.22, 0.15), (0.62, 0.27, 0.18), (0.48, 0.19, 0.14),
                    (0.66, 0.32, 0.21), (0.52, 0.24, 0.17)])
idx = (row * 7 + col * 13) % 5
tone = 0.78 + 0.22 * bevel
noise = (fbm(145, 3, 32) - 0.5) * 0.10 + grain(147) * 0.025
mortar_col = 0.68 + grain(143) * 0.035
br = np.where(is_mortar, mortar_col, palette[idx][:, :, 0] * tone + noise)
bg = np.where(is_mortar, mortar_col, palette[idx][:, :, 1] * tone + noise)
bb = np.where(is_mortar, mortar_col, palette[idx][:, :, 2] * tone + noise)
maps("brick", brick_h, brick_r, [br, bg, bb], 2.6)

# Kar: yumuşak kabarıklık, hafif mavi gölge
drift = fbm(151, 4, 128) * 0.65 + fbm(153, 3, 32) * 0.25
snow_h = 0.35 + drift * 0.55 + 0.06 * grain(155)
snow_r = 0.72 + 0.16 * (fbm(157, 3, 64) - 0.5) + 0.03 * grain(159)
shade = 0.86 + 0.14 * snow_h
sn = (fbm(161, 3, 64) - 0.5) * 0.05
maps("snow", snow_h, snow_r, [0.91 * shade + sn, 0.94 * shade + sn, 0.98 * shade + sn], 1.6)
