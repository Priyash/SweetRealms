from __future__ import annotations

import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
ASSETS = ROOT / "SweetRealms/Assets.xcassets/Realms"
PLANES = ("Far", "Mid", "Foreground", "Atmosphere")
REALMS = ("Emerald", "Crystal", "Celestial")


class RealmAssetNamespaceContractTests(unittest.TestCase):
    def read_pack(self, prefix: str, expected_aspect: tuple[float, float]) -> None:
        boxes = []
        for realm in REALMS:
            for plane in PLANES:
                name = f"{prefix}{realm}{plane}"
                folder = ASSETS / f"{name}.imageset"
                svg_path = folder / f"{name}.svg"
                manifest_path = folder / "Contents.json"
                self.assertTrue(svg_path.is_file(), f"Missing {svg_path}")
                self.assertTrue(manifest_path.is_file(), f"Missing {manifest_path}")
                manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
                self.assertEqual(manifest["images"][0]["filename"], f"{name}.svg")
                source = svg_path.read_text(encoding="utf-8")
                match = re.search(r'viewBox="([0-9. -]+)"', source)
                self.assertIsNotNone(match, f"{name} has no viewBox")
                values = [float(part) for part in match.group(1).split()]
                self.assertEqual(len(values), 4)
                aspect = values[2] / values[3]
                self.assertGreaterEqual(aspect, expected_aspect[0], name)
                self.assertLessEqual(aspect, expected_aspect[1], name)
                boxes.append(values)
            group = boxes[-4:]
            self.assertTrue(all(box == group[0] for box in group),
                            f"{prefix}{realm} parallax planes do not share a viewBox")

    def test_atlas_namespace_is_portrait_and_aligned(self) -> None:
        self.read_pack("Atlas", (0.40, 0.45))

    def test_gameplay_namespace_is_landscape_and_aligned(self) -> None:
        self.read_pack("Gameplay", (1.45, 1.55))

    def test_preview_namespace_is_present_and_used_by_player_cards(self) -> None:
        content = (ROOT / "SweetRealms/ContentView.swift").read_text(encoding="utf-8")
        for realm in REALMS:
            name = f"RealmPreview{realm}"
            folder = ASSETS / f"{name}.imageset"
            self.assertTrue((folder / f"{name}.svg").is_file())
            manifest = json.loads((folder / "Contents.json").read_text(encoding="utf-8"))
            self.assertEqual(manifest["images"][0]["filename"], f"{name}.svg")
            source = (folder / f"{name}.svg").read_text(encoding="utf-8")
            match = re.search(r'viewBox="([0-9. -]+)"', source)
            self.assertIsNotNone(match)
            values = [float(part) for part in match.group(1).split()]
            self.assertGreater(values[2] / values[3], 1.45)
        # Menus and sheets show the painted map by realm name; the vector preview stays as a fallback source.
        self.assertIn('Image("WorldPreview\\(artName)")', content)

    def test_legacy_assets_remain_available_for_protected_menu(self) -> None:
        for realm in REALMS:
            for plane in PLANES:
                name = f"{realm}{plane}"
                self.assertTrue((ASSETS / f"{name}.imageset/{name}.svg").is_file())

    def test_painted_world_textures_exist_for_every_realm(self) -> None:
        catalog = {path.stem for path in (ROOT / "SweetRealms/Assets.xcassets").glob("*/*.imageset")}
        for realm in REALMS:
            for suffix in ("Far", "Land", "FarMotion", "LandMotion"):
                self.assertIn(f"World{realm}{suffix}", catalog)
            self.assertIn(f"WorldPreview{realm}", catalog)

    def test_every_literal_image_name_in_the_app_resolves(self) -> None:
        catalog = {path.stem for path in (ROOT / "SweetRealms/Assets.xcassets").glob("*/*.imageset")}
        for source in (ROOT / "SweetRealms").glob("*.swift"):
            for name in re.findall(r'Image\("([A-Za-z0-9]+)"\)', source.read_text(encoding="utf-8")):
                self.assertIn(name, catalog, f"{source.name} uses missing artwork {name}")

    def test_every_image_set_contains_its_file(self) -> None:
        for manifest_path in (ROOT / "SweetRealms/Assets.xcassets").glob("*/*.imageset/Contents.json"):
            for image in json.loads(manifest_path.read_text(encoding="utf-8"))["images"]:
                if "filename" in image:
                    self.assertTrue((manifest_path.parent / image["filename"]).is_file(), manifest_path)

    def test_gameplay_and_atlas_share_one_set_of_realm_planes(self) -> None:
        """Both scenes draw the same painted planes, so realms cannot drift apart."""
        for consumer in ("AtlasScene.swift", "RealmStage.swift"):
            self.assertIn("RealmPlanes", (ROOT / "SweetRealms" / consumer).read_text(encoding="utf-8"), consumer)
        menu = (ROOT / "SweetRealms/GameMenuOverlay.swift").read_text(encoding="utf-8")
        self.assertIn("FantasyBackdrop(realm: realm)", menu)


if __name__ == "__main__":
    unittest.main()
