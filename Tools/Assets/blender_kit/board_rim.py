"""The board's outline as a real moulding: rose pearl on top, a plum edge under it for thickness. python board_rim.py OUT_DIR
Same field as board_panel.py: 8.96 cells across, the grid from -4 to 4."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from kit import *
def rim():
    pearl = once('pearlrose', lambda: mat('pearlrose', (1, .60, .82), .18, .20, 1, .42, (1, .52, .80))); plum = once('plumedge', lambda: mat('plumedge', (.26, .05, .34), .3, .30, .8, .10, (.5, .1, .6))); light = once('lightline', lambda: mat('lightline', (1, .92, .96), 0, .2, 1, 1.0, (1, .90, .95)))
    def loop(d, r, z, dy=0): return [(x, y + dy, z) for x, y in rrect(8 + 2 * d, 8 + 2 * d, r, 24)]
    tube(loop(.175, .47, -.06, -.075), .085, plum, closed=True); tube(loop(.175, .47, -.03, -.035), .080, plum, closed=True)
    tube(loop(.165, .46, .05), .072, pearl, closed=True); tube(loop(.180, .475, .115, .006), .014, light, closed=True)
if __name__ == '__main__':
    size = int(os.environ.get('SIZE', 2048)); reset(size, span=8.96, samples=int(os.environ.get('SPP', 24)))
    for l in [o for o in bpy.data.objects if o.type == 'LIGHT']: l.location *= 2.2; l.data.energy *= 5
    rim(); render(sys.argv[1] + '/BoardRim.png'); print('rendered BoardRim')
