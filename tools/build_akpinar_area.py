#!/usr/bin/env python3
"""Akpinar Fen Lisesi (Ladik, Samsun) yerleskesi - veri uretici.

Merkez: 40.93720 K, 35.90010 D (Akpinar Fen Lisesi; MEB/Wikipedia/Google konumu,
Ladik merkezine ~2.7 km). OSM'de okul adi etiketli degil; bina taban izleri ve
yollar gercek OSM verisidir. Bina yuksekligi etiketi yoksa varsayilan kullanilir.

Veri kaynaklari (internetten bir kez indirilir, oyun cevrimdisi calisir):
  - Binalar, yollar, su: OpenStreetMap (Overpass API) - (c) OpenStreetMap katkicilari, ODbL
  - Yukseklik: Copernicus DEM GLO-30 (AWS Open Data) - (c) Copernicus DEM

Gerekli Python paketleri: numpy, tifffile, imagecodecs
    pip install --user --break-system-packages numpy tifffile imagecodecs

Kullanim:
    python3 tools/build_akpinar_area.py
    python3 tools/build_akpinar_area.py --osm /tmp/akpinar_osm.json --dem /tmp/dem40ak.tif

Cikti: data/akpinar_area.json (res://data/akpinar_area.json)
Koordinatlar: x = dogu (m), z = guney (m); merkez (0, 0).
Yukseklikler merkez noktanin DEM yuksekligine goredir (m).
"""
import argparse
import json
import math
import os
import tempfile
import urllib.request

# --- Secilen alan ---
CENTER_LAT = 40.93720
CENTER_LON = 35.90010
AREA_HALF = 280.0        # yerleske alani: 560 x 560 m (binalar, yollar)
TERRAIN_HALF = 600.0     # zemin agi: 1200 x 1200 m (uzak cayir + dag etegi)
TERRAIN_STEP = 5.0       # zemin izgara adimi (m)

# OSM ve DEM kaynagi
OVERPASS_URL = "https://overpass-api.de/api/interpreter"
DEM_URL = (
    "https://copernicus-dem-30m.s3.amazonaws.com/"
    "Copernicus_DSM_COG_10_N40_00_E035_00_DEM/"
    "Copernicus_DSM_COG_10_N40_00_E035_00_DEM.tif"
)
USER_AGENT = "LadikGame/1.0 (https://github.com/aliege00/ladik)"

MLAT = 111320.0                                   # 1 derece enlem (m)
MLON = 111320.0 * math.cos(math.radians(CENTER_LAT))  # 1 derece boylam (m)

ROAD_WIDTHS = {
    "motorway": 8.0, "trunk": 8.0, "primary": 8.0, "secondary": 7.0,
    "tertiary": 6.0, "residential": 5.0, "unclassified": 5.0,
    "service": 4.0, "living_street": 4.0, "track": 3.0, "path": 1.5,
    "footway": 1.5, "pedestrian": 3.0, "steps": 2.0,
}

# Overpass sorgusu: alan cevresindeki kutu (binalar/yollar/su)
def overpass_query():
    dlat = 0.0070
    dlon = 0.0100
    s, n = CENTER_LAT - dlat, CENTER_LAT + dlat
    w, e = CENTER_LON - dlon, CENTER_LON + dlon
    bbox = f"{s:.6f},{w:.6f},{n:.6f},{e:.6f}"
    return f"""[out:json][timeout:90];
(
  way["building"]({bbox});
  way["highway"]({bbox});
  way["waterway"]({bbox});
  way["natural"="water"]({bbox});
  relation["natural"="water"]({bbox});
);
out meta geom;
"""


def http_bytes(url, data=None):
    req = urllib.request.Request(url, data=data, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=180) as r:
        return r.read()


def fetch_osm(path):
    if path and os.path.exists(path):
        with open(path, "rb") as f:
            return f.read()
    body = http_bytes(OVERPASS_URL, overpass_query().encode("utf-8"))
    if path:
        with open(path, "wb") as f:
            f.write(body)
    return body


def fetch_dem(path):
    if path and os.path.exists(path):
        return path
    fd, tmp = tempfile.mkstemp(suffix=".tif")
    os.close(fd)
    with open(tmp, "wb") as f:
        f.write(http_bytes(DEM_URL))
    return tmp


def to_xy(lat, lon):
    """Lat/lon -> yerel metre. x = dogu, z = guney (Godot'da kuzey -Z)."""
    x = (lon - CENTER_LON) * MLON
    z = -(lat - CENTER_LAT) * MLAT
    return x, z


def dedupe(pts):
    """Kapali poligondaki tekrar eden son noktayi ve ardisik ayni noktalari atar."""
    out = []
    for p in pts:
        if not out or (abs(p[0] - out[-1][0]) > 1e-6 or abs(p[1] - out[-1][1]) > 1e-6):
            out.append(p)
    if len(out) > 1 and abs(out[0][0] - out[-1][0]) < 1e-6 and abs(out[0][1] - out[-1][1]) < 1e-6:
        out.pop()
    return out


def centroid(pts):
    return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))


def clip_segment_box(a, b, half):
    """Liang-Barsky: a-b dogru parcasini [-half, half] karesine kirpar."""
    x0, z0 = a
    dx, dz = b[0] - x0, b[1] - z0
    t0, t1 = 0.0, 1.0
    for p, q in ((-dx, x0 + half), (dx, half - x0), (-dz, z0 + half), (dz, half - z0)):
        if abs(p) < 1e-12:
            if q < 0.0:
                return None
            continue
        r = q / p
        if p < 0.0:
            if r > t1:
                return None
            if r > t0:
                t0 = r
        else:
            if r < t0:
                return None
            if r < t1:
                t1 = r
    return (x0 + t0 * dx, z0 + t0 * dz), (x0 + t1 * dx, z0 + t1 * dz)


def clip_polyline(pts, half):
    """Polilin parcalarini kutuya kirpar; kutuya giren parcalari birlestirir."""
    chunks = []
    cur = []
    for i in range(len(pts) - 1):
        seg = clip_segment_box(pts[i], pts[i + 1], half)
        if seg is None:
            if len(cur) > 1:
                chunks.append(cur)
            cur = []
            continue
        a, b = seg
        if cur and abs(cur[-1][0] - a[0]) < 0.01 and abs(cur[-1][1] - a[1]) < 0.01:
            cur.append(b)
        else:
            if len(cur) > 1:
                chunks.append(cur)
            cur = [a, b]
        for p in (a, b):
            if not (-half - 1e-6 <= p[0] <= half + 1e-6 and -half - 1e-6 <= p[1] <= half + 1e-6):
                # Kenar uzerinde kopru (ayni cizgi yi kirpar)
                pass
    if len(cur) > 1:
        chunks.append(cur)
    return chunks


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--osm", help="Onbellek OSM JSON dosyasi (yoksa indirilir)")
    ap.add_argument("--dem", help="Onbellek Copernicus DEM .tif dosyasi (yoksa indirilir)")
    ap.add_argument("--out", default="data/akpinar_area.json")
    args = ap.parse_args()

    import numpy as np
    import tifffile

    osm_raw = json.loads(fetch_osm(args.osm))
    osm_ts = osm_raw.get("osm3s", {}).get("timestamp_osm_base", "")
    elements = osm_raw["elements"]

    dem_path = fetch_dem(args.dem)
    dem = tifffile.imread(dem_path)
    # N40-41 / E035-036 kupu: satir 0 = 41 K, sutun 0 = 35 D, piksel = 1/3600 derece.
    def dem_elevation(lat, lon):
        r = (41.0 - lat) * 3600.0
        c = (lon - 35.0) * 3600.0
        r0, c0 = int(r), int(c)
        fr, fc = r - r0, c - c0
        a = float(dem[r0, c0])
        b = float(dem[r0, c0 + 1])
        cc = float(dem[r0 + 1, c0])
        d = float(dem[r0 + 1, c0 + 1])
        return a * (1 - fr) * (1 - fc) + b * (1 - fr) * fc + cc * fr * (1 - fc) + d * fr * fc

    base_elevation = dem_elevation(CENTER_LAT, CENTER_LON)

    def height_at(x, z):
        lat = CENTER_LAT - z / MLAT
        lon = CENTER_LON + x / MLON
        return dem_elevation(lat, lon) - base_elevation

    # --- Zemin izgarasi ---
    w = int(round(2 * TERRAIN_HALF / TERRAIN_STEP)) + 1
    heights = []
    for iz in range(w):
        z = -TERRAIN_HALF + iz * TERRAIN_STEP
        for ix in range(w):
            x = -TERRAIN_HALF + ix * TERRAIN_STEP
            heights.append(round(height_at(x, z), 2))

    # --- Binalar ---
    buildings = []
    skipped_out = 0
    for e in elements:
        tags = e.get("tags", {})
        if e.get("type") != "way" or "building" not in tags:
            continue
        pts = dedupe([to_xy(p["lat"], p["lon"]) for p in e.get("geometry", [])])
        if len(pts) < 3:
            continue
        cx, cz = centroid(pts)
        if abs(cx) > AREA_HALF - 3.0 or abs(cz) > AREA_HALF - 3.0:
            skipped_out += 1
            continue
        buildings.append({
            "id": e["id"],
            "name": tags.get("name", ""),
            "kind": tags.get("building", "yes"),
            "height": _tag_height(tags),
            "points": [round(v, 2) for p in pts for v in p],
        })
    buildings.sort(key=lambda b: b["id"])

    # --- Yollar (kutuya kirpilmis, en fazla 4 m araliklarla alt bolunmus) ---
    roads = []
    for e in elements:
        tags = e.get("tags", {})
        if e.get("type") != "way" or "highway" not in tags:
            continue
        hw = tags["highway"]
        if hw not in ROAD_WIDTHS:
            continue
        pts = dedupe([to_xy(p["lat"], p["lon"]) for p in e.get("geometry", [])])
        if len(pts) < 2:
            continue
        chunks = clip_polyline(pts, AREA_HALF)
        for chunk in chunks:
            sub = [chunk[0]]
            for i in range(len(chunk) - 1):
                a, b = chunk[i], chunk[i + 1]
                n = max(1, int(math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / 4.0)))
                for k in range(1, n + 1):
                    t = k / n
                    sub.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
            if len(sub) >= 2:
                roads.append({
                    "id": e["id"],
                    "name": tags.get("name", ""),
                    "highway": hw,
                    "width": ROAD_WIDTHS[hw],
                    "points": [round(v, 2) for p in sub for v in p],
                })

    # --- Su (alanda varsa) ---
    water = []
    for e in elements:
        tags = e.get("tags", {})
        if e.get("type") == "way" and "waterway" in tags:
            pts = dedupe([to_xy(p["lat"], p["lon"]) for p in e.get("geometry", [])])
            for chunk in clip_polyline(pts, AREA_HALF):
                sub = [chunk[0]]
                for i in range(len(chunk) - 1):
                    a, b = chunk[i], chunk[i + 1]
                    n = max(1, int(math.ceil(math.hypot(b[0] - a[0], b[1] - a[1]) / 4.0)))
                    for k in range(1, n + 1):
                        t = k / n
                        sub.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
                water.append({
                    "id": e["id"],
                    "name": tags.get("name", ""),
                    "kind": tags.get("waterway", "water"),
                    "width": 2.5,
                    "points": [round(v, 2) for p in sub for v in p],
                })
        elif e.get("type") == "way" and tags.get("natural") == "water":
            pts = dedupe([to_xy(p["lat"], p["lon"]) for p in e.get("geometry", [])])
            if len(pts) >= 3:
                cx, cz = centroid(pts)
                if abs(cx) <= AREA_HALF and abs(cz) <= AREA_HALF:
                    water.append({
                        "id": e["id"],
                        "name": tags.get("name", ""),
                        "kind": "water",
                        "polygon": [round(v, 2) for p in pts for v in p],
                    })

    data = {
        "version": 1,
        "center": {"lat": CENTER_LAT, "lon": CENTER_LON},
        "meters_per_degree": {"lat": MLAT, "lon": round(MLON, 3)},
        "attribution": {
            "map": "\u00a9 OpenStreetMap katk\u0131c\u0131lar\u0131 (ODbL)",
            "elevation": "Y\u00fckseklik: Copernicus DEM GLO-30",
            "osm_timestamp": osm_ts,
            "dem_tile": "Copernicus_DSM_COG_10_N40_00_E035_00_DEM.tif",
        },
        "area_half": AREA_HALF,
        "terrain": {
            "half": TERRAIN_HALF,
            "step": TERRAIN_STEP,
            "width": w,
            "base_elevation": round(base_elevation, 2),
            "heights": heights,
        },
        "buildings": buildings,
        "roads": roads,
        "water": water,
    }

    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))

    hs = data["terrain"]["heights"]
    print("Yazildi:", args.out)
    print("Merkez:", CENTER_LAT, CENTER_LON, "DEM yuksekligi:", round(base_elevation, 2), "m")
    print("Zemin: %dx%d, yukseklik araligi: %.1f .. %.1f m" % (w, w, min(hs), max(hs)))
    print("Bina: %d (alan disinda atlanan: %d), yol: %d, su: %d" % (
        len(buildings), skipped_out, len(roads), len(water)))


def _tag_height(tags):
    """OSM height / building:levels etiketinden yukseklik (m). Yoksa 0 = varsayilan."""
    h = tags.get("height")
    if h:
        try:
            return round(float(str(h).replace("m", "").replace(",", ".").strip()), 2)
        except ValueError:
            pass
    lv = tags.get("building:levels")
    if lv:
        try:
            return round(float(str(lv).replace(",", ".")) * 3.0 + 1.0, 2)
        except ValueError:
            pass
    return 0.0


if __name__ == "__main__":
    main()
