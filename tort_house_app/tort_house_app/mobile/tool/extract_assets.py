#!/usr/bin/env python3
"""Copy the exact image assets from TORT_HOUSE_PACKAGE.zip."""

from __future__ import annotations

import argparse
from pathlib import Path, PurePosixPath
from zipfile import ZipFile


EXPECTED_ASSETS = {
    "banner_1.jpg",
    "banner_2.jpg",
    "banner_3.jpg",
    "banner_4.jpg",
    "bow_pattern.jpg",
    "logo_icon_burgundy.png",
    "logo_icon_cream.png",
    "logo_icon_gold.png",
    "logo_icon_mask_black.png",
    "product_bread.jpg",
    "product_cheesecake.jpg",
    "product_coffee.jpg",
    "product_heart_cake.jpg",
    "product_pastry.jpg",
    "product_tart.jpg",
}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "package",
        nargs="?",
        type=Path,
        default=Path.home() / "Downloads" / "TORT_HOUSE_PACKAGE.zip",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path(__file__).resolve().parents[1] / "assets" / "images",
    )
    args = parser.parse_args()

    with ZipFile(args.package) as package:
        asset_names = {
            PurePosixPath(name).name
            for name in package.namelist()
            if name.startswith("assets/") and not name.endswith("/")
        }
        missing = EXPECTED_ASSETS - asset_names
        if missing:
            raise ValueError(f"Package is missing assets: {sorted(missing)}")

        args.output.mkdir(parents=True, exist_ok=True)
        for name in sorted(EXPECTED_ASSETS):
            args.output.joinpath(name).write_bytes(package.read(f"assets/{name}"))

    print(f"Copied {len(EXPECTED_ASSETS)} exact assets to {args.output}")


if __name__ == "__main__":
    main()
