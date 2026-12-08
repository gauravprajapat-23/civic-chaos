"""Rebuild the original Market Chowk props in Blender 4.3 or newer.

Run from the project: blender -b --python tools/art/build_market_props.py
Pass -- --preview-dir <directory> after the script to render turntable stills.
All units are metres. Model fronts are Blender +Y / glTF -Z.
"""
import argparse
import math
import random
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "assets" / "city" / "market_chowk" / "market"

INK = "275452"
SHADE = "214643"
TEAL = "32847B"
TEAL_LIGHT = "53A496"
CREAM = "F1D6A2"
LAMP = "EDB860"
IRON = "383B3D"
RUST = "AD583E"
WOOD = ("B77950", "986040", "BD8559", "A97048", "CE9864")
MANGO = ("EAA13C", "E6B94A", "F5C666", "D88A34")
GUAVA = ("9DB55B", "C3C876", "9AA45A", "BCC268")
TOMATO = ("C95C43", "D86F46", "D88150", "B94C41")


def rgba(hex_code):
    def linear(index):
        channel = int(hex_code[index:index + 2], 16) / 255
        return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4

    return tuple(linear(i) for i in (0, 2, 4)) + (1.0,)


class PropMesh:
    def __init__(self):
        self.verts = []
        self.faces = []
        self.colors = []
        self.smoothing = []

    def add(self, vertices, faces, color, smooth=False):
        offset = len(self.verts)
        self.verts.extend(vertices)
        self.faces.extend(tuple(index + offset for index in face) for face in faces)
        self.colors.extend([color] * len(faces))
        self.smoothing.extend([smooth] * len(faces))

    def board(self, center, size, color, bevel=0.0, yaw=0.0):
        # Real bevels on the readable edges catch light and round the silhouettes.
        half_x, half_y, half_z = (side / 2 for side in size)
        vertices = [
            (x * half_x, y * half_y, z * half_z)
            for z in (-1, 1)
            for x, y in [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        ]
        faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4),
                 (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        if bevel:
            mesh = bmesh.new()
            corners = [mesh.verts.new(vertex) for vertex in vertices]
            for face in faces:
                mesh.faces.new([corners[index] for index in face])
            bmesh.ops.bevel(
                mesh, geom=list(mesh.edges), offset=bevel, segments=1, affect="EDGES"
            )
            mesh.verts.index_update()
            vertices = [tuple(vertex.co) for vertex in mesh.verts]
            faces = [tuple(vertex.index for vertex in face.verts) for face in mesh.faces]
            mesh.free()
        s, c = math.sin(yaw), math.cos(yaw)
        world = [
            (center[0] + x * c - y * s, center[1] + x * s + y * c, center[2] + z)
            for x, y, z in vertices
        ]
        self.add(world, faces, color)

    def tapered(self, center, radii, profile, color, sides=7, phase=0.0, smooth=False):
        """Stack elliptical rings. The profile entries are (height, diameter fraction)."""
        vertices = []
        for height, fraction in profile:
            for side in range(sides):
                angle = math.tau * side / sides + phase
                vertices.append((
                    center[0] + math.cos(angle) * radii[0] * fraction,
                    center[1] + math.sin(angle) * radii[1] * fraction,
                    center[2] + height,
                ))
        faces = [tuple(reversed(range(sides)))]
        for ring in range(len(profile) - 1):
            for side in range(sides):
                first = ring * sides + side
                following = ring * sides + (side + 1) % sides
                faces.append((first, following, following + sides, first + sides))
        faces.append(tuple(range(len(vertices) - sides, len(vertices))))
        self.add(vertices, faces, color, smooth)

    def lettering(self, label, center, width, color, size):
        curve = bpy.data.curves.new(label, "FONT")
        curve.body = label
        curve.align_x = "CENTER"
        curve.align_y = "CENTER"
        curve.size = size
        curve.resolution_u = 2
        label_object = bpy.data.objects.new(label, curve)
        bpy.context.scene.collection.objects.link(label_object)
        bpy.context.view_layer.update()
        evaluated = label_object.evaluated_get(bpy.context.evaluated_depsgraph_get())
        geometry = evaluated.to_mesh()
        scale = min(1, width / label_object.dimensions.x)
        # The plaque's outward normal is +Y and its audience reads toward -X.
        self.add(
            [(center[0] - x * scale, center[1] - z * scale, center[2] + y * scale)
             for x, y, z in (vertex.co for vertex in geometry.vertices)],
            [tuple(polygon.vertices) for polygon in geometry.polygons],
            color,
        )
        evaluated.to_mesh_clear()
        bpy.data.objects.remove(label_object, do_unlink=True)
        bpy.data.curves.remove(curve)

    def object(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        # One embedded palette keeps the material self-contained through Godot's glTF import.
        palette = sorted(set(self.colors))
        tiles_per_row = math.ceil(math.sqrt(len(palette)))
        tile_size = 8
        image_size = tiles_per_row * tile_size
        image = bpy.data.images.new("Market Palette", width=image_size, height=image_size)
        pixels = [0.0, 0.0, 0.0, 1.0] * (image_size * image_size)
        swatches = {}
        for index, color in enumerate(palette):
            tile_x = index % tiles_per_row * tile_size
            tile_y = index // tiles_per_row * tile_size
            swatches[color] = ((tile_x + tile_size / 2) / image_size,
                               (tile_y + tile_size / 2) / image_size)
            paint = [int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1.0]
            for row in range(tile_y, tile_y + tile_size):
                start = (row * image_size + tile_x) * 4
                pixels[start:start + tile_size * 4] = paint * tile_size
        image.pixels.foreach_set(pixels)
        image.pack()
        uv = mesh.uv_layers.new(name="Palette UV").uv
        for polygon, color, smooth in zip(mesh.polygons, self.colors, self.smoothing):
            polygon.use_smooth = smooth
            for loop in polygon.loop_indices:
                uv[loop].vector = swatches[color]
        material = bpy.data.materials.new("Market painted surfaces")
        material.use_nodes = True
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Roughness"].default_value = 0.83
        texture = material.node_tree.nodes.new("ShaderNodeTexImage")
        texture.image = image
        texture.interpolation = "Closest"
        texture.extension = "EXTEND"
        material.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
        mesh.materials.append(material)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        return obj


def fruit(mesh, x, y, z, radius, palette, rng):
    # Truncated ends give the fruit shoulders and a gently pinched crown.
    ratio = rng.uniform(0.84, 1.18)
    mesh.tapered(
        (x, y, z), (radius * ratio, radius),
        [(0, 0.39), (radius * 0.49, 1.0), (radius * 1.18, 0.81),
         (radius * 1.47, 0.31)],
        rng.choice(palette), sides=6, phase=rng.uniform(0, 1), smooth=True,
    )
    if rng.random() > 0.5:
        length = radius * 0.66
        mesh.add(
            [(x - length, y, z + radius * 1.46),
             (x, y + length * 0.4, z + radius * 1.46),
             (x + length, y, z + radius * 1.51),
             (x, y - length * 0.4, z + radius * 1.64)],
            [(0, 3, 2, 1)],
            SHADE,
        )


def crate(mesh, center, width, depth, height, palette, seed, columns, rows):
    x, y, z = center
    rng = random.Random(seed)
    edge = width * 0.043
    for side in (-1, 1):
        mesh.board((x + side * (width * 0.34), y, z + 0.017),
                   (width * 0.19, depth, 0.034), WOOD[1], 0.005)
    for plank in range(4):
        mesh.board((x + (plank - 1.5) * width / 4, y, z + 0.048),
                   (width / 4 - 0.008, depth, 0.033), WOOD[plank])
    for side in (-1, 1):
        side_x = x + side * (width / 2 - edge / 2)
        # The separated upper end boards leave an open handle beside the end cleats.
        mesh.board((side_x, y, z + height * 0.43), (edge, depth, height * 0.29),
                   WOOD[0], 0.005)
        for end in (-1, 1):
            side_y = y + end * (depth / 2 - edge / 2)
            mesh.board((side_x, side_y, z + height * 0.53),
                       (edge * 1.15, edge * 1.15, height * 0.94), WOOD[1])
            mesh.board((side_x, y + end * depth * 0.33, z + height * 0.79),
                       (edge, depth * 0.34, height * 0.30), WOOD[2], 0.005)
    for side in (-1, 1):
        face_y = y + side * (depth / 2 - edge / 2)
        for band, level in enumerate((0.40, 0.77)):
            mesh.board((x, face_y, z + height * level), (width, edge, height * 0.30),
                       WOOD[band * 2], 0.006)
        for end in (-1, 1):
            pin_x = x + end * (width / 2 - edge * 1.1)
            for level in (0.41, 0.77):
                pin_z = z + height * level
                outer_y = y + side * (depth / 2 + 0.001)
                mesh.add(
                    [(pin_x + math.cos(index * math.tau / 5) * 0.008, outer_y,
                      pin_z + math.sin(index * math.tau / 5) * 0.008)
                     for index in range(5)],
                    [tuple(reversed(range(5))) if side > 0 else tuple(range(5))],
                    IRON,
                )
    mesh.board((x, y, z + height * 0.55), (width - edge * 2, depth - edge * 2, 0.017), CREAM)
    for row in range(rows):
        for column in range(columns):
            ix = x + (column - (columns - 1) / 2) * width * 0.78 / columns
            iy = y + (row - (rows - 1) / 2) * depth * 0.69 / rows
            radius = min(width * 0.44 / columns, depth * 0.43 / rows)
            fruit(mesh, ix + rng.uniform(-0.012, 0.012), iy + rng.uniform(-0.012, 0.012),
                  z + height * rng.uniform(0.55, 0.585), radius, palette, rng)


def display_tray(mesh, center, width, depth, palette, seed, columns):
    x, y, z = center
    rng = random.Random(seed)
    mesh.board((x, y, z + 0.022), (width, depth, 0.044), WOOD[1], 0.006)
    for side in (-1, 1):
        mesh.board((x, y + side * (depth / 2 - 0.011), z + 0.065),
                   (width, 0.022, 0.064), WOOD[2], 0.007)
        mesh.board((x + side * (width / 2 - 0.011), y, z + 0.079),
                   (0.022, depth - 0.044, 0.09), WOOD[0], 0.007)
    for row in (-1, 1):
        for column in range(columns):
            ix = x + (column - (columns - 1) / 2) * width * 0.83 / columns
            iy = y + row * depth * 0.22
            radius = min(width * 0.44 / columns, depth * 0.22)
            fruit(mesh, ix + rng.uniform(-0.009, 0.009), iy,
                  z + rng.uniform(0.048, 0.073), radius, palette, rng)


def canopy(mesh):
    stripe_count = 9
    panel_count = stripe_count * 4
    front_y = 0.80
    for stripe in range(stripe_count):
        for panel in range(4):
            left = stripe * 4 + panel
            right = left + 1
            color = TEAL if stripe % 2 == 0 else CREAM
            roof = []
            fringe = []
            for number in (left, right):
                x = (number / panel_count - 0.5) * 2.44
                scallop = math.sin((number / 4 % 1) * math.pi)
                for row in range(7):
                    t = row / 6
                    y = -0.70 + (front_y + 0.70) * t
                    z = 2.38 - 0.28 * t + 0.081 * math.sin(t * math.pi)
                    z += 0.010 * math.cos(number * math.pi / 2) * (0.25 + 0.75 * t)
                    roof.append((x, y, z))
                fringe.extend((roof[-1], (x, front_y + 0.012, roof[-1][2] - 0.08 - 0.067 * scallop)))
            roof_faces = [(i, i + 7, i + 8, i + 1) for i in range(6)]
            mesh.add(roof, roof_faces, color)
            # The canopy is visibly lined, so the fabric reads from the street or beneath it.
            mesh.add([(x, y, z - 0.008) for x, y, z in roof],
                     [tuple(reversed(face)) for face in roof_faces], color)
            mesh.add(fringe, [(2, 3, 1, 0)], color)
            mesh.add([(x, y - 0.009, z) for x, y, z in fringe], [(0, 1, 3, 2)], color)


def produce_stall():
    mesh = PropMesh()
    for side in (-1, 1):
        x = side * 1.04
        for y, height in ((-0.62, 2.37), (0.63, 2.12)):
            mesh.board((x, y, height / 2), (0.08, 0.08, height), INK, 0.012)
            mesh.board((x, y, 0.055), (0.13, 0.135, 0.11), IRON, 0.012)
            mesh.board((x, y, height - 0.14), (0.102, 0.102, 0.038), LAMP, 0.006)
        mesh.board((x, 0.01, 0.41), (0.066, 1.29, 0.09), SHADE, 0.009)
    for y, z in ((-0.64, 2.34), (0.66, 2.1)):
        mesh.board((0, y, z), (2.23, 0.075, 0.052), INK, 0.008)
    mesh.board((0, 0.27, 0.63), (2.19, 0.92, 0.1), WOOD[1], 0.024)
    mesh.board((0, -0.30, 0.92), (2.11, 0.44, 0.10), WOOD[1], 0.018)
    mesh.board((0, -0.52, 0.99), (2.11, 0.046, 0.09), TEAL, 0.007)
    for plank in range(7):
        mesh.board(((plank - 3) * 0.296, 0.27, 0.69), (0.29, 0.9, 0.025),
                   WOOD[plank % len(WOOD)], 0.004)
    mesh.board((0, 0.685, 0.50), (2.04, 0.041, 0.13), RUST, 0.009)
    mesh.board((0, 0.706, 0.537), (2.04, 0.013, 0.017), LAMP, 0.004)
    for x, seed, palette in ((-0.66, 11, GUAVA), (0, 29, MANGO), (0.66, 40, TOMATO)):
        display_tray(mesh, (x, 0.43, 0.705), 0.54, 0.37, palette, seed, 3)
    for x, seed, palette in ((-0.54, 36, TOMATO), (0.54, 42, GUAVA)):
        display_tray(mesh, (x, -0.32, 0.973), 0.68, 0.36, palette, seed, 4)
    for x, z in ((-0.66, 0.82), (0.66, 0.82)):
        mesh.board((x, 0.637, z), (0.13, 0.013, 0.074), INK, 0.008)
        mesh.lettering("KG", (x, 0.645, z), 0.09, CREAM, 0.052)
    canopy(mesh)
    mesh.board((0, 0.746, 1.819), (1.12, 0.044, 0.224), RUST, 0.03)
    mesh.board((0, 0.771, 1.819), (1.03, 0.018, 0.175), SHADE, 0.026)
    for x in (-0.47, 0.47):
        mesh.board((x, 0.70, 1.955), (0.02, 0.021, 0.18), IRON, 0.004)
    mesh.lettering("FRESH SABZI", (0, 0.782, 1.838), 0.89, CREAM, 0.147)
    mesh.lettering("MARKET CHOWK", (0, 0.782, 1.759), 0.47, LAMP, 0.055)
    return mesh.object("Produce Stall")


def loaded_crate():
    mesh = PropMesh()
    crate(mesh, (0, 0, 0), 0.68, 0.47, 0.199, MANGO, 823, 4, 3)
    mesh.board((0.011, 0.237, 0.156), (0.21, 0.007, 0.072), INK, 0.007)
    mesh.lettering("MANGO", (0.011, 0.242, 0.157), 0.16, CREAM, 0.056)
    return mesh.object("Mango Crate")


def export_model(obj, file_name):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    obj.data.calc_loop_triangles()
    print(f"{obj.name}: {len(obj.data.loop_triangles)} triangles, one mesh and one material")
    bpy.ops.export_scene.gltf(
        filepath=str(OUTPUT / f"{file_name}.glb"),
        export_format="GLB",
        use_selection=True,
        export_cameras=False,
        export_lights=False,
    )


def aim(obj, at):
    obj.rotation_euler = (Vector(at) - obj.location).to_track_quat("-Z", "Y").to_euler()


def render(obj, file_name, directory):
    directory.mkdir(parents=True, exist_ok=True)
    center = Vector((0, 0, obj.dimensions.z * 0.49))
    reach = obj.dimensions.length
    bpy.ops.mesh.primitive_plane_add(size=25)
    floor = bpy.context.object
    floor.location.z = -0.006
    floor_mat = bpy.data.materials.new("Backdrop")
    floor_mat.diffuse_color = rgba("CBC0A9")
    floor.data.materials.append(floor_mat)
    bpy.ops.object.camera_add(location=center + Vector((1.35, 2.1, 1.13)) * reach)
    camera = bpy.context.object
    aim(camera, center)
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = reach * 1.13
    scene = bpy.context.scene
    scene.camera = camera
    for offset, wattage, size in (((1.0, 1.2, 2.4), 190, 2.3), ((-1.5, 0.6, 1.8), 95, 3)):
        bpy.ops.object.light_add(type="AREA", location=center + Vector(offset) * reach)
        light = bpy.context.object
        light.data.energy = wattage * reach * reach
        light.data.shape = "DISK"
        light.data.size = size * reach
        aim(light, center)
    scene.world = bpy.data.worlds.new("Studio world")
    scene.world.color = (0.24, 0.24, 0.24)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 900
    scene.render.resolution_y = 780
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(directory / f"{file_name}.png")
    bpy.ops.render.render(write_still=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview-dir", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for file_name, builder in (("produce_stall", produce_stall), ("mango_crate", loaded_crate)):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obj = builder()
        export_model(obj, file_name)
        if args.preview_dir:
            render(obj, file_name, args.preview_dir.resolve())


if __name__ == "__main__":
    main()
