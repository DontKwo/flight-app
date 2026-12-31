import argparse
import base64
import hashlib
import json
from pathlib import Path


def package_web(build: Path) -> None:
    index = build / "index.html"
    html = index.read_text(encoding="utf-8")
    if "flight-offline.js" not in html:
        registration = '<script src="flight-offline.js" defer></script>\n'
        index.write_text(html.replace("</body>", registration + "</body>"), encoding="utf-8")

    offline_script = Path(__file__).with_name("flight-offline.js")
    (build / offline_script.name).write_bytes(offline_script.read_bytes())
    integrity: dict[str, str] = {}
    for path in sorted(build.rglob("*")):
        relative = path.relative_to(build)
        if not path.is_file() or any(part.startswith(".") for part in relative.parts):
            continue
        if path.suffix == ".map" or path.name in {"flight-worker.js", "flutter_service_worker.js"}:
            continue
        sha = hashlib.sha256(path.read_bytes()).digest()
        integrity[relative.as_posix()] = "sha256-" + base64.b64encode(sha).decode("ascii")

    worker = Path(__file__).with_name("flight-worker.js").read_text(encoding="utf-8")
    manifest = json.dumps(integrity, separators=(",", ":"))
    version = hashlib.sha256((manifest + "\n" + worker).encode("utf-8")).hexdigest()
    (build / "flight-worker.js").write_text(
        f"const files = {manifest};\nconst version = '{version}';\n" + worker,
        encoding="utf-8",
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("build", type=Path)
    args = parser.parse_args()
    package_web(args.build)


if __name__ == "__main__":
    main()
