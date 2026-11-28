#!/usr/bin/env python3
"""Render a QML file offscreen to PNG:  qmlshot.py file.qml out.png [w h wait_ms] [-I importdir]... [-P name=value]..."""
import os, sys
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")
from PySide6.QtCore import QUrl, QTimer, QCoreApplication
from PySide6.QtGui import QGuiApplication
from PySide6.QtQuick import QQuickView

args = sys.argv[1:]
imports, props, pos = [], {}, []
i = 0
while i < len(args):
    if args[i] == "-I": imports.append(args[i + 1]); i += 2
    elif args[i] == "-P": k, v = args[i + 1].split("=", 1); props[k] = v; i += 2
    else: pos.append(args[i]); i += 1
qml, out = pos[0], pos[1]
w = int(pos[2]) if len(pos) > 2 else 1280; h = int(pos[3]) if len(pos) > 3 else 720; wait = int(pos[4]) if len(pos) > 4 else 600
app = QGuiApplication(sys.argv[:1])
view = QQuickView()
for d in imports: view.engine().addImportPath(d)
view.setResizeMode(QQuickView.SizeRootObjectToView)
view.resize(w, h)
errors = []
view.engine().warnings.connect(lambda ws: errors.extend(x.toString() for x in ws))
view.setSource(QUrl.fromLocalFile(os.path.abspath(qml)))
if view.status() != QQuickView.Ready:
    print("QML ERRORS:"); [print(" ", e.toString()) for e in view.errors()]; print("\n".join(errors)); sys.exit(2)
root = view.rootObject()
for k, v in props.items():
    try: root.setProperty(k, int(v))
    except ValueError: root.setProperty(k, v)
view.show()
def grab():
    img = view.grabWindow(); img.save(out); print("saved", out, img.width(), img.height()); QCoreApplication.quit()
QTimer.singleShot(wait, grab)
app.exec()
if errors: print("WARNINGS:"); print("\n".join(errors))
