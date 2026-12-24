"""The models of the game on a stage in Blender: the same scripts that build them for the game, with
materials that Cycles can render. Used by the scenes beside this file.
"""

import math
import random
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "art" / "blender"))
import bags  # noqa: E402
import bpy  # noqa: E402
from kit import MAT, linear  # noqa: E402
from mathutils import Vector  # noqa: E402

FLIGHTS = [
    ("ff6a2c", 19), ("ffc21f", 12), ("2fa8ff", 3), ("ff4f9a", 6), ("27c98b", 5),
    ("8a6cff", 9), ("ff3b3b", 1), ("7fd62e", 14), ("19c8d8", 8), ("f4f0e6", 2),
]
"""Colors of flights, strong ones that stay apart, and the number of the symbol of each."""
KINDS = ["trolley"] * 8 + ["cabin"] * 6 + ["duffel"] * 4 + ["box"] * 3 + ["instrument", "pram"]
BELT = 0.5


def reset(seed=7):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    random.seed(seed)
    _meshes.clear()


def _shader(name):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    return material, material.node_tree.nodes, material.node_tree.links


def _plain():
    """Paint from the vertices, how it shines from the number of the material."""
    if "stage" in bpy.data.materials:
        return bpy.data.materials["stage"]
    material, nodes, links = _shader("stage")
    out = nodes["Principled BSDF"]
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Color"
    info = nodes.new("ShaderNodeUVMap")
    info.uv_map = "Info"
    split = nodes.new("ShaderNodeSeparateXYZ")
    links.new(info.outputs["UV"], split.inputs["Vector"])
    kind = nodes.new("ShaderNodeMath")
    kind.operation = "SUBTRACT"
    kind.inputs[0].default_value = 1.0
    links.new(split.outputs["Y"], kind.inputs[1])

    def is_one(*names):
        """1 where the material is one of these."""
        total = None
        for name in names:
            test = nodes.new("ShaderNodeMath")
            test.operation = "COMPARE"
            test.inputs[1].default_value = MAT[name]
            test.inputs[2].default_value = 0.3
            links.new(kind.outputs[0], test.inputs[0])
            if total is None:
                total = test.outputs[0]
            else:
                both = nodes.new("ShaderNodeMath")
                both.operation = "MAXIMUM"
                links.new(total, both.inputs[0])
                links.new(test.outputs[0], both.inputs[1])
                total = both.outputs[0]
        return total

    links.new(paint.outputs["Color"], out.inputs["Base Color"])
    links.new(is_one("metal"), out.inputs["Metallic"])
    rough = nodes.new("ShaderNodeMapRange")
    rough.inputs["To Min"].default_value = 0.55
    rough.inputs["To Max"].default_value = 0.34
    links.new(is_one("metal", "shell", "glass", "car"), rough.inputs["Value"])
    links.new(rough.outputs[0], out.inputs["Roughness"])
    links.new(paint.outputs["Color"], out.inputs["Emission Color"])
    glow = nodes.new("ShaderNodeMath")
    glow.operation = "MULTIPLY"
    glow.inputs[1].default_value = 5.0
    links.new(is_one("lamp", "screen", "window"), glow.inputs[0])
    links.new(glow.outputs[0], out.inputs["Emission Strength"])
    return material


def _tag(flight, symbol):
    """The plate on top of a bag: the color of the flight with its symbol."""
    name = f"tag_{flight}"
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    material, nodes, links = _shader(name)
    out = nodes["Principled BSDF"]
    atlas = nodes.new("ShaderNodeTexImage")
    path = str(ROOT / "assets" / "textures" / "symbols.png")
    atlas.image = bpy.data.images.load(path, check_existing=True)
    atlas.extension = "CLIP"
    where = nodes.new("ShaderNodeMapping")
    where.inputs["Scale"].default_value = (1 / 8, 1 / 4, 1)
    where.inputs["Location"].default_value = (symbol % 8 / 8, 1 - (symbol // 8 + 1) / 4, 0)
    uv = nodes.new("ShaderNodeUVMap")
    uv.uv_map = "UVMap"
    links.new(uv.outputs["UV"], where.inputs["Vector"])
    links.new(where.outputs["Vector"], atlas.inputs["Vector"])
    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    color = linear(flight)
    bright = 0.2126 * color[0] + 0.7152 * color[1] + 0.0722 * color[2]
    mix.inputs["A"].default_value = (*color, 1)
    mix.inputs["B"].default_value = (0.012, 0.012, 0.014, 1) if bright > 0.17 else (0.92, 0.92, 0.9, 1)
    links.new(atlas.outputs["Alpha"], mix.inputs["Factor"])
    links.new(mix.outputs["Result"], out.inputs["Base Color"])
    out.inputs["Roughness"].default_value = 0.45
    return material


_meshes = {}


def _mesh_of(key, build, paint=None):
    """Every model is built once. `paint` may change its mesh."""
    if key not in _meshes:
        thing = build().finish()
        depsgraph = bpy.context.evaluated_depsgraph_get()
        mesh = bpy.data.meshes.new_from_object(thing.evaluated_get(depsgraph))
        bpy.data.objects.remove(thing)
        mesh.materials.clear()
        mesh.materials.append(_plain())
        if paint:
            paint(mesh)
        _meshes[key] = mesh
    return _meshes[key]


def put(key, build, at, turn=0.0, scale=1.0, tilt=(0.0, 0.0)):
    """A model of the game somewhere on the stage. turn around the upright axis in degrees."""
    thing = bpy.data.objects.new(str(key), _mesh_of(key, build))
    bpy.context.scene.collection.objects.link(thing)
    thing.location = at
    thing.rotation_euler = (math.radians(tilt[0]), math.radians(tilt[1]), math.radians(turn))
    thing.scale = (scale, scale, scale) if isinstance(scale, (int, float)) else scale
    return thing


def bag(at, flight, kind=None, turn=0.0, tilt=(0.0, 0.0), scale=1.0, body=0.8):
    """A bag of a flight. body: how much of its coat has the color of the flight."""
    color, symbol = FLIGHTS[flight % len(FLIGHTS)]
    kind = kind or random.choice(KINDS)
    coat = random.randrange(3)

    def paint(mesh):
        paints, info = mesh.color_attributes["Color"].data, mesh.uv_layers["Info"].data
        strong, dull = linear(color), linear(("5b6472", "3a3f4a", "8a8478")[coat])
        body_color = [strong[i] * body * 0.82 + dull[i] * (1 - body) for i in range(3)]
        for index, corner in enumerate(info):
            number = round(corner.uv.x)
            chosen = body_color if number == 0 else strong if number == 1 else linear(bags.PAINTS[number])
            paints[index].color = (*chosen, 1)
        mesh.materials.append(_tag(color, symbol))
        for face in mesh.polygons:
            if round(1 - info[face.loop_start].uv.y) == MAT["symbol"]:
                face.material_index = 1

    key = ("bag", kind, flight % len(FLIGHTS), coat, body)
    mesh = _mesh_of(key, getattr(bags, kind), paint)
    thing = bpy.data.objects.new("bag", mesh)
    bpy.context.scene.collection.objects.link(thing)
    thing.location = at
    thing.rotation_euler = (math.radians(tilt[0]), math.radians(tilt[1]), math.radians(turn))
    thing.scale = (scale, scale, scale)
    return thing


def block(center, size, color, rough=0.8, bevel=0.0, glow=0.0):
    """A plain box: ground, walls, decks."""
    name = f"block_{color}_{rough}_{glow}"
    material = bpy.data.materials.get(name)
    if material is None:
        material, nodes, _ = _shader(name)
        out = nodes["Principled BSDF"]
        out.inputs["Base Color"].default_value = (*linear(color), 1)
        out.inputs["Roughness"].default_value = rough
        out.inputs["Emission Color"].default_value = (*linear(color), 1)
        out.inputs["Emission Strength"].default_value = glow
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    thing = bpy.context.object
    thing.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        soft = thing.modifiers.new("bevel", "BEVEL")
        soft.width, soft.segments = bevel, 3
    thing.data.materials.append(material)
    return thing


def light(kind, at, energy, color="ffffff", size=1.0, towards=None, angle=60.0):
    lamp = bpy.data.lights.new(kind.lower(), kind)
    lamp.energy = energy
    lamp.color = linear(color)
    if kind == "AREA":
        lamp.shape = "RECTANGLE"
        lamp.size, lamp.size_y = size if isinstance(size, tuple) else (size, size)
    elif kind == "SUN":
        lamp.angle = math.radians(size)
    else:
        lamp.shadow_soft_size = size
        if kind == "SPOT":
            lamp.spot_size, lamp.spot_blend = math.radians(angle), 0.6
    thing = bpy.data.objects.new(kind.lower(), lamp)
    bpy.context.scene.collection.objects.link(thing)
    thing.location = at
    if towards is not None:
        thing.rotation_euler = (Vector(towards) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    return thing


def sky(low, high, strength=1.0):
    """A plain sky from the horizon to the top, as the light of the day and as a picture."""
    world = bpy.data.worlds.new("sky")
    bpy.context.scene.world = world
    world.use_nodes = True
    nodes, links = world.node_tree.nodes, world.node_tree.links
    where = nodes.new("ShaderNodeTexCoord")
    split = nodes.new("ShaderNodeSeparateXYZ")
    ramp = nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.0, 0.45
    ramp.color_ramp.elements[0].color = (*linear(low), 1)
    ramp.color_ramp.elements[1].color = (*linear(high), 1)
    links.new(where.outputs["Generated"], split.inputs["Vector"])
    links.new(split.outputs["Z"], ramp.inputs["Fac"])
    links.new(ramp.outputs["Color"], nodes["Background"].inputs["Color"])
    nodes["Background"].inputs["Strength"].default_value = strength


def camera(at, towards, lens=50.0, blur=None):
    """blur: (distance in focus, f-stop)."""
    data = bpy.data.cameras.new("camera")
    data.lens = lens
    data.clip_end = 500
    if blur:
        data.dof.use_dof = True
        data.dof.focus_distance, data.dof.aperture_fstop = blur
    thing = bpy.data.objects.new("camera", data)
    bpy.context.scene.collection.objects.link(thing)
    thing.location = at
    thing.rotation_euler = (Vector(towards) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = thing
    return thing


def render(path, size, samples=96, exposure=0.0):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    devices = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA"):
        devices.compute_device_type = kind
        devices.get_devices()
        if any(device.type == kind for device in devices.devices):
            for device in devices.devices:
                device.use = device.type == kind
            scene.cycles.device = "GPU"
            break
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "Medium High Contrast"
    scene.view_settings.exposure = exposure
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("STAGE", path, size)
    sys.stdout.flush()
