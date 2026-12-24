"""The chest that holds every booster. Usage: python booster_chest.py OUT.png"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from market import *
reset(640, 640, 2.45, 48); b = objs(); chest(0, 'all', False); place(b, 0, 0, 0, .98); render(sys.argv[1])
