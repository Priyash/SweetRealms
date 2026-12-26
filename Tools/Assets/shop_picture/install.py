"""Puts the layers of the shop picture into the catalog: python install.py LAYERS_DIR ../../../SweetRealms/Assets.xcassets"""
import glob, json, os, shutil, sys
src, cat = sys.argv[1:3]
for f in sorted(glob.glob(f'{src}/*.*')):
    n, e = os.path.splitext(os.path.basename(f)); d = f'{cat}/{"Storybook" if n.startswith("Currency") else "Shop"}/{n}.imageset'; shutil.rmtree(d, ignore_errors=True); os.makedirs(d); shutil.copy(f, f'{d}/{n}{e}')
    json.dump({"images": [{"filename": n + e, "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(f'{d}/Contents.json', 'w'), indent=2)
