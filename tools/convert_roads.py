"""Convert godot-proof OSM roads into Grand Theft Toronto stage world coords.

Input roads (from ~/workspace/toronto-3d/godot-proof/fetch_roads.py) are
equirectangular local metres around lon -79.385, lat 43.646:
  east  = radians(lon + 79.385) * 6378137 * cos(radians(43.646))
  north = radians(lat - 43.646) * 6378137
This script inverts that to lon/lat, projects to UTM zone 17N (the same
projection the chunk building data uses), and emits stage world coords:
  world x = E_m - 630000 ; world z = -(N_m - 4833000)
Output entries keep the proof shape: {"p": [[x, z], ...], "w": width, "c": class}

Usage: convert_roads.py <proof-roads.json> <out.json>
Requires pyproj (the toronto-3d venv has it).
"""
import json
import math
import sys

from pyproj import Transformer

R = 6378137.0
K = math.cos(math.radians(43.646))
to_utm = Transformer.from_crs("EPSG:4326", "EPSG:32617", always_xy=True)


def to_world(east: float, north: float) -> list:
    lon = math.degrees(east / (R * K)) - 79.385
    lat = math.degrees(north / R) + 43.646
    e_m, n_m = to_utm.transform(lon, lat)
    return [round(e_m - 630000.0, 1), round(-(n_m - 4833000.0), 1)]


RECT = (-2000.0, -2000.0, 2000.0, 2000.0)  # loaded flat chunks: x0, z0, x1, z1


def main() -> None:
    roads = json.load(open(sys.argv[1]))
    out = []
    for rd in roads:
        pts = [to_world(p[0], p[1]) for p in rd["p"]]
        pts = [p for i, p in enumerate(pts) if i == 0 or p != pts[i - 1]]
        # Split into runs of consecutive points inside the loaded-chunk rect;
        # roads outside it have no ground plane to sit on yet.
        run: list = []
        runs: list = []
        for p in pts:
            if RECT[0] <= p[0] <= RECT[2] and RECT[1] <= p[1] <= RECT[3]:
                run.append(p)
            else:
                if len(run) >= 2:
                    runs.append(run)
                run = []
        if len(run) >= 2:
            runs.append(run)
        for r in runs:
            out.append({"p": r, "w": rd["w"], "c": rd["c"]})
    json.dump(out, open(sys.argv[2], "w"))
    print("roads converted:", len(out))


if __name__ == "__main__":
    main()
