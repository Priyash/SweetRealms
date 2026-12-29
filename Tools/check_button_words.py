"""Measures the words of every main button with the game's own fonts: they must fit on one line, unshrunk, with air on both sides.
python3 Tools/check_button_words.py"""
import pathlib, sys
from PIL import ImageFont
F = pathlib.Path(__file__).resolve().parent.parent / "SweetRealms/Fonts"
FONT = dict(title="BreeSerif-Regular", price="Overlock-Black", label="AlegreyaSans-ExtraBold")
def width(text, font, points): return ImageFont.truetype(str(F / f"{FONT[font]}.ttf"), 400).getlength(text) * points / 400
# name, words, font, size, width of the button's face, room a picture or sign beside the words takes; all in the button's own units
panel, H = 740, 740 * 443 / 1481
B = [("Power-ups: Equip", "Equip", "title", H * .38, panel * .70, 0), ("Power gems: Play", "Play", "title", H * .38, panel * .70, 0),
     ("Power gems: Start and price", "Start3,200", "price", 58, 492, 78), ("Power-ups: buy a pack", "+3 99,999", "price", 62, 432, 94),
     ("Home: Resume", "Resume", "title", H * .275, panel * .70, 0), ("Daily reward: Tomorrow", "Tomorrow", "title", H * .38, panel * .70, 0), ("Lucky spin: Spin", "Spin", "title", H * .38, panel * .70, 0),
     ("Home: Restart", "Restart", "price", 40, (138 - 1.26 * 42) / 42 * 100, 0), ("Home: Explore", "Explore", "price", 40, (138 - 1.26 * 42) / 42 * 100, 0),
     ("Level card: Play", "Play", "title", 92, 520, 0), ("Level card: name", "Level 150", "title", 84, 400, 0), ("Level card: ribbon", "Select Boosters", "title", 40, 540, 0),
     ("Level card: streak", "4 wins in a row! Next gift at 6", "title", 40, 560, 0), ("Level card: long streak", "12 wins in a row! Three gifts on every board", "title", 40, 560 / .62, 0), ("Level card: Gift", "Gift", "title", 38 * 1.06, 150, 0), ("Level card: price", "3,200", "title", 40 * 1.06, 226, 54),
     ("Inbox: Collect", "Collect", "title", 16 * 1.06, 70, 0), ("Inbox: Collect all", "Collect all", "title", 15 * 1.06, 96, 0), ("Events: Collect", "Collect", "title", 38 * 1.06, 160, 0),
     ("Shop: Value Bundle", "₹9,999.00", "price", 116, 700, 0), ("Shop: card price", "₹9,999.00", "price", 86, 434, 0), ("Shop: Offline", "Offline", "price", 86 * .9, 434, 0), ("Shop: Wait", "Wait", "price", 86 * .9, 434, 0), ("Shop: Soon", "Soon", "price", 86 * .9, 434, 0),
     ("Shop: pass a month", "₹999.00/month", "price", 84, 708, 0), ("Shop: pass a year", "₹9,999.00/year", "price", 84, 708, 0), ("Shop: Manage", "Manage", "price", 92, 848, 0), ("Shop: Watch", "Watch", "price", 84, 434, 0),
     ("Settings: iOS Settings", "Open iOS Settings", "title", 50 * .35 * 1.06, 300 - 74 - 36, 0), ("Settings: Restore Purchases", "Restore Purchases", "title", 50 * .35 * 1.06, 300 - 74 - 36, 0)]
bad = 0
for name, words, font, size, room, beside in B:
    share = (width(words, font, size) + beside) / room; bad += share > 1; print(f"{'ok ' if share <= 1 else 'WIDE'} {share:5.0%}  {name}: {words}")
sys.exit(bad > 0)
