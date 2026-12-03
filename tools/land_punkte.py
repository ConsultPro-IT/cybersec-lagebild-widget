#!/usr/bin/env python3
"""Rechnet das Natural-Earth-Land des Lagebilds (data/karte_land.js, TopoJSON) zu einem
Punktraster vor und schreibt Sources/LandPunkte.swift.

Gleiche Geometrie wie kopf.js im Lagebild: Gleichwinkelprojektion, Breite 82 bis -56,
Raster mit Schritt 3,9 in einer Fläche von 600 Einheiten Breite, Antarktis weggelassen,
Land nach der Even-Odd-Regel. Ein Raster-Punkt zählt als Land, wenn sein Mittelpunkt
im Land liegt.

Aufruf: python -I tools/land_punkte.py
"""
import json
import sys
from pathlib import Path

import numpy as np

WURZEL = Path(__file__).resolve().parent.parent
QUELLE = WURZEL / "data" / "karte_land.js"
ZIEL = WURZEL / "Sources" / "LandPunkte.swift"

VW = 600.0
LAT_MAX, LAT_MIN = 82.0, -56.0
SPAN = LAT_MAX - LAT_MIN
MAPH = VW * SPAN / 360.0
TOP = 6.0
SCHRITT = 3.9


def lade_topo(pfad: Path) -> dict:
    text = pfad.read_text(encoding="utf-8")
    return json.loads(text[text.index("{"): text.rindex("}") + 1])


def bogen_punkte(topo: dict) -> list:
    tr = topo["transform"]
    sx, sy = tr["scale"]
    tx, ty = tr["translate"]
    bogen = []
    for a in topo["arcs"]:
        x = y = 0
        pts = []
        for p in a:
            x += p[0]
            y += p[1]
            pts.append((x * sx + tx, y * sy + ty))
        bogen.append(pts)
    return bogen


def ring_aus_bogen(bogen: list, idx: list) -> list:
    pts = []
    for i in idx:
        a = bogen[~i][::-1] if i < 0 else bogen[i]
        pts.extend(a if not pts else a[1:])
    return pts


def entwickeln(pts: list) -> list:
    """Längengrade fortlaufend machen (Datumsgrenze), wie unwrap() in kopf.js."""
    out = []
    off = 0.0
    prev = pts[0][0]
    for i, (x, y) in enumerate(pts):
        if i:
            d = x + off - prev
            if d > 180:
                off -= 360
            elif d < -180:
                off += 360
        xx = x + off
        out.append((xx, y))
        prev = xx
    return out


def ringe_laden(topo: dict) -> list:
    bogen = bogen_punkte(topo)
    ringe = []
    for geo in topo["objects"]["land"]["geometries"]:
        polys = geo["arcs"] if geo["type"] == "MultiPolygon" else [geo["arcs"]]
        for poly in polys:
            for r in poly:
                pts = entwickeln(ring_aus_bogen(bogen, r))
                if min(y for _, y in pts) < -60:   # Antarktis wird nicht gezeigt
                    continue
                if pts[0] != pts[-1]:
                    pts.append(pts[0])
                ringe.append(np.array(pts, dtype=float))
    return ringe


def kreuzungen(ringe: list, lat: float) -> np.ndarray:
    """x-Lagen aller Ringkanten auf dem Breitengrad lat, samt der Kopien um +-360 Grad."""
    xs = []
    for r in ringe:
        y1, y2 = r[:-1, 1], r[1:, 1]
        m = (y1 > lat) != (y2 > lat)
        if not m.any():
            continue
        x1, x2 = r[:-1, 0][m], r[1:, 0][m]
        ya, yb = y1[m], y2[m]
        xs.append(x1 + (lat - ya) * (x2 - x1) / (yb - ya))
    if not xs:
        return np.array([])
    x = np.concatenate(xs)
    return np.sort(np.concatenate([x - 360.0, x, x + 360.0]))


def main() -> int:
    ringe = ringe_laden(lade_topo(QUELLE))
    spalten = 0
    while SCHRITT / 2 + spalten * SCHRITT < VW:
        spalten += 1
    zeilen_zahl = 0
    while TOP + SCHRITT / 2 + zeilen_zahl * SCHRITT < TOP + MAPH:
        zeilen_zahl += 1

    lons = np.array([(SCHRITT / 2 + i * SCHRITT) / VW * 360.0 - 180.0 for i in range(spalten)])
    zeilen = []
    land_punkte = 0
    for j in range(zeilen_zahl):
        y = TOP + SCHRITT / 2 + j * SCHRITT
        lat = LAT_MAX - (y - TOP) / MAPH * SPAN
        xs = kreuzungen(ringe, lat)
        # Anzahl der Kreuzungen rechts vom Punkt: ungerade = Land (Even-Odd)
        rechts = len(xs) - np.searchsorted(xs, lons, side="right")
        zeile = "".join("1" if n % 2 == 1 else "0" for n in rechts)
        land_punkte += zeile.count("1")
        zeilen.append(zeile)

    kopf = (
        "// Erzeugt von tools/land_punkte.py aus data/karte_land.js (Natural Earth, gemeinfrei). Nicht von Hand ändern.\n"
        f"// {spalten} Spalten, {zeilen_zahl} Zeilen, {land_punkte} Landpunkte.\n"
        "enum LandRaster {\n"
        f"    static let spalten = {spalten}\n"
        f"    static let schritt = {SCHRITT}\n"
        "    static let zeilen: [String] = [\n"
    )
    koerper = "".join(f'        "{z}",\n' for z in zeilen)
    ZIEL.write_text(kopf + koerper + "    ]\n}\n", encoding="utf-8")
    print(f"{ZIEL.name}: {spalten} x {zeilen_zahl}, {land_punkte} Landpunkte, {len(ringe)} Ringe")
    # Grobe Sicht zur Kontrolle (jede 2. Zeile, jede 2. Spalte)
    for z in zeilen[::2]:
        print("".join("#" if c == "1" else "." for c in z[::2]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
