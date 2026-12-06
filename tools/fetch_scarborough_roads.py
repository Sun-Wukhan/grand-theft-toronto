"""Fetch OSM roads for the loaded Scarborough terrain chunks (E642-645,
N4844-4845) via Overpass, project to UTM 17N, clip to the chunk rect and
write data/roads_scarborough.json in stage world coords:
  world x = E_m - 630000 ; world z = -(N_m - 4833000)
Entries: {"p": [[x, z], ...], "w": width_m, "c": highway class}
Roads are OpenStreetMap data (ODbL, OpenStreetMap contributors).
Requires pyproj. Usage: fetch_scarborough_roads.py <out.json>
"""
import json, math, sys, urllib.parse, urllib.request
from pyproj import Transformer

to_latlon = Transformer.from_crs("EPSG:32617", "EPSG:4326", always_xy=True)
to_utm = Transformer.from_crs("EPSG:4326", "EPSG:32617", always_xy=True)
WIDTHS = {"motorway": 15, "motorway_link": 8, "trunk": 14, "trunk_link": 8,
    "primary": 12, "primary_link": 8, "secondary": 10, "secondary_link": 7,
    "tertiary": 9, "tertiary_link": 7, "unclassified": 7, "residential": 7,
    "service": 5, "living_street": 6, "pedestrian": 4, "footway": 2.5,
    "path": 2.5, "cycleway": 3, "steps": 2.5, "track": 3}
RECT = (12000.0, -12999.0, 15999.0, -11000.0)  # x0, z0, x1, z1 (1 m inset)

def clip(p, q):
    x0, z0, x1, z1 = RECT
    dx, dz = q[0] - p[0], q[1] - p[1]
    t0, t1 = 0.0, 1.0
    for a, b in [(-dx, p[0] - x0), (dx, x1 - p[0]), (-dz, p[1] - z0), (dz, z1 - p[1])]:
        if abs(a) < 1e-9:
            if b < 0: return None
        else:
            t = b / a
            if a < 0:
                if t > t1: return None
                t0 = max(t0, t)
            else:
                if t < t0: return None
                t1 = min(t1, t)
    return [[round(p[0] + t0 * dx, 1), round(p[1] + t0 * dz, 1)],
            [round(p[0] + t1 * dx, 1), round(p[1] + t1 * dz, 1)]]

def main():
    corners = [to_latlon.transform(e, n) for e, n in
               [(641800, 4843800), (646200, 4843800), (641800, 4846200), (646200, 4846200)]]
    lons = [c[0] for c in corners]; lats = [c[1] for c in corners]
    bbox = (min(lats), min(lons), max(lats), max(lons))
    query = f'[out:json][timeout:90];way["highway"]({bbox[0]},{bbox[1]},{bbox[2]},{bbox[3]});out geom;'
    req = urllib.request.Request("https://overpass-api.de/api/interpreter",
        data=urllib.parse.urlencode({"data": query}).encode(),
        headers={"User-Agent": "grand-theft-toronto/1.0"})
    with urllib.request.urlopen(req, timeout=180) as r:
        data = json.load(r)
    out = []
    for el in data.get("elements", []):
        hw = el.get("tags", {}).get("highway", "")
        if hw not in WIDTHS: continue
        geom = el.get("geometry", [])
        if len(geom) < 2: continue
        pts = []
        for g in geom:
            e, n = to_utm.transform(g["lon"], g["lat"])
            pts.append([e - 630000.0, -(n - 4833000.0)])
        run = []
        def flush():
            nonlocal run
            if len(run) >= 2: out.append({"p": run, "w": WIDTHS[hw], "c": hw})
            run = []
        for i in range(len(pts) - 1):
            c = clip(pts[i], pts[i + 1])
            if c is None: flush(); continue
            if run and math.hypot(run[-1][0] - c[0][0], run[-1][1] - c[0][1]) < 0.2:
                run.append(c[1])
            else:
                flush(); run = [c[0], c[1]]
        flush()
    json.dump(out, open(sys.argv[1], "w"))
    print("roads clipped:", len(out))

if __name__ == "__main__":
    main()
