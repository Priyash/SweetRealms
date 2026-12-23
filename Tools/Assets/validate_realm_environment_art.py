#!/usr/bin/env python3
"""Validate portrait composition and plane alignment for the three atlas realms.

This is a framing/structure gate only. Passing it does not constitute visual
approval, style-quality review, source-art provenance review, or device sign-off.
"""
from __future__ import annotations

import argparse
import os
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

REALMS = {
    "Emerald": "Emerald Enchantment",
    "Crystal": "Crystal Aurora",
    "Celestial": "Celestial Kingdom",
}
PLANES = ("Far", "Mid", "Foreground", "Atmosphere")
MIN_ASPECT = 0.40
MAX_ASPECT = 0.45


def parse_view_box(root: ET.Element) -> tuple[float, float, float, float]:
    raw = root.attrib.get("viewBox", "").replace(",", " ").split()
    if len(raw) != 4:
        raise ValueError("root SVG must declare a four-number viewBox")
    values = tuple(float(part) for part in raw)
    if values[2] <= 0 or values[3] <= 0:
        raise ValueError("viewBox width and height must be positive")
    return values  # type: ignore[return-value]


def check_realm(repo_root: Path, prefix: str) -> tuple[list[str], str]:
    failures: list[str] = []
    view_boxes: list[tuple[float, float, float, float]] = []
    ratios: list[float] = []

    for plane in PLANES:
        name = f"{prefix}{plane}"
        path = (
            repo_root
            / "SweetRealms"
            / "Assets.xcassets"
            / "Realms"
            / f"{name}.imageset"
            / f"{name}.svg"
        )
        if not path.is_file():
            failures.append(f"{name}: missing SVG source")
            continue
        try:
            tree = ET.parse(path)
            root = tree.getroot()
            if root.tag.rsplit("}", 1)[-1].lower() != "svg":
                failures.append(f"{name}: root element is not SVG")
                continue
            view_box = parse_view_box(root)
            aspect = view_box[2] / view_box[3]
            view_boxes.append(view_box)
            ratios.append(aspect)
            if not MIN_ASPECT <= aspect <= MAX_ASPECT:
                failures.append(
                    f"{name}: landscape/wrong framing viewBox "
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
    return failures, ratio_summary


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
    parser.add_argument(
        "--github-summary",
        action="store_true",
        help="append the Markdown report to GITHUB_STEP_SUMMARY when available",
    )
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[2]
    rows: list[tuple[str, str, str]] = []
    total_failures = 0
    for prefix, display_name in REALMS.items():
        failures, ratio_summary = check_realm(repo_root, prefix)
        total_failures += len(failures)
        status = "PASS" if not failures else "NOT READY"
        detail = "Portrait framing and plane geometry checks passed." if not failures else "; ".join(failures)
        rows.append((display_name, ratio_summary, f"{status}: {detail}"))

    overall = "PASS" if total_failures == 0 else f"BLOCKED — {total_failures} finding(s)"
    report_lines = [
        "## Realm environment art readiness",
        "",
        f"**Framing gate:** {overall}",
        "",
        "| Realm | Plane aspect ratios | Result |",
        "|---|---:|---|",
    ]
    for realm, ratios, result in rows:
        report_lines.append(f"| {realm} | {ratios} | {result} |")
    report_lines.extend(
        [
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

    if total_failures and not args.report_only:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
