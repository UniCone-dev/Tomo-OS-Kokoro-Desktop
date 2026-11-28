"""Verify Plasma-theme 9-patch elements with Qt's SVG renderer (the same renderer Plasma uses)."""
import os, sys, glob
os.environ["QT_QPA_PLATFORM"] = "offscreen"
from PySide6.QtSvg import QSvgRenderer
from PySide6.QtGui import QGuiApplication, QPainter, QImage, QColor
from PySide6.QtCore import QRectF
app = QGuiApplication([])
root = sys.argv[1]
bad = 0
PARTS = ["topleft", "top", "topright", "left", "center", "right", "bottomleft", "bottom", "bottomright"]
def close(a, b): return abs(a - b) < 0.02
for f in sorted(glob.glob(os.path.join(root, "**", "*.svg"), recursive=True)):
    rel = os.path.relpath(f, root)
    if rel.endswith("clock.svg"): continue
    r = QSvgRenderer(f)
    if not r.isValid(): print("INVALID", rel); bad += 1; continue
    import re
    ids = set(re.findall(r'\bid="([^"]+)"', open(f).read()))
    prefixes = sorted({i[:-len("topleft")] for i in ids if i.endswith("topleft") and not i.endswith("shadow-topleft") and "mask-" not in i})
    for pre in prefixes:
        sz = {p: r.boundsOnElement(pre + p) for p in PARTS}
        R = sz["topleft"].width()
        E = sz["center"].width()
        okc = all(close(sz[c].width(), R) and close(sz[c].height(), R) for c in ("topleft", "topright", "bottomleft", "bottomright"))
        oke = (close(sz["top"].width(), E) and close(sz["top"].height(), R) and close(sz["bottom"].width(), E) and close(sz["bottom"].height(), R)
               and close(sz["left"].height(), E) and close(sz["left"].width(), R) and close(sz["right"].height(), E) and close(sz["right"].width(), R))
        if not (okc and oke and close(R, round(R))):
            print("BAD", rel, repr(pre), {k: (round(v.width(), 2), round(v.height(), 2)) for k, v in sz.items()}); bad += 1
        if (pre + "hint-stretch-borders") not in ids and "dialogs" in rel + "widgets/background" and False: pass
        for mk in ("mask-topleft",):
            if pre + mk not in ids and "viewitem" not in rel and "menubar" not in rel and "tasks" not in rel and pre not in ("thick-",):
                print("note: no mask for", rel, repr(pre))
print("theme problems:", bad)
sys.exit(1 if bad else 0)
