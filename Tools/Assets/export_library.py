"""Copies every picture the app uses into Art/Library, sorted into folders, with a contact sheet for each.
The app reads SweetRealms/Assets.xcassets; Art/Library is for people. Run again after changing art.
python Tools/Assets/export_library.py"""
import os, glob, shutil, cv2, numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'); CAT = f'{ROOT}/SweetRealms/Assets.xcassets'; OUT = f'{ROOT}/Art/Library'
def folder(group, name):
    group = group.replace('.spriteatlas', '')
    if group == 'Board': return 'Boards'
    if group == 'World': return 'World/' + next((k for k in ('Emerald', 'Crystal', 'Celestial') if k in name), 'Shared')
    return group
def main():
    shutil.rmtree(OUT, ignore_errors=True); groups = {}
    for d in sorted(glob.glob(f'{CAT}/**/*.imageset', recursive=True)):
        name = os.path.basename(d)[:-9]; rel = os.path.relpath(os.path.dirname(d), CAT); g = folder(rel if rel != '.' else 'General', name)
        for f in sorted(os.listdir(d)):
            if f.endswith('.json'): continue
            os.makedirs(f'{OUT}/{g}', exist_ok=True); shutil.copy(f'{d}/{f}', f'{OUT}/{g}/{f}'); groups.setdefault(g, []).append(f)
    lines = ['# Art library', '', 'Every picture in the app, as separate files. Made by `Tools/Assets/export_library.py`; edit the originals in `SweetRealms/Assets.xcassets`, then run it again.', '', '| Folder | Pictures |', '|---|---|']
    for g, files in sorted(groups.items()):
        lines.append(f'| [{g}]({g.replace(" ", "%20")}) | {len(files)} |'); tiles = []
        for f in files:
            im = cv2.imread(f'{OUT}/{g}/{f}', -1)
            if im is None or len(tiles) >= 60: continue
            if im.ndim == 2: im = cv2.cvtColor(im, cv2.COLOR_GRAY2BGR)
            k = 184 / max(im.shape[:2]); im = cv2.resize(im, (max(1, int(im.shape[1] * k)), max(1, int(im.shape[0] * k))), interpolation=cv2.INTER_AREA); t = np.full((216, 200, 3), (74, 42, 58), np.uint8); a = im[..., 3:].astype(np.float32) / 255 if im.shape[2] == 4 else 1
            y, x = (192 - im.shape[0]) // 2 + 4, (200 - im.shape[1]) // 2; t[y:y + im.shape[0], x:x + im.shape[1]] = im[..., :3] * a + t[y:y + im.shape[0], x:x + im.shape[1]] * (1 - a)
            cv2.putText(t, os.path.splitext(f)[0][:26], (6, 210), 0, .36, (235, 225, 235), 1, cv2.LINE_AA); tiles.append(t)
        if tiles:
            n = min(8, len(tiles)); tiles += [np.full((216, 200, 3), (74, 42, 58), np.uint8)] * (-len(tiles) % n); cv2.imwrite(f'{OUT}/{g}/_sheet.jpg', np.vstack([np.hstack(tiles[i:i + n]) for i in range(0, len(tiles), n)]), [cv2.IMWRITE_JPEG_QUALITY, 86])
    open(f'{OUT}/README.md', 'w').write('\n'.join(lines) + '\n'); print(sum(map(len, groups.values())), 'pictures in', len(groups), 'folders')
if __name__ == '__main__': main()
