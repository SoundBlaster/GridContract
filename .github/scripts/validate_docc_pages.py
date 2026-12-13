"""Check DocC output, including the public tutorial's step-by-step code changes."""

import argparse
import json
from pathlib import Path
from urllib.parse import unquote


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def validate(site, base, module):
    start = f"./documentation/{module.lower()}/"
    require((site / ".nojekyll").is_file(), "Missing .nojekyll")
    require(start in (site / "index.html").read_text(), f"Missing redirect to {start}")
    require((site / "theme-settings.json").is_file(), "Missing DocC theme settings")
    expected = [
        "documentation/gridcontracts", "documentation/gridrealitykit",
        "tutorials/tutorials", "tutorials/gridcontracts/firstatlas",
        "documentation/gridrealitykit/atlastexture/load(_:in:)",
        "documentation/gridcontracts/textureatlas()",
        "documentation/gridcontracts/atlaslayout/buildpngatlas(from:to:)",
    ]
    for article in ("gettingstarted", "architecture", "artistguide", "instancing",
                    "customshaders", "performance", "troubleshooting"):
        expected.append(f"documentation/gridcontracts/{article}")

    for route in expected:
        page = (site / route / "index.html").read_text()
        require(f'var baseUrl = "/{base}/"' in page, f"Incorrect base path for {route}")
        data = json.loads((site / "data" / (route + ".json")).read_text())
        for ref in data.get("references", {}).values():
            if ref.get("type") == "image":
                for variant in ref["variants"]:
                    path = unquote(variant["url"]).lstrip("/")
                    require((site / path).is_file(), f"Missing image {path}")
            if ref.get("type") == "topic" and ref.get("url", "").startswith("/"):
                path = unquote(ref["url"].split("#")[0]).strip("/").lower()
                # DocC renders chapter headings inside the tutorial overview.
                if path.startswith("tutorials/tutorials/") and ref["kind"] == "article":
                    continue
                require((site / path / "index.html").is_file(), f"Broken link from {route} to {path}")

    lesson = json.loads((site / "data/tutorials/gridcontracts/firstatlas.json").read_text())
    steps = [step for section in lesson["sections"] if section["kind"] == "tasks"
             for task in section["tasks"] for step in task["stepsSection"]]
    require(len(steps) == 4, "Expected the four atlas tutorial steps")
    for index, step in enumerate(steps):
        snapshot = lesson["references"][step["code"]]
        require(snapshot.get("content"), f"Missing code in step {index + 1}")
        if index:
            require(snapshot.get("highlights"), f"No changes displayed in step {index + 1}")
    print(f"Verified {len(expected)} entry points and {len(steps)} tutorial steps.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-path", type=Path, required=True)
    parser.add_argument("--target", required=True)
    parser.add_argument("--base-path", required=True)
    args = parser.parse_args()
    validate(args.output_path, args.base_path, args.target)
