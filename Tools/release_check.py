#!/usr/bin/env python3
"""Lists what the project still needs before it can go to the App Store. Exit code 1 while anything is missing."""
from __future__ import annotations

import json
import plistlib
import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LIMITS = {"name": 30, "subtitle": 30, "promotional_text": 170, "keywords": 100, "description": 4000}


def setting(text: str, name: str, block: str | None = None) -> str:
    if block:
        text = text.split(f"    {block}:\n", 1)[1]
    found = re.search(rf'{name}: "?([^"\n]*)"?', text)
    return found.group(1).strip() if found else ""


def png_shape(path: Path) -> tuple[int, int, int]:
    head = path.read_bytes()[:26]
    width, height = struct.unpack(">II", head[16:24])
    return width, height, head[25]


def main() -> int:
    broken, yours, fine = [], [], []

    def expect(ok: bool, good: str, bad: str, owner: bool = False) -> None:
        (fine if ok else yours if owner else broken).append(good if ok else bad)

    app = ROOT / "SweetRealms"
    project = (ROOT / "project.yml").read_text()
    info = plistlib.loads((app / "Info.plist").read_bytes())
    code = "\n".join(p.read_text() for p in app.glob("*.swift"))

    # In the project
    expect(png_shape(app / "Assets.xcassets/AppIcon.appiconset/SweetRealmsAppIcon.png") == (1024, 1024, 2), "App icon is 1024 x 1024 without transparency", "App icon must be 1024 x 1024 without transparency")
    launch = info.get("UILaunchScreen", {})
    expect(bool(launch.get("UIImageName")) and bool(launch.get("UIColorName")), "Launch screen has the game's colour and name", "Launch screen is empty")
    expect(info.get("ITSAppUsesNonExemptEncryption") is False, "Export compliance is answered", "ITSAppUsesNonExemptEncryption is not set")
    try:
        manifest = plistlib.loads((app / "PrivacyInfo.xcprivacy").read_bytes())
        expect("NSPrivacyAccessedAPITypes" in manifest, "Privacy manifest is a valid property list", "Privacy manifest lists no API reasons")
    except Exception:
        broken.append("Privacy manifest is not a property list")
    expect(not re.search(r"systemUptime|mach_absolute_time|creationDate|modificationDate|volumeAvailableCapacity", code), "No API is used that the privacy manifest does not explain", "An API is used that needs a reason in the privacy manifest")
    shop = set(re.findall(r'"(com\.priyash\.sweetrealms\.(?:coins|diamonds|bundle|lives|premium)\.\w+)"', (app / "StoreManager.swift").read_text()))
    test = json.loads((ROOT / "SweetRealms.storekit").read_text())
    offered = {p["productID"] for p in test["products"]} | {s["productID"] for g in test["subscriptionGroups"] for s in g["subscriptions"]}
    expect(shop == offered and len(shop) == 7, "The seven products match the StoreKit test file", f"Products differ from the StoreKit test file: {sorted(shop ^ offered)}")
    sound = subprocess.run([sys.executable, str(ROOT / "Tools/Audio/validate_audio_pack.py")], capture_output=True, text=True)
    expect(sound.returncode == 0, "Every sound is in the app", "Sounds: " + sound.stdout.strip())
    listing = json.loads((ROOT / "Docs/AppStore/listing.json").read_text())
    for field, limit in LIMITS.items():
        expect(0 < len(listing[field]) <= limit, f"Listing {field}: {len(listing[field])} of {limit} characters", f"Listing {field} is {len(listing[field])} characters, the limit is {limit}")
    privacy = setting(project, "SWEETREALMS_PRIVACY_POLICY_URL")
    expect(privacy.startswith("https://") and privacy in listing["description"] and "stdeula" in listing["description"], "The listing links to the policy and the terms", "The description must link to the same privacy policy as the app, and to the terms")

    support = setting(project, "SWEETREALMS_SUPPORT_URL")
    expect(support == listing.get("support_url") and privacy == listing.get("privacy_policy_url"), "App and listing link to the same support and privacy pages", "The support or privacy link differs between project.yml and listing.json")
    # Yours to supply
    expect(bool(re.search(r"[\w.+-]+@[\w-]+\.\w+", (ROOT / "Docs/AppStore/SUPPORT.md").read_text())), "The support page has an e-mail address", "Support e-mail: put an address into Docs/AppStore/SUPPORT.md; a GitHub page alone needs an account", owner=True)
    expect(bool(setting(project, "DEVELOPMENT_TEAM")), "Developer team is set", "Developer team: set DEVELOPMENT_TEAM in project.yml or choose it in Xcode", True)
    ads = setting(project, "GAD_APPLICATION_IDENTIFIER", "release")
    real = ads.startswith("ca-app-pub-") and "3940256099942544" not in ads
    unit = setting(project, "SWEETREALMS_REWARDED_AD_UNIT_ID")
    if real != bool(unit):
        broken.append("Ads are half set up: both the AdMob app ID and the rewarded unit ID are needed")
    else:
        expect(real, "AdMob is set up", "Ads are off: fine for a first release, or add your AdMob IDs", True)

    for mark, items in (("ok   ", fine), ("YOURS", yours), ("FIX  ", broken)):
        for item in items:
            print(mark, item)
    return 1 if broken else 0


if __name__ == "__main__":
    raise SystemExit(main())
