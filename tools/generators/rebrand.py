#!/usr/bin/env python3
"""Rename the whole pack:  python3 rebrand.py <folder> <OldName> <NewName>
Replaces OldName/oldname/OLDNAME inside text files and renames files/folders that contain it.
(Logo wordmark text is baked into SVG paths - re-run build_all.py --name NewName --kanji ... to regenerate it.)"""
import os, sys
TEXT = (".sh", ".css", ".svg", ".theme", ".md", ".txt", ".xml", ".plymouth", ".script", ".list", ".py", ".example", ".desktop", "")
def rebrand(root, old, new):
    pairs = [(old, new), (old.lower(), new.lower()), (old.upper(), new.upper())]
    for dp, dn, fn in os.walk(root):
        for f in fn:
            p = os.path.join(dp, f)
            if f.lower().endswith(TEXT) and not f.lower().endswith((".png", ".jpg", ".jpeg")):
                try:
                    s = open(p, encoding="utf-8").read()
                except Exception:
                    continue
                t = s
                for a, b in pairs: t = t.replace(a, b)
                if t != s: open(p, "w", encoding="utf-8").write(t)
    # rename deepest first
    for dp, dn, fn in os.walk(root, topdown=False):
        for nm in fn + dn:
            new_nm = nm
            for a, b in pairs: new_nm = new_nm.replace(a, b)
            if new_nm != nm:
                src, dst = os.path.join(dp, nm), os.path.join(dp, new_nm)
                if os.path.exists(dst) and os.path.isfile(dst): os.remove(dst)
                os.rename(src, dst)
if __name__ == "__main__":
    rebrand(sys.argv[1], sys.argv[2], sys.argv[3]); print("renamed", sys.argv[2], "->", sys.argv[3])
