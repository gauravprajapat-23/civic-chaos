"""Build the Market Chowk streetscape props with Blender 4.3+.

From the project root:
    blender -b -t 2 --python tools/art/build_street_props.py

The scene uses metres and a ground-level origin. The front faces Blender +Y,
which the glTF exporter maps to -Z in Godot.
"""

import math
from pathlib import Path

import bpy
from mathutils import Vector


DESTINATION = Path(__file__).resolve().parents[2] / "assets/city/market_chowk/street"


def paint(name, hex_value, roughness=0.72, metallic=0.0):
    def srgb_to_linear(value):
        return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4

    color = tuple(
        srgb_to_linear(int(hex_value[index:index + 2], 16) / 255)
        for index in (0, 2, 4)
    ) + (1.0,)
    material = bpy.data.materials.new(name)
    material.diffuse_color = color
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Metallic"].default_value = metallic
    return material


def solid(name, vertices, faces, material, bevel=0.0, segments=1):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(material)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    if bevel:
        edge = obj.modifiers.new("Soft powder-coated edges", "BEVEL")
        edge.width = bevel
        edge.segments = segments
        edge.angle_limit = math.radians(24)
        bpy.ops.object.modifier_apply(modifier=edge.name)
        normals = obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
        normals.keep_sharp = True
        bpy.ops.object.modifier_apply(modifier=normals.name)
    obj.select_set(False)
    return obj


def prism(name, profile, start, end, axis, material, bevel=0.0, segments=1):
    def at(distance, point):
        first, second = point
        if axis == "X":
            return distance, first, second
        if axis == "Y":
            return first, distance, second
        return first, second, distance

    size = len(profile)
    vertices = [at(distance, point) for distance in (start, end) for point in profile]
    faces = [tuple(reversed(range(size))), tuple(range(size, 2 * size))]
    faces.extend(
        (index, (index + 1) % size, (index + 1) % size + size, index + size)
        for index in range(size)
    )
    return solid(name, vertices, faces, material, bevel, segments)


def chamfered_rect(x, y, width, depth, corner):
    left, right = x - width / 2, x + width / 2
    rear, front = y - depth / 2, y + depth / 2
    return [
        (left + corner, rear), (right - corner, rear), (right, rear + corner),
        (right, front - corner), (right - corner, front), (left + corner, front),
        (left, front - corner), (left, rear + corner),
    ]


def rounded_panel(name, center, size, corner, material, axis="Z", bevel=0.0, segments=1):
    x, y, z = center
    width, depth, height = size
    if axis == "Y":
        return prism(name, chamfered_rect(x, z, width, height, corner),
                     y - depth / 2, y + depth / 2, "Y", material, bevel, segments)
    return prism(name, chamfered_rect(x, y, width, depth, corner),
                 z - height / 2, z + height / 2, "Z", material, bevel, segments)


def beam(name, first, second, width, material, bevel=0.006):
    start, end = Vector(first), Vector(second)
    direction = (end - start).normalized()
    reference = Vector((0.0, 1.0, 0.0)) if abs(direction.y) < 0.95 else Vector((0.0, 0.0, 1.0))
    right = direction.cross(reference).normalized()
    up = right.cross(direction)
    vertices = [
        tuple(point + right * u + up * v)
        for point in (start, end)
        for u, v in ((-width / 2, -width / 2), (width / 2, -width / 2),
                     (width / 2, width / 2), (-width / 2, width / 2))
    ]
    return solid(name, vertices, [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
                                  (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)],
                 material, bevel)


def text_mesh(name, label, center, size, material):
    curve = bpy.data.curves.new(name, "FONT")
    curve.body = label
    curve.size = size
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    curve.resolution_u = 2
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.location = center
    obj.rotation_euler = (math.pi / 2, 0.0, math.pi)
    curve.materials.append(material)
    return obj


def circle_badge(name, x, y, z, radius, material, sides=12):
    outline = [
        (x + math.cos(math.tau * i / sides) * radius,
         z + math.sin(math.tau * i / sides) * radius)
        for i in range(sides)
    ]
    return prism(name, outline, y - 0.002, y + 0.002, "Y", material)


def litter_station(palette):
    steel, teal, clay, cream, black = (palette[key] for key in ("steel", "teal", "clay", "cream", "black"))
    rounded_panel("Raised steel plinth", (0, 0, 0.105), (1.28, 0.55, 0.13), 0.055, steel, bevel=0.012)
    for x in (-0.51, 0.51):
        for y in (-0.185, 0.185):
            rounded_panel("Anchor feet", (x, y, 0.031), (0.145, 0.145, 0.062), 0.022, black, bevel=0.008)
    for x, paint_color, label in ((-0.307, clay, "DRY"), (0.307, teal, "WET")):
        rounded_panel("Powder-coated bin body", (x, 0.005, 0.392), (0.595, 0.49, 0.55), 0.045,
                      paint_color, bevel=0.022, segments=2)
        rounded_panel("Inset access door", (x, 0.252, 0.383), (0.494, 0.026, 0.468), 0.033,
                      paint_color, axis="Y", bevel=0.012)
        rounded_panel("Door grip", (x, 0.268, 0.529), (0.13, 0.027, 0.024), 0.01, steel, axis="Y", bevel=0.003)
        hood = [(-0.255, 0.635), (0.09, 0.635), (0.09, 0.788), (0.222, 0.788),
                (0.222, 0.82), (0.158, 0.918), (-0.154, 0.946), (-0.24, 0.906),
                (-0.255, 0.835)]
        prism("Folded bin hood with opening", hood, x - 0.295, x + 0.295, "X", paint_color,
              bevel=0.015, segments=2)
        cheek = [(0.068, 0.653), (0.235, 0.653), (0.232, 0.688), (0.216, 0.818), (0.068, 0.818)]
        for side in (-0.263, 0.263):
            prism("Mouth side cheek", cheek, x + side - 0.031, x + side + 0.031,
                  "X", paint_color, bevel=0.008)
        rounded_panel("Recessed waste mouth liner", (x, 0.099, 0.73), (0.48, 0.016, 0.153), 0.015,
                      black, axis="Y")
        chute = [(0.095, 0.65), (0.254, 0.66), (0.254, 0.679), (0.095, 0.666)]
        prism("Waste mouth chute", chute, x - 0.235, x + 0.235, "X", black)
        rounded_panel("Metal mouth lip", (x, 0.264, 0.675), (0.45, 0.044, 0.038), 0.018,
                      steel, axis="Y", bevel=0.005)
        circle_badge("Waste stream marker", x, 0.271, 0.371, 0.081, cream)
        if label == "WET":
            leaf = [(x - 0.045, 0.347), (x - 0.05, 0.374), (x - 0.021, 0.402),
                    (x + 0.046, 0.415), (x + 0.036, 0.372), (x + 0.002, 0.348)]
            prism("Organic waste leaf", leaf, 0.274, 0.277, "Y", teal)
            beam("Leaf vein", (x - 0.021, 0.279, 0.383), (x + 0.035, 0.279, 0.348), 0.004, cream, bevel=0)
        else:
            bottle = [(x - 0.025, 0.313), (x + 0.031, 0.332), (x + 0.042, 0.345),
                      (x + 0.031, 0.391), (x + 0.018, 0.406), (x + 0.012, 0.431),
                      (x - 0.009, 0.425), (x - 0.004, 0.403), (x - 0.036, 0.381),
                      (x - 0.039, 0.328)]
            prism("Recyclable bottle icon", bottle, 0.274, 0.277, "Y", clay)
        text_mesh("Waste stream label", label, (x, 0.267, 0.237), 0.092, cream)


def bus_shelter(palette):
    steel, teal, clay, cream, black, wood = (
        palette[key] for key in ("steel", "teal", "clay", "cream", "black", "wood")
    )
    # An arched canopy with sloped eaves and folded, cream edge trim.
    upper = [(-0.78, 2.46), (-0.62, 2.53), (-0.3, 2.62), (0.08, 2.67),
             (0.48, 2.65), (0.81, 2.56), (0.99, 2.46)]
    outline = upper + [(y, z - 0.075) for y, z in reversed(upper)]
    prism("Pressed teal canopy", outline, -1.94, 1.94, "X", teal, bevel=0.012)
    edge = upper + [(y, z - 0.105) for y, z in reversed(upper)]
    for x in (-1.935, 1.935):
        prism("Cream roof end cap", edge, x - 0.022, x + 0.022, "X", cream, bevel=0.008)
    for y, z in (upper[0], upper[-1]):
        rounded_panel("Roof drip flashing", (0, y, z - 0.05), (3.867, 0.045, 0.09),
                      0.015, cream, bevel=0.007)
    for x in (-1.23, -0.62, 0, 0.62, 1.23):
        rib = [(y, z + 0.012) for y, z in upper] + list(reversed(upper))
        prism("Standing roof seam", rib, x - 0.011, x + 0.011, "X", teal)

    for x in (-1.66, 1.66):
        for y in (-0.58, 0.52):
            rounded_panel("Bolted flared anchor", (x, y, 0.024), (0.23, 0.25, 0.048),
                          0.04, steel, bevel=0.008)
            beam("Raked shelter upright", (x, y, 0.04), (x, y - 0.08, 2.51), 0.087, steel)
        beam("Cross canopy support", (x, -0.7, 2.46), (x, 0.85, 2.46), 0.08, steel)
        beam("Diagonal front bracket", (x, 0.468, 2.11), (x, 0.78, 2.46), 0.046, steel)

    for y in (-0.58, 0.62):
        beam("Long canopy support", (-1.74, y, 2.47), (1.74, y, 2.47), 0.078, steel)
    for z in (0.42, 1.04, 1.89):
        beam("Rear windbreak frame", (-1.67, -0.6, z), (1.67, -0.6, z), 0.067, steel)
    for x in (-1.42, -1.25, -1.08, -0.91, -0.74, -0.57, -0.4, -0.23, -0.06,
              0.11, 0.28, 0.45, 0.62):
        beam("Angled windbreak louver", (x, -0.615, 0.46), (x + 0.14, -0.60, 1.87), 0.032, teal, bevel=0.002)
    for x in (-1.2, -0.225, 0.755):
        plate = [(-0.46, 0.025), (-0.3, 0.025), (-0.16, 0.405), (-0.52, 0.405), (-0.53, 0.36)]
        prism("Flared seat bracket", plate, x - 0.038, x + 0.038, "X", steel, bevel=0.011)
    for y in (-0.475, -0.356, -0.237, -0.118):
        rounded_panel("Chamfered timber seat slat", (-0.22, y, 0.455), (2.52, 0.108, 0.075),
                      0.025, wood, bevel=0.008)
    for z in (0.695, 0.842):
        rounded_panel("Timber backrest slat", (-0.22, -0.51, z), (2.52, 0.065, 0.118),
                      0.025, wood, axis="Y", bevel=0.009)
    for x in (-1.38, 0.94):
        beam("Bench arm", (x, -0.47, 0.62), (x, -0.10, 0.62), 0.044, steel)
        beam("Bench arm riser", (x, -0.11, 0.47), (x, -0.11, 0.62), 0.038, steel)

    rounded_panel("Rear route information board", (1.165, -0.582, 1.46), (0.8, 0.066, 0.81),
                  0.042, cream, axis="Y", bevel=0.01)
    text_mesh("Route board header", "LOCAL ROUTES", (1.165, -0.546, 1.715), 0.105, teal)
    for x, color in ((1.0, teal), (1.25, clay)):
        beam("Route map line", (x, -0.545, 1.2), (x, -0.545, 1.59), 0.022, color, bevel=0)
        for z in (1.22, 1.39, 1.56):
            circle_badge("Map stop", x, -0.529, z, 0.029, color, sides=8)
            circle_badge("Map stop centre", x, -0.525, z, 0.013, cream, sides=8)

    rounded_panel("Market Chowk stop sign", (0, 0.99, 2.233), (1.79, 0.085, 0.303),
                  0.045, teal, axis="Y", bevel=0.01)
    text_mesh("Stop name", "MARKET CHOWK", (-0.13, 1.035, 2.255), 0.145, cream)
    rounded_panel("Bus pictogram border", (0.68, 1.035, 2.247), (0.202, 0.015, 0.193),
                  0.025, cream, axis="Y")
    rounded_panel("Bus pictogram windscreen", (0.68, 1.046, 2.268), (0.152, 0.007, 0.081),
                  0.014, teal, axis="Y")
    for x in (0.62, 0.74):
        circle_badge("Bus pictogram wheel", x, 1.047, 2.172, 0.025, black, sides=8)
        circle_badge("Bus pictogram light", x, 1.047, 2.214, 0.012, clay, sides=8)


def export_asset(filename, build, palette):
    bpy.ops.object.select_all(action="DESELECT")
    build(palette)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = next(iter(bpy.context.scene.objects))
    bpy.ops.object.convert(target="MESH")
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = filename.replace("_", " ").title()
    bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.data.calc_loop_triangles()
    print(f"{filename}: {len(obj.data.loop_triangles)} triangles")
    bpy.ops.export_scene.gltf(filepath=str(DESTINATION / f"{filename}.glb"),
                              export_draco_mesh_compression_enable=False,
                              export_format="GLB", use_selection=True, export_cameras=False,
                              export_lights=False, export_yup=True)
    bpy.ops.object.delete(use_global=False)


def main():
    DESTINATION.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"
    palette = {
        "steel": paint("Graphite powder coat", "34464B", metallic=0.18),
        "teal": paint("Market teal", "257C76"),
        "clay": paint("Terracotta", "AB523E"),
        "cream": paint("Enamel cream", "F4E4BF"),
        "black": paint("Shadow rubber", "1E2A2C"),
        "wood": paint("Warm timber", "986545"),
    }
    export_asset("dual_stream_litter_station", litter_station, palette)
    export_asset("market_chowk_bus_shelter", bus_shelter, palette)


if __name__ == "__main__":
    main()
