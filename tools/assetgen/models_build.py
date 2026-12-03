"""Erzeugt alle Modell-Szenen und Vorschaubilder.

    python tools/assetgen/models_build.py

Szenen:   scenes/items/finds/<id>.tscn, scenes/items/tools/<id>.tscn, scenes/items/robbie.tscn
Vorschau: tools/assetgen/previews/*.png
"""
import os
from modelkit import write_tscn, render

# Fundstücke mit Kenney-Modell (CC0): scenes/items/finds/<id>.tscn instanziert die .glb
KENNEY_FINDS = {"bottle", "can", "toy_car", "lego"}
from models_finds import finds
from models_tools import tools, robbie

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))


def main():
    out_finds = os.path.join(ROOT, "scenes", "items", "finds")
    out_tools = os.path.join(ROOT, "scenes", "items", "tools")
    out_prev = os.path.join(HERE, "previews")
    for d in (out_finds, out_tools, out_prev):
        os.makedirs(d, exist_ok=True)
    f, t, r = finds(), tools(), robbie()
    for m in f:
        if m.name in KENNEY_FINDS:
            continue   # diese Fundstücke nutzen Kenney-Modelle (Szene von Hand, nicht überschreiben)
        write_tscn(m, os.path.join(out_finds, f"{m.name}.tscn"))
    for m in t:
        write_tscn(m, os.path.join(out_tools, f"{m.name.lower()}.tscn"))
    write_tscn(r, os.path.join(ROOT, "scenes", "items", "robbie.tscn"))
    render(f, os.path.join(out_prev, "finds.png"), cols=5)
    render(t + [r], os.path.join(out_prev, "tools.png"), cols=4, view=(15, -65))
    print(f"{len(f)} Funde, {len(t)} Werkzeuge, 1 Robbie geschrieben.")


if __name__ == "__main__":
    main()
