from __future__ import annotations

import importlib.util
import json
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "validate_realm_environment_art.py"
SPEC = importlib.util.spec_from_file_location("validate_realm_environment_art", SCRIPT)
assert SPEC and SPEC.loader
validator = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(validator)


class RealmEnvironmentArtValidationTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name)

    def tearDown(self) -> None:
        self.temp.cleanup()

    def write_pack(self, prefix: str, view_box: str = "0 0 864 2048", override: dict[str, str] | None = None) -> None:
        for plane in validator.PLANES:
            name = f"{prefix}{plane}"
            content = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view_box}"><path d="M0 0L2 2"/></svg>'
            if override and plane in override:
                content = override[plane]
            target = self.root / "SweetRealms/Assets.xcassets/Realms" / f"{name}.imageset" / f"{name}.svg"
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(content, encoding="utf-8")

    def test_aligned_portrait_planes_pass(self) -> None:
        self.write_pack("AtlasEmerald")
        failures, ratios, crop = validator.check_realm(self.root, "AtlasEmerald")
        self.assertEqual(failures, [])
        self.assertEqual(ratios, "0.422–0.422")
        self.assertIn("horizontal 0.0%", crop)

    def test_current_landscape_planes_fail_portrait_gate(self) -> None:
        self.write_pack("AtlasEmerald", "0 0 1536 1024")
        failures, ratios, crop = validator.check_realm(self.root, "AtlasEmerald")
        self.assertEqual(len([f for f in failures if "wrong framing viewBox" in f]), 4)
        self.assertEqual(ratios, "1.500–1.500")
        self.assertIn("horizontal 74.4%", crop)

    def test_plane_viewboxes_must_align(self) -> None:
        self.write_pack("AtlasEmerald")
        target = self.root / "SweetRealms/Assets.xcassets/Realms/AtlasEmeraldMid.imageset/AtlasEmeraldMid.svg"
        target.write_text('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 2048"/>', encoding="utf-8")
        failures, _, _ = validator.check_realm(self.root, "AtlasEmerald")
        self.assertIn("planes do not share the same viewBox; compositing alignment is unsafe", failures)

    def test_embedded_text_is_rejected(self) -> None:
        self.write_pack("AtlasEmerald", override={
            "Far": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 864 2048"><text>Level 1</text></svg>'
        })
        failures, _, _ = validator.check_realm(self.root, "AtlasEmerald")
        self.assertTrue(any("embedded text" in failure for failure in failures))

    def test_missing_plane_is_rejected(self) -> None:
        self.write_pack("AtlasEmerald")
        target = self.root / "SweetRealms/Assets.xcassets/Realms/AtlasEmeraldAtmosphere.imageset/AtlasEmeraldAtmosphere.svg"
        target.unlink()
        failures, _, _ = validator.check_realm(self.root, "AtlasEmerald")
        self.assertTrue(any("AtlasEmeraldAtmosphere: missing SVG source" in failure for failure in failures))

    def test_invalid_svg_is_rejected(self) -> None:
        self.write_pack("AtlasEmerald", override={"Far": "<svg>"})
        failures, _, _ = validator.check_realm(self.root, "AtlasEmerald")
        self.assertTrue(any("cannot parse SVG" in failure for failure in failures))

    def test_visual_signoff_required(self) -> None:
        failures, statuses = validator.check_visual_approval(self.root)
        self.assertEqual(len(failures), 1)
        self.assertEqual(set(statuses.values()), {"PENDING"})

    def test_complete_visual_signoff_passes(self) -> None:
        path = self.root / "Docs/Art/REALM_ART_APPROVAL.json"
        path.parent.mkdir(parents=True)
        payload = {
            "schemaVersion": 1,
            "realms": {
                realm: {"approved": True, "compactSimulatorReviewed": True,
                        "largeSimulatorReviewed": True, "physicalDeviceReviewed": True,
                        "provenanceVerified": True, "reviewer": "QA"}
                for realm in validator.REALMS
            }
        }
        path.write_text(json.dumps(payload), encoding="utf-8")
        failures, statuses = validator.check_visual_approval(self.root)
        self.assertEqual(failures, [])
        self.assertEqual(set(statuses.values()), {"APPROVED by QA"})


if __name__ == "__main__":
    unittest.main()
