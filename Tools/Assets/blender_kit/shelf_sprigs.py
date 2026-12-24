"""Leaves, blossoms and a few crystals that grow over the ends of the booster shelf. Usage: python shelf_sprigs.py OUT.png"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from play_magic import *
def sprig():
    from random import Random
    r = Random(9)
    for i in range(30): a = r.uniform(-.5, 2.5); L = r.uniform(.42, .74); leaf(-.42 + r.gauss(0, .16), -.34 + r.gauss(0, .10), L, L * .32, a, r.uniform(0, .22), shade_leaf(r.randrange(3)), .10)
    for x, y, s, c in ((-.42, -.20, .34, ((.70, .05, .52), (1, .55, .90))), (.10, -.46, .24, ((.30, .07, .70), (.80, .62, 1))), (-.80, .22, .20, ((.06, .10, .62), (.40, .56, 1))), (.46, -.30, .15, ((.86, .05, .34), (1, .60, .78)))): blossom(x, y, s, .45, r.uniform(0, 1), c)
reset(900, 720, 2.3, 48); sprig(); render(sys.argv[1])
