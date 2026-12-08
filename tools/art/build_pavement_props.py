"""Build three pavement props with Blender 4.3+ from the repository root.

    blender -b -t 2 --python-exit-code 1 --python tools/art/build_pavement_props.py
"""

import math
from pathlib import Path
import sys

import bpy
from mathutils import Matrix

sys.path.insert(0, str(Path(__file__).resolve().parent))

import build_street_props as street


DESTINATION = Path(__file__).resolve().parents[2] / "assets/city/market_chowk/pavement"


def folding_signboard(palette):
    steel, clay, cream, charcoal = (palette[key] for key in ("steel", "clay", "cream", "charcoal"))
    pitch = 0.27

    def place_on_leaf(obj, side):
        obj.data.transform(Matrix((
            (1, 0, 0, 0),
            (0, side, -side * pitch, side * 0.346),
            (0, 0, 1, 0),
            (0, 0, 0, 1),
        )))
        if side < 0:
            obj.data.flip_normals()

    for side in (-1, 1):
        for x in (-0.287, 0.287):
            foot = (x, side * 0.34, 0.034)
            apex = (x, side * 0.072, 1.035)
            street.beam("Folding powder-coated leg", foot, apex, 0.047, steel, bevel=0.008)
            street.rounded_panel("Rubber ground shoe", (x, side * 0.335, 0.022),
                                 (0.081, 0.11, 0.044), 0.018, charcoal, bevel=0.005)
        for name, size, depth, z, finish in (
            ("Terracotta board frame", (0.527, 0.043, 0.715), 0, 0.61, clay),
            ("Enamel inlay", (0.469, 0.012, 0.658), 0.025, 0.61, cream),
            ("Dark enamel face", (0.443, 0.008, 0.629), 0.033, 0.61, charcoal),
        ):
            panel = street.rounded_panel(name, (0, depth, z), size, 0.024,
                                         finish, axis="Y", bevel=0.008)
            place_on_leaf(panel, side)
        for word, z, size in (("MARKET", 0.735, 0.092), ("CHOWK", 0.624, 0.102)):
            lettering = street.text_mesh("Painted sign lettering", word,
                                         (0, side * (0.394 - pitch * z), z), size, cream)
            lettering.rotation_euler = (math.pi / 2 - math.atan(pitch), 0, math.pi if side > 0 else 0)
        arrow = [(-0.118, 0.475), (-0.004, 0.475), (-0.004, 0.453),
                 (0.08, 0.494), (-0.004, 0.535), (-0.004, 0.513), (-0.118, 0.513)]
        badge = street.prism("Painted directional arrow", arrow, 0.043, 0.047, "Y", clay)
        place_on_leaf(badge, side)

    for x in (-0.289, 0.289):
        hinge = [(math.cos(math.tau * index / 12) * 0.078,
                  1.017 + math.sin(math.tau * index / 12) * 0.038) for index in range(12)]
        street.prism("Top hinge case", hinge, x - 0.035, x + 0.035, "X", steel, bevel=0.006)
        x_out = x + math.copysign(0.036, x)
        pin = [(math.cos(math.tau * index / 10) * 0.023,
                1.017 + math.sin(math.tau * index / 10) * 0.023) for index in range(10)]
        street.prism("Hinge pin head", pin, x_out - 0.002, x_out + 0.002, "X", cream)
        street.beam("Folding stop linkage", (x, -0.225, 0.50),
                    (x, 0.22, 0.444), 0.026, steel, bevel=0.004)


def street_bench(palette):
    steel, wood, light_wood, cream = (palette[key] for key in ("steel", "wood", "light_wood", "cream"))
    feet_and_seat = [
        (-0.273, 0), (-0.158, 0), (-0.123, 0.035), (-0.139, 0.315),
        (0.124, 0.365), (0.154, 0.272), (0.174, 0.025), (0.218, 0),
        (0.322, 0), (0.347, 0.025), (0.286, 0.052), (0.237, 0.383),
        (0.206, 0.441), (-0.139, 0.446), (-0.238, 0.377), (-0.242, 0.049),
        (-0.293, 0.024),
    ]
    for x in (-0.665, 0.665):
        street.prism("Cast side frame", feet_and_seat, x - 0.043, x + 0.043,
                     "X", steel, bevel=0.012)
        street.beam("Raked backrest support", (x, -0.161, 0.344),
                    (x, -0.299, 0.827), 0.045, steel)
    for x in (-0.665, 0, 0.665):
        street.beam("Armrest upright", (x, 0.138, 0.443), (x, 0.146, 0.624),
                    0.036, steel, bevel=0.007)
        arm_finish = [(-0.164, 0.58), (-0.075, 0.626), (0.127, 0.638),
                      (0.184, 0.62), (0.185, 0.598), (0.14, 0.588),
                      (-0.067, 0.576), (-0.168, 0.551)]
        street.prism("Rounded accessible armrest", arm_finish, x - 0.034, x + 0.034,
                     "X", steel, bevel=0.009)
    for y, finish in zip((-0.166, -0.061, 0.046, 0.152, 0.259),
                         (wood, light_wood, wood, wood, light_wood)):
        street.rounded_panel("Oiled timber seat slat", (0, y, 0.435),
                             (1.67, 0.101, 0.055), 0.023, finish, bevel=0.01)
    for z, y, finish in ((0.684, -0.241, wood), (0.815, -0.276, light_wood)):
        street.rounded_panel("Oiled timber back slat", (0, y, z),
                             (1.67, 0.05, 0.118), 0.027, finish, axis="Y", bevel=0.013)
        for x in (-0.665, 0.665):
            street.circle_badge("Flush frame fastener", x, y + 0.026, z, 0.013, steel, sides=8)
    street.beam("Recessed stretcher", (-0.67, -0.112, 0.322),
                (0.67, -0.112, 0.322), 0.059, steel)
    street.rounded_panel("Recessed cream foundry tag", (0.718, -0.247, 0.823),
                         (0.062, 0.012, 0.027), 0.009, cream, axis="Y", bevel=0.002)


def curb_ramp(palette):
    concrete, curb, ochre, joint = (palette[key] for key in ("concrete", "curb", "ochre", "joint"))
    width, wing = 0.60, 1.35
    kerb_top, roadway = 0.148, 0.008
    landing_start, road_edge = -0.27, 1.53

    def riser(y):
        return kerb_top - (y - landing_start) * (kerb_top - roadway) / (road_edge - landing_start)

    street.prism("Full-width sidewalk landing",
                [(-wing, -1.62), (wing, -1.62), (wing, landing_start), (-wing, landing_start)],
                0, kerb_top, "Z", concrete)
    street.prism("Central access slope",
                 [(landing_start, 0), (road_edge, 0), (road_edge, roadway), (landing_start, kerb_top)],
                 -width, width, "X", concrete)
    for sign in (-1, 1):
        x_inner, x_outer = sign * width, sign * wing
        # A diagonal flare meets the level curb block and the central ramp without a vertical step.
        street.solid("Sloped sidewalk flare", [
            (x_inner, landing_start, 0), (x_outer, landing_start, 0), (x_inner, road_edge, 0),
            (x_inner, landing_start, kerb_top), (x_outer, landing_start, kerb_top),
            (x_inner, road_edge, roadway),
        ], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], concrete)
        street.solid("Level curb flank", [
            (x_outer, landing_start, 0), (x_outer, road_edge, 0), (x_inner, road_edge, 0),
            (x_outer, landing_start, kerb_top), (x_outer, road_edge, kerb_top), (x_inner, road_edge, roadway),
        ], [(0, 2, 1), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)], curb)

    field_start, field_end = 0.97, 1.43
    field_profile = [
        (field_start, riser(field_start) - 0.002), (field_end, riser(field_end) - 0.002),
        (field_end, riser(field_end) + 0.006), (field_start, riser(field_start) + 0.006),
    ]
    street.prism("Yellow tactile warning tile", field_profile, -0.565, 0.565, "X", ochre, bevel=0.002)
    for row in range(4):
        y = 1.025 + row * 0.115
        for column in range(10):
            x = -0.489 + column * 0.109
            vertices = []
            for radius, top in ((0.024, 0.004), (0.017, 0.012)):
                for index in range(8):
                    angle = math.tau * index / 8
                    vertex_y = y + radius * math.sin(angle)
                    vertices.append((x + radius * math.cos(angle), vertex_y, riser(vertex_y) + top))
            faces = [tuple(reversed(range(8))), tuple(range(8, 16))]
            faces.extend((index, (index + 1) % 8, (index + 1) % 8 + 8, index + 8) for index in range(8))
            street.solid("Truncated tactile dome", vertices, faces, ochre)
    for y in (-1.19, -0.74):
        street.rounded_panel("Shallow scoring joint", (0, y, kerb_top - 0.001),
                             (2.64, 0.013, 0.004), 0.005, joint)


def main():
    DESTINATION.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    street.DESTINATION = DESTINATION
    palette = {
        "steel": street.paint("Graphite powder coat", "34464B", metallic=0.18),
        "clay": street.paint("Terracotta", "AB523E"),
        "cream": street.paint("Enamel cream", "F4E4BF"),
        "charcoal": street.paint("Dark enamel", "263638"),
        "wood": street.paint("Warm timber", "986545"),
        "light_wood": street.paint("Oiled timber", "A8724D"),
        "concrete": street.paint("Warm concrete", "ABA498", roughness=0.92),
        "curb": street.paint("Dressed curb stone", "958C7D", roughness=0.91),
        "ochre": street.paint("Ochre tactile pavers", "DAA347", roughness=0.92),
        "joint": street.paint("Scoring line", "777164", roughness=0.98),
    }
    street.export_asset("folding_market_signboard", folding_signboard, palette)
    street.export_asset("street_bench", street_bench, palette)
    street.export_asset("accessible_curb_ramp", curb_ramp, palette)


if __name__ == "__main__":
    main()
