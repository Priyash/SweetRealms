"""Checks the painted pieces before they go into the game.
  python3 Tools/Assets/realm_kit/verify.py          (needs opencv-python-headless and numpy)
For every piece: real transparency, clear corners, a soft edge, no part cut off by the picture's own border,
no stray specks, and at least three pixels for every point it is shown at on an iPhone Pro Max (440 points wide)."""
import cv2, glob, os, sys, numpy as np
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'SweetRealms', 'Assets.xcassets')
U = 440 / 407                    # one page unit on a Pro Max, in points
G, V, P = 436 / 470, 436 / 1132, 436 / 1024   # result panel, violet panel, parchment panel
SHOWN = {                        # widest it is ever shown, in points
 'ResultFrame': 470*G, 'ResultPlate': 218*G, 'ResultRibbon': 386*G, 'ResultFrameTray': 470*G, 'ResultFrameOpen': 470*G, 'ResultPlants': 470*G, 'ResultFoxThree': 210*G, 'ResultFoxTwo': 236*G, 'ResultFoxCall': 262*G, 'ResultFoxTip': 206*G, 'ResultSeal': 124*G, 'ResultFoxOne': 202*G, 'ResultFoxSad': 212*G,
 'ResultHeart': 128*G, 'ResultReplay': 96*G, 'ResultHome': 96*G, 'PanelViolet': 436, 'PanelCollections': 436, 'PanelButton': 300*U, 'PanelBanner': 684*V, 'PanelPedestal': 270*V,
 'PanelCard': 292*P, 'PanelPill': 222*P, 'MenuBar': 432, 'MenuPlate': 316*432/2118, 'NavShop': 232*432/2118, 'NavPowerUps': 236*P, 'NavQuests': 232*432/2118, 'NavCollection': 232*432/2118, 'NavMap': 300*432/2118,
 'HomeLogo': 244*U, 'HomeFox': 252*U, 'HomeRock': 227*U, 'HomeAvatar': 74*U, 'HomeGift': 62*G, 'HomeCrown': 54*U, 'HomeTrophy': 236*P, 'HomeStar': 236*P, 'NavInbox': 54*U,
 'FamilyBloom': 236*P, 'FamilyCrystals': 236*P, 'FamilyArtifacts': 236*P, 'FamilyCompanions': 236*P, 'FamilyRelics': 236*P,
 'CurrencyCoin': 62*G, 'CurrencyHeart': 40, 'CurrencyDiamond': 62*G,
 'SwirlOrb': 300*V, 'StarCrystal': 300*V, 'LightningGem': 300*V, 'BoosterBomb': 300*V, 'HeartlightWrappedJewel': 300*V, 'PrismaticSurge': 300*V,
 'BoosterStarWand': 300*V, 'BoosterMallet': 300*V, 'BoosterBlast': 300*V, 'BoosterShuffle': 300*V, 'BoosterCrate': 300*V, 'BoosterRockets': 300*V, 'BoosterGift': 300*V,
}
CUT = {'ResultPlate', 'ResultFoxOne', 'ResultFoxThree', 'ResultFoxSad', 'ResultFoxTwo', 'ResultFoxCall', 'ResultFoxTip', 'ResultPlants', 'ResultHeart', 'HomeRock'}  # their hidden side lies behind another piece
paths = {os.path.basename(d)[:-9]: [f for f in glob.glob(d + '/*') if f.endswith(('.png', '.jpg'))] for d in glob.glob(ROOT + '/**/*.imageset', recursive=True)}
bad = 0
print(f"{'piece':24}{'pixels':>12}{'shown':>7}{'px/pt':>7}  result")
for name, points in SHOWN.items():
    files = paths.get(name)
    if not files: print(f'{name:24}{"":>26}  MISSING'); bad += 1; continue
    image = cv2.imread(files[0], cv2.IMREAD_UNCHANGED); h, w = image.shape[:2]; notes = []
    if image.shape[2] < 4: notes.append('no transparency')
    else:
        a = image[..., 3]; box = cv2.boundingRect((a > 40).astype(np.uint8))
        if max(a[0, 0], a[0, -1], a[-1, 0], a[-1, -1]) > 40 and name not in CUT: notes.append('corner not clear')
        soft = ((a > 12) & (a < 243)).sum() / max(1, cv2.morphologyEx((a > 128).astype(np.uint8), cv2.MORPH_GRADIENT, np.ones((3, 3), np.uint8)).sum())
        if soft < 0.25: notes.append('hard edge')
        for side, line in (('top', a[0]), ('bottom', a[-1]), ('left', a[:, 0]), ('right', a[:, -1])):
            if (line > 128).mean() > 0.10 and name not in CUT: notes.append(f'cut off at the {side}')
        n, _, stats, _ = cv2.connectedComponentsWithStats((a > 60).astype(np.uint8)); specks = sum(1 for i in range(1, n) if stats[i, 4] < 0.0006 * w * h)
        if specks > 6: notes.append(f'{specks} specks')
    density = w / points if h <= w * 1.2 or name.startswith(('Result', 'Panel')) else h / points
    if density < 2.95: notes.append('too few pixels')
    bad += bool(notes); print(f'{name:24}{w:>6}x{h:<5}{points:>7.0f}{density:>7.1f}  {", ".join(notes) or "ok"}')
print(f'{len(SHOWN) - bad} of {len(SHOWN)} pass'); sys.exit(bool(bad))
