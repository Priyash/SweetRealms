"""Collects the App Store pictures of a test run: python3 Tools/store_screenshots.py EXPORTED_ATTACHMENTS OUT_FOLDER
Apple wants them without transparency and in an exact size, so each one is saved as JPEG and measured."""
import json, pathlib, re, shutil, subprocess, sys
SIZES = {(1320, 2868), (1290, 2796), (1260, 2736)}   # the 6.9-inch iPhones

def names(manifest: list) -> dict[str, str]:
    """Exported file -> "1-home", for the pictures made for the App Store."""
    found = {}
    for test in manifest:
        for item in test.get("attachments", []):
            match = re.match(r"store-([\w-]+?)(?:_\d+_[0-9A-Fa-f-]{36})?(?:\.\w+)?$", item.get("suggestedHumanReadableName", ""))
            if match: found[item["exportedFileName"]] = match[1]
    return found

def main() -> int:
    source, out = map(pathlib.Path, sys.argv[1:3]); out.mkdir(parents=True, exist_ok=True); wrong = 0
    pictures = names(json.loads((source / "manifest.json").read_text()))
    for file, name in sorted(pictures.items(), key=lambda p: p[1]):
        target = out / f"{name}.jpg"
        subprocess.run(["sips", "-s", "format", "jpeg", "-s", "formatOptions", "95", str(source / file), "--out", str(target)], check=True, stdout=subprocess.DEVNULL)
        text = subprocess.run(["sips", "-g", "pixelWidth", "-g", "pixelHeight", str(target)], check=True, capture_output=True, text=True).stdout
        size = tuple(int(n) for n in re.findall(r"pixel(?:Width|Height): (\d+)", text)); good = size in SIZES; wrong += not good
        print("ok   " if good else "SIZE ", name, *size)
    print(len(pictures), "pictures")
    return 1 if wrong or not pictures else 0

if __name__ == "__main__": sys.exit(main())
