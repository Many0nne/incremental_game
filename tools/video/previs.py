# Prévisualisation de la vidéo hors Studio, seconde moitié : dessine le JSON de tools/video/previs.luau dans le monde bâti de tools/view.luau. Depuis la racine :
#   blender -b --factory-startup --python tools/video/previs.py -- <monde.json> <dossier de sortie> <film.json> [plan ...]
# Une image JPEG par instant, dans <sortie>/<plan>/. Aplats sans ombre, comme tools/view.py : on y juge le cadre, le mouvement et le rythme, pas la lumière.
import importlib.util
import json
import math
import os
import time

import bpy
import numpy
from mathutils import Matrix, Vector

spec = importlib.util.spec_from_file_location("view", os.path.join(os.getcwd(), "tools", "view.py"))
view = importlib.util.module_from_spec(spec)
spec.loader.exec_module(view)

FILM, *WANTED = view.VIEWS
WIDE, TALL = 960, 540
# Passes par image : 1 pour chercher un cadre (1,3 s sur le poste), 3 pour montrer (2,8 s)
SAMPLES = int(os.environ.get("PREVIS_SAMPLES", "1"))
UP = Vector((0, 1, 0))
INK, SKIN, SHIRT, PANTS, HAIR = (38, 32, 58), (234, 184, 146), (247, 247, 250), (58, 62, 84), (52, 34, 28)
WOOD, RED, PAPER = (233, 178, 106), (255, 51, 85), (255, 238, 196)
materials, boxes = {}, {}


# Cette méthode permet de ramener une couleur de 0..255 à 0..1.
def tone(color, light=1.0):
    return [min(c / 255 * light, 1) for c in color]


# Cette méthode permet de donner le chemin d'une image du jeu.
def art(name):
    return os.path.join(view.ART, *name.split("/")) + ".png"


# Cette méthode permet de connaître la boîte vraiment dessinée d'une image, en parts (gauche, bas, droite, haut), relevée une seule fois.
def box_of(path):
    if path not in boxes:
        image = bpy.data.images.load(path, check_existing=True)
        w, h = image.size
        pixels = numpy.empty(w * h * 4, dtype=numpy.float32)
        image.pixels.foreach_get(pixels)
        solid = pixels.reshape(h, w, 4)[:, :, 3] > 0.3
        rows, cols = numpy.flatnonzero(solid.any(axis=1)), numpy.flatnonzero(solid.any(axis=0))
        boxes[path] = (cols[0] / w, rows[0] / h, (cols[-1] + 1) / w, (rows[-1] + 1) / h)
    return boxes[path]


# Une image du film : des aplats et des images, rangés par matière puis envoyés d'un bloc
class Frame:
    def __init__(self, eye, look):
        self.eye, self.look = Vector(eye), (Vector(look) - Vector(eye)).normalized()
        flat = Vector((self.look.x, 0, self.look.z))
        self.ahead = flat.normalized() if flat.length > 0.01 else Vector((0, 0, -1))
        self.right = self.ahead.cross(UP).normalized()
        self.top = self.right.cross(self.look)
        self.flat, self.images, self.layer = view.Batch(), {}, 0

    # Cette méthode permet de poser un morceau d'image : coin bas gauche, vecteurs de toute sa largeur et de toute sa hauteur, part visible (gauche, bas, droite, haut).
    def picture(self, path, corner, wide, tall, part=(0, 0, 1, 1), color=(1, 1, 1)):
        l, b, r, t = part
        if r - l < 1e-3 or t - b < 1e-3:
            return
        spots = [(l, b), (r, b), (r, t), (l, t)]
        self.images.setdefault(path, view.Batch()).add([corner + wide * u + tall * v for u, v in spots], color, 1, spots)

    # Cette méthode permet de tracer un disque tourné vers la caméra, ou couché au sol.
    def disc(self, at, radius, color, alpha=1.0, lying=False, squash=1.0):
        a, b = (Vector((1, 0, 0)), Vector((0, 0, -squash))) if lying else (self.right, self.top)
        self.flat.add([at + (a * math.cos(k) + b * math.sin(k)) * radius for k in (i * math.tau / 20 for i in range(20))], color, alpha)

    # Cette méthode permet de tracer un tronc de cône entre deux points.
    def cone(self, a, b, ra, rb, color):
        axis = (b - a).normalized()
        side = axis.cross(UP if abs(axis.y) < 0.95 else Vector((1, 0, 0))).normalized()
        other = axis.cross(side)
        ring = [side * math.cos(k) + other * math.sin(k) for k in (i * math.tau / 10 for i in range(10))]
        for i in range(10):
            m, n = ring[i], ring[(i + 1) % 10]
            light = 0.86 + 0.14 * max((m + n).normalized().y, 0)
            self.flat.add([a + m * ra, b + m * rb, b + n * rb, a + n * ra], [c * light for c in color])
        self.flat.add([b + m * rb for m in ring], color)

    # Cette méthode permet de poser un bloc : son milieu et sa taille dans le repère `turn`.
    def block(self, middle, size, turn, color):
        half = Vector(size) / 2
        for right, up, out in view.FACES.values():
            r, u, o = Vector(right), Vector(up), Vector(out)
            points = [middle + turn @ Vector([p * h for p, h in zip(v, half)]) for v in (o - r - u, o + r - u, o + r + u, o - r + u)]
            self.flat.add(points, [c * view.shade(turn @ o) for c in color])


# Cette méthode permet de coucher un dessin sur la page : son trait déjà tracé, et la couleur déjà montée.
def draw_flat(frame, item):
    frame.layer += 1
    (x, y, z), (w, h) = item["at"], item["size"]
    corner = Vector((x - w / 2, y + frame.layer * 0.006, z + h / 2))
    wide, tall = Vector((w, 0, 0)), Vector((0, 0, -h))
    frame.picture(art(item["line"]), corner, wide, tall, (0, 0, item["drawn"], 1))
    if item["painted"] > 0:
        l, b, r, t = box_of(art(item["fill"]))
        frame.picture(art(item["fill"]), corner + UP * 0.004, wide, tall, (l, b, r, b + (t - b) * item["painted"]))


# Cette méthode permet de dresser un autocollant face à la caméra, un peu renversé quand elle plonge (Framing.standing).
def draw_sticker(frame, item):
    at, tall = Vector(item["at"]), item["tall"]
    lean = min(max(-frame.look.y, 0), 0.9) * 0.55
    up, right = UP * math.cos(lean) + frame.ahead * math.sin(lean), frame.right
    c, s = math.cos(item["roll"]), math.sin(item["roll"])
    up, right = up * c - right * s, right * c + up * s
    image = bpy.data.images.load(art(item["image"]), check_existing=True)
    high = tall * (1 - item["squash"])
    wide = tall * image.size[0] / image.size[1] * (1 + item["squash"] * 0.6)
    ground = Vector((at.x, 0.5, at.z))
    frame.disc(ground, tall * 0.34, tone(INK), 0.16, lying=True, squash=0.6)
    corner = at + frame.right * item["slide"] - right * wide / 2
    if item["flipped"]:
        corner, wide = corner + right * wide, -wide
    frame.picture(art(item["image"]), corner, right * wide, up * high)


# Cette méthode permet de lever un dessin fini : sa tranche sombre derrière, l'image devant, deux jambes au feutre.
def draw_puff(frame, item):
    at, (w, h) = Vector(item["at"]), item["size"]
    out = frame.eye - at
    out = Vector((out.x, 0, out.z)).normalized()
    side = UP.cross(out)
    tilt = item["lying"] * math.pi / 2
    up = UP * math.cos(tilt) - out * math.sin(tilt)
    c, s = math.cos(item["roll"]), math.sin(item["roll"])
    up, side = up * c - side * s, side * c + up * s
    if item["legs"] and item["lying"] < 0.5:
        for way in (-1, 1):
            hip = at + side * way * w * 0.13 + up * h * 0.1
            frame.cone(hip, Vector((hip.x, 0.5, hip.z)), 0.14, 0.14, tone(INK))
            frame.cone(Vector((hip.x, 0.6, hip.z)), Vector((hip.x, 0.6, hip.z)) + out * 0.7, 0.24, 0.3, tone(INK))
    depth = min(w, h) * (0.2 if item["legs"] else 0.09)
    for step in range(5, -1, -1):
        shade = (1, 1, 1) if step == 0 else (112 / 255, 100 / 255, 140 / 255)
        frame.picture(art(item["image"]), at - side * w / 2 - out * depth * step / 5, side * w, up * h, color=shade)


# Cette méthode permet de poser le joueur : un avatar en blocs, ses pots au dos, son pinceau au bout du bras.
def draw_player(frame, item):
    turn = Matrix.Rotation(-item["turn"], 3, "Y")
    at = Vector(item["at"])
    # Un avatar regarde vers -z
    spot = lambda x, y, z: at + turn @ Vector((x, y, z))
    for way in (-1, 1):
        swing = Matrix.Rotation(item["swing"] * way, 3, "X")
        frame.block(spot(way * 0.5, 2, 0) + turn @ swing @ Vector((0, -1, 0)), (0.95, 2, 0.95), turn @ swing, tone(PANTS))
    frame.block(spot(0, 3, 0), (2, 2, 1), turn, tone(SHIRT))
    frame.block(spot(0, 4.6, 0), (1.2, 1.2, 1.2), turn, tone(SKIN))
    frame.block(spot(0, 5.1, 0.12), (1.36, 0.6, 1.36), turn, tone(HAIR))
    frame.cone(spot(0, 2.3, 0.95), spot(0, 3.8, 0.95), 0.6, 0.6, tone(RED))
    frame.block(spot(-1.45, 3, 0), (0.85, 2, 0.95), turn, tone(SKIN))
    reach = Matrix.Rotation(0.95 + item["stroke"] * 0.4, 3, "X")
    frame.block(spot(1.45, 3.8, 0) + turn @ reach @ Vector((0, -1, 0)), (0.85, 2, 0.95), turn @ reach, tone(SKIN))
    hand = spot(1.45, 3.8, 0) + turn @ reach @ Vector((0, -1.8, 0))
    tip = spot(1.45 + item["stroke"] * 3.4, 0.3, -4.3)
    frame.cone(hand - (tip - hand) * 0.35, hand + (tip - hand) * 0.72, 0.17, 0.17, tone(WOOD))
    frame.cone(hand + (tip - hand) * 0.72, tip, 0.36, 0.1, tone(RED))
    frame.disc(Vector((at.x, 0.49, at.z)), 1.5, tone(INK), 0.18, lying=True)


# Cette méthode permet de montrer le grand crayon, de sa mine à sa gomme, à l'échelle que lui laisse le jeu.
def draw_pencil(frame, item):
    tip, top, k = Vector(item["at"]), Vector(item["to"]), item["scale"]
    if k < 0.02:
        return
    at = lambda share: tip + (top - tip) * share * k
    for a, b, ra, rb, color in (
        (0, 0.05, 0.05, 0.34, INK), (0.05, 0.17, 0.34, 1.05, (245, 214, 170)), (0.17, 0.86, 1.05, 1.05, (47, 157, 244)),
        (0.86, 0.92, 1.12, 1.12, (190, 196, 210)), (0.92, 1, 1.05, 0.95, (255, 120, 165)),
    ):
        frame.cone(at(a), at(b), ra * k, rb * k, tone(color))


# Cette méthode permet de dresser un décor à colorier à sa place : le papier au trait, et la couleur qui monte par-dessus.
def draw_scenery(frame, item):
    (w, h), a = item["size"], item["turn"]
    right, out = Vector((math.cos(a), 0, -math.sin(a))), Vector((math.sin(a), 0, math.cos(a)))
    if (frame.eye - Vector(item["at"])).dot(out) < 0:
        right, out = -right, -out
    corner = Vector(item["at"]) - right * w / 2
    frame.picture(art(item["line"]), corner, right * w, UP * h)
    if item["painted"] > 0:
        l, b, r, t = box_of(art(item["fill"]))
        frame.picture(art(item["fill"]), corner + out * 0.15, right * w, UP * h, (l, b, r, b + (t - b) * item["painted"]))


# Cette méthode permet de poser les éléments simples : goutte, disque de danger, bande de la feuille qui se tourne.
def draw_simple(frame, item):
    at = Vector(item["at"])
    if item["kind"] == "drop":
        frame.disc(at - (frame.eye - at).normalized() * 0.05, item["size"] * 0.62, tone(INK))
        frame.disc(at, item["size"] * 0.5, tone(item["color"]))
    elif item["kind"] == "disc":
        frame.disc(at, item["size"], tone(RED), 0.28, lying=True)
        frame.disc(at + UP * 0.02, item["size"] * item["share"], tone(RED), 0.5, lying=True)
    else:
        to, half = Vector(item["to"]), Vector((item["half"], 0, 0))
        light = 0.8 + 0.2 * abs((to - at).normalized().z)
        frame.flat.add([at - half, at + half, to + half, to - half], tone(PAPER, light))
        # Les lignes du cahier, deux par bande, vues des deux côtés
        for share in (0.25, 0.75):
            line = at + (to - at) * share
            for way in (1, -1):
                off = (to - at).normalized().cross(Vector((1, 0, 0))) * 0.05 * way
                step = (to - at).normalized() * 0.16
                frame.flat.add([line - half + off, line + half + off, line + half + off + step, line - half + off + step], tone((160, 190, 225), light))


DRAW = {"flat": draw_flat, "sticker": draw_sticker, "puff": draw_puff, "player": draw_player, "pencil": draw_pencil, "scenery": draw_scenery}


# Cette méthode permet d'envoyer une image à Blender ; renvoie ses objets, à retirer après le rendu.
def send(frame):
    made = []
    for name, batch in [("", frame.flat), *frame.images.items()]:
        if not batch.faces:
            continue
        if name not in materials:
            materials[name] = view.material("film" + os.path.basename(name), name or None)
        mesh = bpy.data.meshes.new("film")
        mesh.from_pydata(batch.points, [], batch.faces)
        order = [i for face in batch.faces for i in face]
        mesh.uv_layers.new(name="UV").data.foreach_set("uv", [k for i in order for k in batch.uvs[i]])
        mesh.color_attributes.new("Tint", "FLOAT_COLOR", "CORNER").data.foreach_set("color", [k for i in order for k in batch.colors[i]])
        mesh.materials.append(materials[name])
        made.append(bpy.data.objects.new("film", mesh))
        bpy.context.collection.objects.link(made[-1])
    return made


# Cette méthode permet de préparer l'image : caméra, ciel, taille ; à refaire à chaque plan, car la scène est rebâtie.
def stage():
    scene = bpy.context.scene
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    bpy.context.collection.objects.link(camera)
    scene.camera = camera
    camera.data.sensor_fit, camera.data.clip_start, camera.data.clip_end = "VERTICAL", 0.4, 1500
    sky = bpy.data.worlds.new("Sky")
    sky.use_nodes = True
    next(n for n in sky.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (*view.linear((0.66, 0.85, 0.96)), 1)
    scene.world = sky
    for engine in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try:
            scene.render.engine = engine
            break
        except TypeError:
            continue
    scene.eevee.taa_render_samples = SAMPLES
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = WIDE, TALL
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 93
    return scene, camera


film = json.load(open(FILM, encoding="utf8"))
for plan in film["plans"]:
    if WANTED and plan["id"] not in WANTED:
        continue
    start = time.time()
    materials.clear()
    frames = plan["frames"]
    view.build(frames[len(frames) // 2]["eye"])
    scene, camera = stage()
    built = time.time() - start
    for index, shot in enumerate(frames):
        frame = Frame(shot["eye"], shot["look"])
        for item in shot["items"]:
            DRAW.get(item["kind"], draw_simple)(frame, item)
        made = send(frame)
        a, b = Vector(view.world(shot["eye"])), Vector(view.world(shot["look"]))
        camera.matrix_world = Matrix.Translation(a) @ (b - a).to_track_quat("-Z", "Y").to_matrix().to_4x4()
        camera.data.angle_y = math.radians(shot["fov"])
        scene.render.filepath = os.path.join(view.OUT, plan["id"], f"{index:04d}.jpg")
        bpy.ops.render.render(write_still=True)
        for thing in made:
            mesh = thing.data
            bpy.data.objects.remove(thing)
            bpy.data.meshes.remove(mesh)
    print(f"plan {plan['id']} : {len(frames)} images, monde {built:.1f} s, rendu {time.time() - start - built:.1f} s", flush=True)
