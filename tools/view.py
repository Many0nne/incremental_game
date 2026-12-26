# Aperçu du décor hors Studio, seconde moitié : dessine le JSON de tools/view.luau à la caméra du joueur. Depuis la racine :
#   blender -b --factory-startup --python tools/view.py -- <monde.json> <dossier de sortie> [nom=x,y,z,vers x,y,z ...]
# Champ de vision de Roblox (70 degrés), aplats sans ombre, comme la lumière du jeu en plein jour.
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

SOURCE, OUT, *VIEWS = sys.argv[sys.argv.index("--") + 1:]
ART = os.path.join(os.getcwd(), "assets", "art", "png")
PARTS = json.load(open(SOURCE, encoding="utf8"))
# Façade (droite, haut, sortie) de chaque face, vue de dehors
FACES = {
    "Back": ((1, 0, 0), (0, 1, 0), (0, 0, 1)),
    "Front": ((-1, 0, 0), (0, 1, 0), (0, 0, -1)),
    "Right": ((0, 0, -1), (0, 1, 0), (1, 0, 0)),
    "Left": ((0, 0, 1), (0, 1, 0), (-1, 0, 0)),
    "Top": ((1, 0, 0), (0, 0, -1), (0, 1, 0)),
    "Bottom": ((1, 0, 0), (0, 0, 1), (0, -1, 0)),
}


# Cette méthode permet de passer du repère de Roblox (y en haut) à celui de Blender.
def world(v):
    return (v[0], -v[2], v[1])


# Cette méthode permet de linéariser une couleur d'écran, pour que Blender la rende telle quelle.
def linear(c):
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


# Cette méthode permet de nuancer une face selon ce qu'elle regarde : le dessus au soleil, les flancs un peu moins.
def shade(normal):
    return 0.86 + 0.14 * max(normal[1], 0) + 0.05 * normal[2]


# Un maillage par matière : aplats, traits, puis une par image
class Batch:
    def __init__(self):
        self.points, self.faces, self.uvs, self.colors = [], [], [], []

    def add(self, points, color, alpha=1.0, uvs=None):
        base = len(self.points)
        self.points += [world(p) for p in points]
        self.faces.append(tuple(range(base, base + len(points))))
        self.uvs += uvs or [(0, 0)] * len(points)
        self.colors += [(*linear(color), alpha)] * len(points)


# Cette méthode permet de fabriquer une matière qui rend sa couleur sans lumière ; `image` : fichier, ou rien.
def material(name, image=None, cull=False):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.use_backface_culling = cull
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    glow, clear, mix = (nodes.new(k) for k in ("ShaderNodeEmission", "ShaderNodeBsdfTransparent", "ShaderNodeMixShader"))
    tint = nodes.new("ShaderNodeVertexColor")
    tint.layer_name = "Tint"
    color, alpha = tint.outputs["Color"], tint.outputs["Alpha"]
    if image:
        picture = nodes.new("ShaderNodeTexImage")
        picture.image = bpy.data.images.load(image, check_existing=True)
        times = nodes.new("ShaderNodeVectorMath")
        times.operation = "MULTIPLY"
        links.new(picture.outputs["Color"], times.inputs[0])
        links.new(color, times.inputs[1])
        color, alpha = times.outputs["Vector"], picture.outputs["Alpha"]
    links.new(color, glow.inputs["Color"])
    links.new(alpha, mix.inputs["Fac"])
    links.new(clear.outputs[0], mix.inputs[1])
    links.new(glow.outputs[0], mix.inputs[2])
    links.new(mix.outputs[0], out.inputs["Surface"])
    if hasattr(mat, "surface_render_method"):
        mat.surface_render_method = "DITHERED"
    return mat


# Cette méthode permet de monter toute la scène, les cartes tournées vers `eye`.
def build(eye):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    flat, hulls, images, texts = Batch(), Batch(), {}, []
    for part in PARTS:
        c = part["at"]
        at, turn = Vector(c[:3]), Matrix((c[3:6], c[6:9], c[9:12]))
        if part["turns"]:
            turn = Matrix.Rotation(math.atan2(eye[0] - at.x, eye[2] - at.z), 3, "Y")
        half = Vector(part["size"]) / 2
        place = lambda x, y, z: at + turn @ Vector((x * half.x, y * half.y, z * half.z))
        if part["clear"] < 1:
            color, alpha = part["color"], 1 - part["clear"]
            batch = hulls if part["hull"] else flat
            shape = part["shape"]
            if shape == "Cylinder" and not part["hull"]:
                ring = [(math.cos(a), math.sin(a)) for a in (i * math.tau / 28 for i in range(28))]
                for side in (-1, 1):
                    points = [place(side, y, z) for y, z in ring][:: side]
                    batch.add(points, [k * shade(turn @ Vector((side, 0, 0))) for k in color], alpha)
                for i in range(28):
                    (y0, z0), (y1, z1) = ring[i], ring[(i + 1) % 28]
                    n = turn @ Vector((0, y0, z0))
                    batch.add([place(-1, y0, z0), place(1, y0, z0), place(1, y1, z1), place(-1, y1, z1)], [k * shade(n) for k in color], alpha)
            elif shape == "Ball" and not part["hull"]:
                spin = lambda i, j: (math.sin(j * math.pi / 8) * math.cos(i * math.tau / 14), math.cos(j * math.pi / 8), math.sin(j * math.pi / 8) * math.sin(i * math.tau / 14))
                for i in range(14):
                    for j in range(8):
                        corners = [spin(i, j), spin(i + 1, j), spin(i + 1, j + 1), spin(i, j + 1)]
                        batch.add([place(*p) for p in corners], [k * shade(turn @ Vector(corners[0])) for k in color], alpha)
            elif shape == "Wedge":
                a, b, d, e, f, g = (place(*p) for p in ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1), (-1, 1, 1), (1, 1, 1)))
                for points, n in (((a, f, g, b), (0, 0.8, -0.5)), ((e, d, g, f), (0, 0, 1)), ((a, e, f), (-1, 0, 0)), ((b, g, d), (1, 0, 0))):
                    batch.add(points, [k * shade(turn @ Vector(n)) for k in color], alpha)
            else:
                for right, up, out in FACES.values():
                    r, u, o = Vector(right), Vector(up), Vector(out)
                    corners = [o - r - u, o + r - u, o + r + u, o - r + u]
                    if part["hull"]:
                        corners.reverse()
                    batch.add([place(*p) for p in corners], [k * (1 if part["hull"] else shade(turn @ o)) for k in color], alpha)
        for mark in sorted(part["marks"], key=lambda m: m["order"]):
            r, u, o = (Vector(v) for v in FACES[mark["face"]])
            wide = 2 * abs(r.dot(half) if False else sum(abs(a) * b for a, b in zip(r, half)))
            tall = 2 * sum(abs(a) * b for a, b in zip(u, half))
            normal = turn @ o
            lift = normal * (0.012 * (mark["order"] + 1))
            x, y, w, h = mark.get("rect") or (0, 0, 1, 1)
            corners = [(x, y + h), (x + w, y + h), (x + w, y), (x, y)]
            points = [place(*(o + r * (2 * px - 1) + u * (1 - 2 * py))) + lift for px, py in corners]
            if "text" in mark:
                texts.append((mark, points, normal))
                continue
            path = os.path.join(ART, *mark["image"].split("/")) + ".png"
            if not os.path.exists(path):
                continue
            if mark.get("tile"):
                a, b = wide / mark["tile"][0], tall / mark["tile"][1]
                uvs = [(0, 1 - b), (a, 1 - b), (a, 1), (0, 1)]
            else:
                uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
            images.setdefault(path, Batch()).add(points, mark.get("color") or (1, 1, 1), 1, uvs)
    batches = [("flat", flat, material("flat")), ("hulls", hulls, material("hulls", cull=True))]
    batches += [(path, batch, material(os.path.basename(path), path, cull=True)) for path, batch in images.items()]
    for name, batch, mat in batches:
        mesh = bpy.data.meshes.new(os.path.basename(name))
        mesh.from_pydata(batch.points, [], batch.faces)
        layer = mesh.uv_layers.new(name="UV")
        tint = mesh.color_attributes.new("Tint", "FLOAT_COLOR", "CORNER")
        order = [i for face in batch.faces for i in face]
        layer.data.foreach_set("uv", [k for i in order for k in batch.uvs[i]])
        tint.data.foreach_set("color", [k for i in order for k in batch.colors[i]])
        mesh.materials.append(mat)
        bpy.context.collection.objects.link(bpy.data.objects.new(mesh.name, mesh))
    labels, inks = [], {}
    for mark, points, normal in texts:
        curve = bpy.data.curves.new("Text", "FONT")
        curve.body, curve.align_x, curve.align_y = mark["text"], "CENTER", "CENTER"
        curve.resolution_u = 2
        key = tuple(mark["color"])
        if key not in inks:
            mat = bpy.data.materials.new("Ink")
            mat.use_nodes = True
            mat.node_tree.nodes.clear()
            glow, out = mat.node_tree.nodes.new("ShaderNodeEmission"), mat.node_tree.nodes.new("ShaderNodeOutputMaterial")
            glow.inputs["Color"].default_value = (*linear(key), 1)
            mat.node_tree.links.new(glow.outputs[0], out.inputs["Surface"])
            inks[key] = mat
        curve.materials.append(inks[key])
        label = bpy.data.objects.new("Text", curve)
        bpy.context.collection.objects.link(label)
        labels.append((label, points, normal))
    # Une seule mise à jour pour tous : la taille de chaque texte n'est connue qu'après
    bpy.context.view_layer.update()
    for label, points, normal in labels:
        across, high = (points[1] - points[0]).length, (points[3] - points[0]).length
        scale = min(across / max(label.dimensions.x, 0.01), high / max(label.dimensions.y, 0.01)) * 0.8
        x, y = Vector(world((points[1] - points[0]).normalized())), Vector(world((points[3] - points[0]).normalized()))
        middle = Vector(world(sum(points, Vector()) / 4)) + Vector(world(normal)) * 0.03
        label.matrix_world = Matrix.Translation(middle) @ Matrix((x, y, x.cross(y))).transposed().to_4x4() @ Matrix.Scale(scale, 4)


# Cette méthode permet de rendre une vue : l'œil, puis ce qu'il regarde, en coordonnées de Roblox.
def render(name, eye, goal):
    build(eye)
    scene = bpy.context.scene
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    bpy.context.collection.objects.link(camera)
    scene.camera = camera
    a, b = Vector(world(eye)), Vector(world(goal))
    camera.matrix_world = Matrix.Translation(a) @ (b - a).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    camera.data.sensor_fit = "VERTICAL"
    camera.data.angle_y = math.radians(70)
    camera.data.clip_end = 3000
    sky = bpy.data.worlds.new("Sky")
    sky.use_nodes = True
    sky.node_tree.nodes["Background"].inputs[0].default_value = (*linear((0.66, 0.85, 0.96)), 1)
    scene.world = sky
    engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT", *engines):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            continue
    scene.eevee.taa_render_samples = 4
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1600, 900
    scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)


# Les vues par défaut : celles qu'on compare aux vues d'ambiance
DEFAULTS = [
    "arrivee=2,15.9,112.8,30,1.5,66",
    "ateliers=0,24,30,0,8,118",
    "rue=-86,14,74,60,6,70",
    "shop=70,14,92,118,7,96",
    "ruelle=-78,16,10,-140,4,10",
    "skate=84,18,40,150,2,-20",
    "nord=8,16,-20,8,8,-104",
    "haut=-60,170,230,60,0,-20",
]
# Appelé par tools/video/previs.py, il ne sert que ses fonctions
if __name__ == "__main__":
    for view in VIEWS or DEFAULTS:
        label, numbers = view.split("=")
        n = [float(k) for k in numbers.split(",")]
        render(label, n[:3], n[3:])
        print("vue", label)
