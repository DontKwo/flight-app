import argparse
import json
import math
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from zipfile import ZipFile


SOURCE = "https://aeronav.faa.gov/visual/12-24-2026/sectional-files/Seattle.zip"
EFFECTIVE_UTC = "2026-12-24T09:01:00Z"
EXPIRES_UTC = "2027-02-18T09:01:00Z"
WORLD_HALF_M = math.pi * 6_378_137


def raster_extent() -> tuple[float, float, float, float]:
    step = 2 * WORLD_HALF_M / 2048
    return (
        326 * step - WORLD_HALF_M,
        WORLD_HALF_M - 719 * step,
        332 * step - WORLD_HALF_M,
        WORLD_HALF_M - 712 * step,
    )


def latitude(y: float) -> float:
    return math.degrees(math.atan(math.sinh(y / 6_378_137)))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("zip", type=Path, help="Official FAA Seattle sectional ZIP")
    parser.add_argument("output", type=Path, help="Flutter chart assets directory")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    west, south, east, north = raster_extent()

    with TemporaryDirectory() as temp, ZipFile(args.zip) as archive:
        source = archive.extract("Seattle SEC.tif", temp)
        metadata = archive.read("Seattle SEC.htm").decode("latin-1")
        for date in ("20261224", "20270217"):
            if date not in metadata:
                raise ValueError(f"Unexpected chart date in FAA metadata: {date}")
        warped = Path(temp) / "reprojected.tif"
        subprocess.run(
            [
                "gdalwarp", "-t_srs", "EPSG:3857", "-te",
                str(west), str(south), str(east), str(north),
                "-ts", "1536", "1792", "-r", "near", source, str(warped),
            ],
            check=True,
        )
        subprocess.run(
            ["gdal_translate", "--config", "GDAL_PAM_ENABLED", "NO", "-of", "PNG", "-co", "ZLEVEL=9",
             str(warped), str(args.output / "seattle.png")],
            check=True,
        )

    chart = {
        "source": SOURCE,
        "title": "FAA Seattle Sectional",
        "effectiveUtc": EFFECTIVE_UTC,
        "expiresUtc": EXPIRES_UTC,
        "west": west / WORLD_HALF_M * 180,
        "south": latitude(south),
        "east": east / WORLD_HALF_M * 180,
        "north": latitude(north),
    }
    (args.output / "seattle.json").write_text(
        json.dumps(chart, indent=2) + "\n", encoding="utf-8"
    )


if __name__ == "__main__":
    main()
