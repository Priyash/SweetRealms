#!/usr/bin/env python3
"""Validate portrait composition and plane alignment for the three atlas realms.

This is a framing/structure gate only. Passing it does not constitute visual
approval, style-quality review, source-art provenance review, or device sign-off.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

REALMS = {
    "Emerald": "Emerald Enchantment",
    "Crystal": "Crystal Aurora",
    "Celestial": "Celestial Kingdom",
}
# The two later kingdoms have painted planes only and no vector set, but a person signs them off like the others.
SIGNED_REALMS = [*REALMS, "Sapphire", "Ember"]
PLANES = ("Far", "Mid", "Foreground", "Atmosphere")
MIN_ASPECT = 0.40
MAX_ASPECT = 0.45
RUNTIME_PANEL_ASPECT = 0.422
RUNTIME_IMAGE_OVERSCAN_SCALE = 1.10


def parse_view_box(root: ET.Element) -> tuple[float, float, float, float]:
    raw = root.attrib.get("viewBox", "").replace(",", " ").split()
    if len(raw) != 4:
        raise ValueError("root SVG must declare a four-number viewBox")
    values = tuple(float(part) for part in raw)
    if values[2] <= 0 or values[3] <= 0:
        raise ValueError("viewBox width and height must be positive")
    return values  # type: ignore[return-value]


def crop_percentages(source_aspect: float) -> tuple[float, float]:
    """Estimate total horizontal/vertical source crop in the current fill+zoom model."""
    fill_scale = RUNTIME_IMAGE_OVERSCAN_SCALE
    if source_aspect >= RUNTIME_PANEL_ASPECT:
        visible_width = min(1.0, RUNTIME_PANEL_ASPECT / (source_aspect * fill_scale))
        return (1.0 - visible_width) * 100.0, 0.0
    visible_height = min(1.0, source_aspect / (RUNTIME_PANEL_ASPECT * fill_scale))
    return 0.0, (1.0 - visible_height) * 100.0


def check_realm(repo_root: Path, prefix: str) -> tuple[list[str], str, str]:
    failures: list[str] = []
    view_boxes: list[tuple[float, float, float, float]] = []
    ratios: list[float] = []
    horizontal_crops: list[float] = []
    vertical_crops: list[float] = []

    for plane in PLANES:
        name = f"{prefix}{plane}"
        path = (
            repo_root
            / "Art"
            / "Retired"
            / "Realms"
            / f"{name}.imageset"
            / f"{name}.svg"
        )
        if not path.is_file():
            failures.append(f"{name}: missing SVG source")
            continue
        try:
            root = ET.parse(path).getroot()
            if root.tag.rsplit("}", 1)[-1].lower() != "svg":
                failures.append(f"{name}: root element is not SVG")
                continue
            view_box = parse_view_box(root)
            aspect = view_box[2] / view_box[3]
            horizontal_crop, vertical_crop = crop_percentages(aspect)
            view_boxes.append(view_box)
            ratios.append(aspect)
            horizontal_crops.append(horizontal_crop)
            vertical_crops.append(vertical_crop)
            if not MIN_ASPECT <= aspect <= MAX_ASPECT:
                failures.append(
                    f"{name}: wrong framing viewBox "
                    f"{view_box[2]:g}x{view_box[3]:g} (ratio {aspect:.3f}); "
                    f"expected portrait ratio {MIN_ASPECT:.2f}–{MAX_ASPECT:.2f}"
                )
            for element in root.iter():
                local_tag = element.tag.rsplit("}", 1)[-1].lower()
                if local_tag in {"text", "foreignobject"}:
                    failures.append(
                        f"{name}: embedded text/foreign content is not allowed in environment planes"
                    )
                    break
        except (ET.ParseError, OSError, ValueError) as error:
            failures.append(f"{name}: cannot parse SVG ({error})")

    if len(view_boxes) == len(PLANES):
        reference = view_boxes[0]
        if any(
            any(abs(actual - expected) > 0.5 for actual, expected in zip(box, reference))
            for box in view_boxes[1:]
        ):
            failures.append("planes do not share the same viewBox; compositing alignment is unsafe")

    ratio_summary = (
        f"{min(ratios):.3f}–{max(ratios):.3f}" if ratios else "unavailable"
    )
    if horizontal_crops:
        crop_summary = (
            f"horizontal {max(horizontal_crops):.1f}%; "
            f"vertical {max(vertical_crops):.1f}%"
        )
    else:
        crop_summary = "unavailable"
    return failures, ratio_summary, crop_summary


def check_visual_approval(repo_root: Path) -> tuple[list[str], dict[str, str]]:
    approval_path = repo_root / "Docs" / "Art" / "REALM_ART_APPROVAL.json"
    if not approval_path.is_file():
        return ["Missing REALM_ART_APPROVAL.json; explicit sign-off is required"], {realm: "PENDING" for realm in SIGNED_REALMS}
    try:
        payload = json.loads(approval_path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        return [f"Cannot read art approval record ({error})"], {realm: "INVALID" for realm in SIGNED_REALMS}
    failures: list[str] = []
    statuses: dict[str, str] = {}
    if payload.get("schemaVersion") != 1:
        failures.append("Approval record must use schemaVersion 1")
    keys = (
        ("approved", "approved reference comparison"),
        ("compactSimulatorReviewed", "compact simulator review"),
        ("largeSimulatorReviewed", "large simulator review"),
        ("physicalDeviceReviewed", "physical-device review"),
        ("provenanceVerified", "provenance verification"),
    )
    for realm in SIGNED_REALMS:
        record = payload.get("realms", {}).get(realm, {})
        missing = [label for key, label in keys if record.get(key) is not True]
        reviewer = record.get("reviewer")
        if not isinstance(reviewer, str) or not reviewer.strip():
            missing.append("named reviewer")
        if missing:
            failures.append(f"{realm}: missing " + ", ".join(missing))
            statuses[realm] = "PENDING"
        else:
            statuses[realm] = f"APPROVED by {reviewer.strip()}"
    return failures, statuses


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument(
        "--report-only",
        action="store_true",
        help="write findings but return success so the current provisional pack can still build",
    )
    mode.add_argument(
        "--strict",
        action="store_true",
        help="return non-zero if any realm fails the production framing checks (default)",
    )
    mode.add_argument(
        "--reviews-may-wait",
        action="store_true",
        help="faults in the artwork still fail; reviews nobody has recorded yet are only a warning (ordinary pushes)",
    )
    parser.add_argument(
        "--github-summary",
        action="store_true",
        help="append the Markdown report to GITHUB_STEP_SUMMARY when available",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[2]
    rows: list[tuple[str, str, str, str]] = []
    total_failures = 0
    for prefix, display_name in REALMS.items():
        failures, ratio_summary, crop_summary = check_realm(repo_root, f"Atlas{prefix}")
        total_failures += len(failures)
        status = "PASS" if not failures else "NOT READY"
        detail = "Portrait framing and plane geometry checks passed." if not failures else "; ".join(failures)
        rows.append((display_name, ratio_summary, crop_summary, f"{status}: {detail}"))

    approval_failures, approval_statuses = check_visual_approval(repo_root)
    # A record that is lost or unreadable is a fault, not a review that is still open.
    faults = total_failures + sum(": missing " not in failure for failure in approval_failures)
    total_failures += len(approval_failures)
    overall = "PASS" if total_failures == 0 else f"BLOCKED — {total_failures} finding(s)"
    if args.reviews_may_wait and approval_failures and not faults:
        overall = f"WARNING — {len(approval_failures)} review(s) open; the App Store build stays blocked until they are recorded"
    report_lines = [
        "## Realm environment art readiness",
        "",
        f"**Framing and sign-off gate:** {overall}",
        "",
        "| Realm | Plane aspect ratios | Estimated crop | Framing result | Visual/device/provenance sign-off |",
        "|---|---:|---:|---|---|",
    ]
    for realm, ratios, crop, result in rows:
        prefix = next(key for key, label in REALMS.items() if label == realm)
        report_lines.append(f"| {realm} | {ratios} | {crop} | {result} | {approval_statuses.get(prefix, 'PENDING')} |")
    report_lines.extend(["", "**Approval findings:**"])
    report_lines.extend([f"- {failure}" for failure in approval_failures] or ["- All sign-offs recorded."])
    report_lines.extend(
        [
            "",
            "Crop estimate uses the documented runtime panel ratio (0.422) and the current 1.10 image overscan. It is a geometry estimate, not a screenshot measurement.",
            "",
            "This automated check verifies portrait viewBox framing, shared geometry across Far/Mid/Foreground/Atmosphere planes, valid SVG structure, and absence of embedded text. It does **not** approve art quality, composition against the user-approved references, transparency/seam quality, provenance, simulator appearance, or physical-device performance. Human visual sign-off remains mandatory.",
            "",
            "Target runtime plane ratio: approximately 0.422 (accepted range 0.40–0.45).",
        ]
    )
    report = "\n".join(report_lines) + "\n"
    print(report, end="")

    if args.github_summary:
        summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
        if summary_path:
            with open(summary_path, "a", encoding="utf-8") as summary:
                summary.write(report)

    if args.reviews_may_wait:
        if approval_failures and not faults and os.environ.get("GITHUB_ACTIONS"):
            print("::warning title=Art reviews open::" + "; ".join(approval_failures))
        return 1 if faults else 0
    if total_failures and not args.report_only:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
