"""Small modelling kit for the build scripts: boxes, tubes and sweeps with bevels, written into
one mesh per model.

Axes while modelling: x along the way a bag travels, y to its left, z up. One unit is one tile.
The glTF export turns that into Godot's x, -z, y.

Every vertex carries what the shaders in src/game/view/shaders read:
  color    paint
  UV       across and along for belts, position on the symbol plate, pivot for arms
  UV2      x: lane of a belt (0 back, 1 left, 2 right, 3 front) or part of a body (see LIMBS),
           y: material (see MAT)

Bags get their color per instance, which Godot multiplies with the vertex color. Their models
are white, and UV2 x is a number in the list of paints that `write_paints` puts into a shader file.
"""

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

MAT = {
    "paint": 0,
    "metal": 1,
    "rubber": 2,
    "belt": 3,
    "lamp": 4,
    "glass": 5,
    "cloth": 6,
    "shell": 7,
    "symbol": 8,
    "arm": 9,
    "screen": 10,
    "hazard": 11,
    "strap": 12,
    "window": 13,
    "brick": 14,
    "wood": 15,
    "car": 16,
    # Clothes and cases of passengers: `dress` in walk.gdshaderinc gives everybody their own.
    "clothes": 17,
    # The pointer of signs that watch the way ahead, and its dark rim: see vane.py.
    "vane": 18,
    "vane_back": 19,
    # The pole of a hold bar and its dark rings: see bars.py.
    "boom": 20,
    "boom_back": 21,
}

TURNING = (MAT["arm"], MAT["vane"], MAT["vane_back"], MAT["boom"], MAT["boom_back"])
"""Pieces whose UV is the hinge they turn around."""

LIMBS = {"body": 0, "leg_a": 1, "leg_b": 2, "arm_a": 3, "arm_b": 4, "head": 5, "case": 6, "held": 7}
"""Parts that people.gdshaderinc moves. Side a is the one where the case rolls."""

BELT = 0.5
"""Height of the belts above the floor."""

GRAPHITE = "2b2e35"
STEEL = "a9afb8"
DARK = "15171b"
WHITE = "eeeae0"
YELLOW = "ffc21f"


def linear(code):
    """sRGB hex to the linear values that glTF wants."""
    channels = [int(code[i : i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels)


class Model:
    def __init__(self, name, paints=None):
        self.name = name
        self.paints = paints
        self.mesh = bmesh.new()
        self.color = self.mesh.loops.layers.float_color.new("Color")
        self.uv = self.mesh.loops.layers.uv.new("UVMap")
        self.info = self.mesh.loops.layers.uv.new("Info")
        self.place = Matrix.Identity(4)
        self.limb = 0
        """The part of a body everything added next belongs to, see LIMBS."""

    # Placement

    def at(self, x=0.0, y=0.0, z=0.0, turn=0.0, tilt=0.0, roll=0.0):
        """Everything added next is moved and turned (degrees) like this."""
        self.place = (
            Matrix.Translation((x, y, z))
            @ Matrix.Rotation(math.radians(turn), 4, "Z")
            @ Matrix.Rotation(math.radians(tilt), 4, "Y")
            @ Matrix.Rotation(math.radians(roll), 4, "X")
        )
        return self

    # Shapes

    def box(self, center, size, color, mat="paint", bevel=0.015, segments=1, uv=None, lane=0):
        part = bmesh.new()
        bmesh.ops.create_cube(part, size=1.0)
        bmesh.ops.scale(part, vec=size, verts=part.verts)
        width = min(bevel, min(size) * 0.45)
        if width > 0:
            bmesh.ops.bevel(
                part, geom=part.edges[:], offset=width, segments=segments, affect="EDGES", profile=0.5
            )
        bmesh.ops.translate(part, vec=center, verts=part.verts)
        self._add(part, color, mat, uv, lane)

    def slab(self, points, bottom, top, color, mat="paint", bevel=0.0, segments=1, uv=None):
        """An outline in x and y, extruded upwards."""
        part = bmesh.new()
        face = part.faces.new([part.verts.new((x, y, bottom)) for x, y in points])
        face.normal_update()
        if face.normal.z > 0:
            face.normal_flip()
        lifted = bmesh.ops.extrude_face_region(part, geom=[face])["geom"]
        moved = [item for item in lifted if isinstance(item, bmesh.types.BMVert)]
        bmesh.ops.translate(part, vec=(0, 0, top - bottom), verts=moved)
        bmesh.ops.recalc_face_normals(part, faces=part.faces)
        if bevel > 0:
            bmesh.ops.bevel(
                part, geom=part.edges[:], offset=bevel, segments=segments, affect="EDGES", profile=0.5
            )
        self._add(part, color, mat, uv)

    def tube(self, start, end, radius, color, mat="metal", sides=12, tip=None, bevel=0.0):
        """A cylinder, or a cone when `tip` is another radius."""
        start, end = Vector(start), Vector(end)
        axis = end - start
        part = bmesh.new()
        bmesh.ops.create_cone(
            part,
            cap_ends=True,
            segments=sides,
            radius1=radius,
            radius2=radius if tip is None else tip,
            depth=axis.length,
        )
        if bevel > 0:
            rims = [edge for edge in part.edges if abs(edge.verts[0].co.z - edge.verts[1].co.z) < 1e-6]
            bmesh.ops.bevel(part, geom=rims, offset=bevel, segments=2, affect="EDGES", profile=0.5)
        turn = Vector((0, 0, 1)).rotation_difference(axis).to_matrix().to_4x4()
        bmesh.ops.transform(part, matrix=Matrix.Translation((start + end) / 2) @ turn, verts=part.verts)
        self._add(part, color, mat)

    def ball(self, center, size, color, mat="paint", detail=12):
        part = bmesh.new()
        bmesh.ops.create_uvsphere(part, u_segments=detail, v_segments=max(detail // 2, 4), radius=0.5)
        bmesh.ops.scale(part, vec=size, verts=part.verts)
        bmesh.ops.translate(part, vec=center, verts=part.verts)
        self._add(part, color, mat)

    def sweep(self, profile, path, color, mat="paint", caps=True, lane=0, along=None):
        """Moves a closed outline (across, up) along a path of (point, heading in degrees)."""
        part = bmesh.new()
        rings = []
        for point, heading in path:
            side = Vector((-math.sin(math.radians(heading)), math.cos(math.radians(heading)), 0))
            rings.append(
                [part.verts.new(Vector(point) + side * y + Vector((0, 0, z))) for y, z in profile]
            )
        count = len(profile)
        layer = part.loops.layers.uv.new("sweep")
        for index in range(len(rings) - 1):
            for corner in range(count):
                following = (corner + 1) % count
                face = part.faces.new(
                    (
                        rings[index][corner],
                        rings[index + 1][corner],
                        rings[index + 1][following],
                        rings[index][following],
                    )
                )
                if along:
                    for loop, (step, edge) in zip(
                        face.loops, ((0, corner), (1, corner), (1, following), (0, following))
                    ):
                        across = (profile[edge][0] - profile[0][0]) / (
                            max(p[0] for p in profile) - min(p[0] for p in profile)
                        )
                        loop[layer].uv = (abs(across), along[index + step])
        if caps:
            part.faces.new(rings[0])
            part.faces.new(rings[-1][::-1])
        bmesh.ops.recalc_face_normals(part, faces=part.faces)
        self._add(part, color, mat, "sweep" if along else None, lane)

    def strip(self, path, width, height, lane, start=0.0, color=DARK):
        """The moving surface of a belt. UV y counts tiles along the way."""
        part = bmesh.new()
        layer = part.loops.layers.uv.new("sweep")
        along, rows, travelled = [], [], start
        for index, (point, heading) in enumerate(path):
            if index:
                travelled += (Vector(point) - Vector(path[index - 1][0])).length
            side = Vector((-math.sin(math.radians(heading)), math.cos(math.radians(heading)), 0))
            low = Vector(point) + Vector((0, 0, height))
            rows.append((part.verts.new(low + side * width / 2), part.verts.new(low - side * width / 2)))
            along.append(travelled)
        for index in range(len(rows) - 1):
            face = part.faces.new((rows[index][0], rows[index][1], rows[index + 1][1], rows[index + 1][0]))
            values = ((0, along[index]), (1, along[index]), (1, along[index + 1]), (0, along[index + 1]))
            for loop, value in zip(face.loops, values):
                loop[layer].uv = value
        self._add(part, color, "belt", "sweep", lane)

    def plate(self, center, size, facing="up", color=WHITE, mat="symbol"):
        """A flat quad with a whole 0..1 UV: the place where a symbol is drawn."""
        width, height = size[0] / 2, size[1] / 2
        axes = {
            "up": (Vector((0, -1, 0)), Vector((1, 0, 0))),
            "left": (Vector((-1, 0, 0)), Vector((0, 0, 1))),
            "right": (Vector((1, 0, 0)), Vector((0, 0, 1))),
            "front": (Vector((0, 1, 0)), Vector((0, 0, 1))),
            "back": (Vector((0, -1, 0)), Vector((0, 0, 1))),
        }
        right, top = axes[facing]
        part = bmesh.new()
        layer = part.loops.layers.uv.new("sweep")
        corners = ((-1, -1), (1, -1), (1, 1), (-1, 1))
        face = part.faces.new(
            [part.verts.new(Vector(center) + right * width * a + top * height * b) for a, b in corners]
        )
        for loop, (a, b) in zip(face.loops, corners):
            loop[layer].uv = ((a + 1) / 2, (1 - b) / 2)
        self._add(part, color, mat, "sweep")

    def face(self, points, color, mat="paint"):
        """One flat side, seen from where its points run against the clock."""
        part = bmesh.new()
        part.faces.new([part.verts.new(point) for point in points])
        self._add(part, color, mat)

    # Output

    def _add(self, part, color, mat, uv=None, lane=0):
        """Copies a piece into the model. `uv` is a fixed pair or the name of a layer."""
        paint = (*linear(color), 1.0)
        lane = lane or self.limb
        if self.paints is not None:
            if color not in self.paints:
                self.paints.append(color)
            lane, paint = self.paints.index(color), (1.0, 1.0, 1.0, 1.0)
        source = part.loops.layers.uv.get(uv) if isinstance(uv, str) else None
        fixed = uv if isinstance(uv, tuple) else (0.0, 0.0)
        flip = self.place.determinant() < 0
        copies = {vert: self.mesh.verts.new(self.place @ vert.co) for vert in part.verts}
        for face in part.faces:
            loops = list(face.loops)[::-1] if flip else list(face.loops)
            made = self.mesh.faces.new([copies[loop.vert] for loop in loops])
            made.smooth = True
            for loop, origin in zip(made.loops, loops):
                loop[self.color] = paint
                at = origin[source].uv if source else fixed
                # The exporter turns v upside down.
                loop[self.uv].uv = (at[0], 1.0 - at[1])
                loop[self.info].uv = (lane, 1.0 - MAT[mat])
        part.free()

    def mirrored(self, name):
        """The same model with left and right swapped."""
        other = Model(name)
        other.mesh.free()
        other.mesh = self.mesh.copy()
        other.color = other.mesh.loops.layers.float_color["Color"]
        other.uv = other.mesh.loops.layers.uv["UVMap"]
        other.info = other.mesh.loops.layers.uv["Info"]
        for vert in other.mesh.verts:
            vert.co.y = -vert.co.y
        bmesh.ops.reverse_faces(other.mesh, faces=other.mesh.faces)
        for face in other.mesh.faces:
            for loop in face.loops:
                if round(1.0 - loop[other.info].uv.y) in TURNING:
                    # The pivot changes sides too. Stored upside down, see _add.
                    loop[other.uv].uv.y = 2.0 - loop[other.uv].uv.y
        return other

    def finish(self):
        mesh = bpy.data.meshes.new(self.name)
        self.mesh.to_mesh(mesh)
        self.mesh.free()
        # The exporter only writes the color that is marked as active.
        mesh.color_attributes.active_color_index = 0
        mesh.color_attributes.render_color_index = 0
        thing = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(thing)
        smooth = thing.modifiers.new("normals", "WEIGHTED_NORMAL")
        smooth.keep_sharp = True
        smooth.weight = 100
        edges = mesh.edges
        # Without a bevel between them, faces that meet at a steep angle stay hard.
        limit = math.radians(50)
        flat = bmesh.new()
        flat.from_mesh(mesh)
        sharp = [edge.index for edge in flat.edges if len(edge.link_faces) != 2 or edge.calc_face_angle(0) > limit]
        flat.free()
        for index in sharp:
            edges[index].use_edge_sharp = True
        return thing


def arc(center, radius, start, end, steps):
    """Path along a circle, from and to angles in degrees, with headings."""
    path = []
    for step in range(steps + 1):
        angle = start + (end - start) * step / steps
        rad = math.radians(angle)
        point = (center[0] + math.cos(rad) * radius, center[1] + math.sin(rad) * radius, 0)
        path.append((point, angle + (90 if end > start else -90)))
    return path


def line(start, end, steps=1):
    heading = math.degrees(math.atan2(end[1] - start[1], end[0] - start[0]))
    return [
        (tuple(start[axis] + (end[axis] - start[axis]) * step / steps for axis in range(3)), heading)
        for step in range(steps + 1)
    ]


def write_paints(paints):
    """The paints of the bags as an array for bag.gdshader."""
    target = Path(__file__).resolve().parents[2] / "src/game/view/shaders/bag_paints.gdshaderinc"
    values = ",\n".join("\tvec3({:.4f}, {:.4f}, {:.4f})".format(*linear(color)) for color in paints)
    text = "// Written by art/blender/bags.py. The first paint is the color of the flight.\n"
    text += f"const vec3 PAINTS[{len(paints)}] = {{\n{values}\n}};\n"
    target.write_text(text, encoding="utf-8", newline="\n")


def export(name, models, folder="assets/models"):
    """Writes the models into <folder>/<name>.glb, one node per model."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    count = 0
    for model in models:
        thing = model.finish()
        count += len(thing.data.polygons)
    target = Path(__file__).resolve().parents[2] / folder / f"{name}.glb"
    target.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(target),
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_tangents=False,
        export_materials="NONE",
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_animations=False,
    )
    print(f"KIT {name}: {len(models)} models, {count} faces, {target.stat().st_size // 1024} kB")
    sys.stdout.flush()
