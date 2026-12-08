"""Rebuild the original modular Market Chowk shopfront and wall sign.

Run: blender -b --python tools/art/build_frontage_props.py
Pass -- --preview-dir <directory> after the script for studio renders.
Measurements are metres. Both assets face Blender +Y / Godot -Z.
"""
import argparse
import math
import sys
from pathlib import Path

import bpy

# Blender invokes scripts without adding their directory to the import path.
sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_market_props import PropMesh, render

OUTPUT = Path(__file__).resolve().parents[2] / "assets/city/market_chowk/frontage"

CREAM = "EACB93"
PLASTER = "CD9F71"
PLASTER_DARK = "B8865C"
TEAL = "2F706D"
TEAL_DARK = "264B47"
TEAL_LIGHT = "51948A"
RUST = "A45B44"
BRICK = "B96F53"
GOLD = "E4B85D"
BRASS = "B1874F"
CONCRETE = "8A7E6E"
STONE = "9F927F"
IRON = "444541"
STEEL = ("54706E", "5F7F7C", "577774", "638481")


def face(mesh, y, points, color):
    """Add a plaque or metal detail in the front plane."""
    mesh.add([(x, y, z) for x, z in points], [tuple(range(len(points)))], color)


def shutter_slats(mesh):
    left, right = -1.157, 1.157
    step = 0.102
    for index in range(20):
        z = 0.158 + index * step
        # The rolled hinge lip casts a thin shadow under each lighter slat.
        profile = ((0.064, z), (0.088, z + 0.015), (0.094, z + 0.034),
                   (0.085, z + 0.063), (0.067, z + step))
        for edge, (bottom, top) in enumerate(zip(profile, profile[1:])):
            vertices = [(left, *bottom), (left, *top), (right, *top), (right, *bottom)]
            color = IRON if edge == 0 else STEEL[(index + (edge == 1)) % len(STEEL)]
            mesh.add(vertices, [(0, 1, 2, 3)], color)


def padlock(mesh):
    for side in (-1, 1):
        mesh.board((side * 0.036, 0.126, 0.183), (0.015, 0.033, 0.062), BRASS, 0.005)
    arch = []
    for step in range(9):
        angle = math.pi * step / 8
        arch.append((0.045 * math.cos(angle), 0.207 + 0.045 * math.sin(angle)))
        arch.append((0.030 * math.cos(angle), 0.207 + 0.030 * math.sin(angle)))
    for index in range(0, len(arch) - 2, 2):
        face(mesh, 0.149, [arch[index], arch[index + 1], arch[index + 3], arch[index + 2]], BRASS)
        face(mesh, 0.113, [arch[index + 2], arch[index + 3], arch[index + 1], arch[index]], BRASS)
    mesh.board((0, 0.145, 0.177), (0.109, 0.053, 0.072), GOLD, 0.013)
    face(mesh, 0.172, [(-0.008, 0.16), (-0.01, 0.186), (0.01, 0.186), (0.008, 0.16)], IRON)


def decorative_tiles(mesh, x):
    for row in range(3):
        for column in (-1, 1):
            tile_x = x + column * 0.062
            z = 0.11 + row * 0.102
            color = BRICK if (row + (column > 0)) % 2 else RUST
            mesh.board((tile_x, 0.159, z), (0.112, 0.04, 0.095), color, 0.008)
    for z in (0.401, 2.085, 2.176):
        mesh.board((x, 0.165, z), (0.31, 0.07, 0.048), BRASS, 0.008)
    # A recessed pilaster stripe gives repeat instances a consistent rhythm.
    mesh.board((x, 0.151, 1.238), (0.124, 0.013, 1.55), PLASTER_DARK, 0.005)


def shopfront():
    mesh = PropMesh()
    # A shallow infill piece mounts against a wall. The visible shutter is inset.
    mesh.board((0, -0.136, 1.385), (3.12, 0.10, 2.77), PLASTER_DARK, 0.018)
    for side in (-1, 1):
        x = side * 1.365
        mesh.board((x, -0.008, 1.385), (0.41, 0.325, 2.77), PLASTER, 0.021)
        decorative_tiles(mesh, x)
        mesh.board((x, 0.125, 0.045), (0.443, 0.242, 0.09), CONCRETE, 0.018)
        mesh.board((side * 1.169, 0.055, 1.174), (0.079, 0.076, 2.13), TEAL_DARK, 0.012)
        mesh.board((side * 1.186, 0.100, 1.174), (0.028, 0.021, 2.13), TEAL_LIGHT, 0.007)
    mesh.board((0, 0.034, 0.028), (2.37, 0.416, 0.056), CONCRETE, 0.012)
    mesh.board((0, 0.057, 0.062), (2.37, 0.342, 0.028), STONE, 0.008)
    mesh.board((0, 0.042, 0.113), (2.37, 0.125, 0.09), TEAL_DARK, 0.008)
    shutter_slats(mesh)
    mesh.board((0, 0.103, 0.155), (2.315, 0.042, 0.073), TEAL_DARK, 0.006)
    padlock(mesh)

    # Rounded roller cover, two mounting studs, and a neutral wall face for a sign.
    mesh.board((0, 0.078, 2.187), (2.46, 0.205, 0.224), TEAL, 0.038)
    mesh.board((0, 0.176, 2.16), (2.35, 0.039, 0.036), TEAL_LIGHT, 0.008)
    mesh.board((0, -0.007, 2.494), (3.12, 0.321, 0.424), PLASTER, 0.016)
    mesh.board((0, 0.15, 2.504), (2.48, 0.028, 0.345), PLASTER_DARK, 0.022)
    mesh.board((0, 0.026, 2.748), (3.186, 0.421, 0.087), RUST, 0.019)
    mesh.board((0, 0.219, 2.716), (3.153, 0.046, 0.022), GOLD, 0.004)
    for side in (-1, 1):
        for z in (2.404, 2.614):
            mesh.board((side * 0.912, 0.176, z), (0.053, 0.015, 0.052), BRASS, 0.009)
    return mesh.object("Shuttered Shopfront")


def floral_badge(mesh, x, z):
    # Four painted rhombi and a round rivet read clearly on the sign at distance.
    for angle in (0, math.pi / 2, math.pi, 3 * math.pi / 2):
        points = []
        for u, v in [(0.018, 0), (0.054, 0.026), (0.089, 0), (0.054, -0.026)]:
            points.append((x + math.cos(angle) * u - math.sin(angle) * v,
                           z + math.sin(angle) * u + math.cos(angle) * v))
        face(mesh, 0.088, points, GOLD)
    mesh.board((x, 0.087, z), (0.024, 0.008, 0.024), CREAM, 0.006)


def storefront_sign():
    mesh = PropMesh()
    for side in (-1, 1):
        mesh.board((side * 0.886, -0.018, 0.225), (0.1, 0.115, 0.271), IRON, 0.015)
    mesh.board((0, 0.012, 0.229), (2.212, 0.118, 0.424), RUST, 0.034)
    mesh.board((0, 0.068, 0.229), (2.104, 0.032, 0.354), TEAL_DARK, 0.028)
    mesh.board((0, 0.084, 0.074), (1.814, 0.018, 0.017), GOLD, 0.004)
    mesh.board((0, 0.084, 0.386), (1.814, 0.018, 0.017), GOLD, 0.004)
    for side in (-1, 1):
        floral_badge(mesh, side * 0.915, 0.23)
    mesh.lettering("CHOWK", (0, 0.087, 0.257), 1.34, CREAM, 0.241)
    mesh.lettering("GENERAL STORE", (0, 0.087, 0.135), 1.4, GOLD, 0.103)
    # A narrow drip edge lifts the silhouette from the building surface.
    mesh.board((0, 0.028, 0.445), (2.218, 0.134, 0.022), TEAL, 0.005)
    # The model origin is at its bottom edge. A mounting offset belongs to each scene.
    for vert in mesh.verts:
        if vert[2] < 0:
            raise ValueError("Sign geometry must not extend below its pivot")
    ground = min(vert[2] for vert in mesh.verts)
    mesh.verts = [(x, y, (z - ground) * 0.875) for x, y, z in mesh.verts]
    return mesh.object("Storefront Sign")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview-dir", type=Path)
    flags = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    args = parser.parse_args(flags)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for name, build in (("shuttered_shopfront", shopfront), ("storefront_sign", storefront_sign)):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obj = build()
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.context.view_layer.update()
        obj.data.calc_loop_triangles()
        print(f"{name}: {len(obj.data.loop_triangles)} triangles, dimensions {tuple(obj.dimensions)}")
        bpy.ops.export_scene.gltf(filepath=str(OUTPUT / f"{name}.glb"), use_selection=True)
        if args.preview_dir:
            render(obj, name, args.preview_dir.resolve())


if __name__ == "__main__":
    main()
