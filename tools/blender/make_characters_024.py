"""
Eldoria 0.2.4 - personagens low-poly proprios (Blender headless).

Gera 4 personagens originais, sem texturas externas, apenas materiais
coloridos simples (Principled BSDF), leves para o preset Baixo
(960x540, 256 MB VRAM / 6 GB RAM, iMac 2011):

  hero          heroi jogavel com espada, capa e cachecol   ~1.80 m
  npc_guardian  guardiao do vale com cajado-lanterna        ~1.86 m
  npc_villager  aldeaa com chapeu de palha e cesta          ~1.65 m
  pet_fox       Raposa de Aurora (pet)                      ~0.62 m

Convencoes (importante para a Godot 3.5):
  - Unidade: metros. Origem (no raiz) nos pes, no chao (z=0 no Blender,
    y=0 no .glb apos a conversao Y-up do glTF).
  - Frente do personagem: -Y no Blender. Como o exportador glTF converte
    (x, y, z) -> (x, z, -y), no .glb o personagem olha para +Z.
    Na Godot (frente = -Z), gire o no importado 180 graus em Y se quiser
    usar look_at / -Z como frente, ou trate +Z como frente.
  - Cada parte e um objeto/no separado com nome claro (Head, ArmUpper_R,
    LegLower_L, SwordBlade, Tail_3, ...) e pivo no centro da parte,
    para animacao simples por codigo (balancar bracos/pernas/cauda).
    Pose neutra, bracos levemente afastados do corpo. Sem rig esqueletico.
  - Lado _R/_L e o lado anatomico do personagem (ele olha para -Y,
    entao _R fica em x negativo e _L em x positivo).

Uso (headless, a partir da raiz do repo):
  blender --background --factory-startup \
      --python tools/blender/make_characters_024.py

Saidas:
  assets/models/characters/{hero,npc_guardian,npc_villager,pet_fox}.glb
  tools/blender/characters/{hero,npc_guardian,npc_villager,pet_fox}.blend
  ../characters-preview/{hero,npc_guardian,npc_villager,pet_fox,grupo}.png
  (pasta de previews ao lado do repo; mude com a variavel de ambiente
   ELDORIA_PREVIEW_DIR)
"""
import math
import os

import bpy
from mathutils import Vector

# --------------------------------------------------------------------------
# Infra
# --------------------------------------------------------------------------
def repo_root():
    try:
        here = os.path.dirname(os.path.abspath(__file__))
    except NameError:
        here = os.getcwd()
    # tools/blender/make_characters_024.py -> raiz dois niveis acima.
    return os.path.abspath(os.path.join(here, "..", ".."))


ROOT = repo_root()
MODELS_DIR = os.path.join(ROOT, "assets", "models", "characters")
BLEND_DIR = os.path.join(ROOT, "tools", "blender", "characters")
PREVIEW_DIR = os.environ.get(
    "ELDORIA_PREVIEW_DIR",
    os.path.abspath(os.path.join(ROOT, "..", "characters-preview")))

OX = 0.0   # deslocamento x do personagem atual (foto de grupo)
OY = 0.0   # deslocamento y do personagem atual
CURRENT = []      # objetos do personagem atual
_MATS = {}


def P(x, y, z):
    return (x + OX, y + OY, z)


def clear_scene():
    global CURRENT, _MATS
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras,
                  bpy.data.lights, bpy.data.curves):
        for item in list(block):
            if item.users == 0:
                block.remove(item)
    CURRENT = []
    _MATS = {}


def mat(name, color, roughness=0.8, metallic=0.0, emission=None,
        emission_strength=0.0):
    """Material Principled simples (importa bem na Godot 3.5)."""
    if name in _MATS:
        return _MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        for key in ("Emission Color", "Emission"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = (*emission, 1.0)
                break
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    # diffuse mais claro so p/ o preview Workbench nao lavar as cores;
    # o .glb usa a Base Color do Principled, sem alteracao.
    m.diffuse_color = (*(min(1.0, c ** 0.45) for c in color), 1.0)
    _MATS[name] = m
    return m


def finish(obj, material, name, smooth=True):
    obj.name = name
    if material is not None:
        obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = smooth
    CURRENT.append(obj)
    return obj


def ell(name, material, loc, radii, seg=9, rings=6, rot=(0, 0, 0),
        smooth=True):
    """Elipsoide (esfera UV escalada): cabeca, maos, focinho, etc."""
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=seg, ring_count=rings, radius=1.0,
        location=P(*loc), rotation=rot)
    obj = bpy.context.active_object
    obj.scale = radii
    return finish(obj, material, name, smooth)


def cone(name, material, loc, r1, r2, depth, verts=10, rot=(0, 0, 0),
         scale=(1, 1, 1), smooth=False):
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts, radius1=r1, radius2=r2, depth=depth,
        location=P(*loc), rotation=rot)
    obj = bpy.context.active_object
    obj.scale = scale
    return finish(obj, material, name, smooth)


def cyl(name, material, loc, radius, depth, verts=10, rot=(0, 0, 0),
        scale=(1, 1, 1), smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=verts, radius=radius, depth=depth,
        location=P(*loc), rotation=rot)
    obj = bpy.context.active_object
    obj.scale = scale
    return finish(obj, material, name, smooth)


def torus(name, material, loc, major, minor, rot=(0, 0, 0),
          scale=(1, 1, 1), major_seg=12, minor_seg=5):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major, minor_radius=minor,
        major_segments=major_seg, minor_segments=minor_seg,
        location=P(*loc), rotation=rot)
    obj = bpy.context.active_object
    obj.scale = scale
    return finish(obj, material, name, True)


def box(name, material, loc, dims, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=P(*loc), rotation=rot)
    obj = bpy.context.active_object
    obj.scale = dims
    return finish(obj, material, name, False)


def limb(name, material, a, b, r1, r2, verts=8, smooth=True):
    """Cone truncado do ponto a (raio r1) ao ponto b (raio r2)."""
    va, vb = Vector(a), Vector(b)
    d = vb - va
    mid = (va + vb) / 2.0
    bpy.ops.mesh.primitive_cone_add(
        vertices=verts, radius1=r1, radius2=r2, depth=d.length,
        location=P(mid.x, mid.y, mid.z))
    obj = bpy.context.active_object
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(
        d.normalized())
    return finish(obj, material, name, smooth)


def custom(name, material, verts, faces, loc=(0, 0, 0), rot=(0, 0, 0),
           smooth=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = P(*loc)
    obj.rotation_euler = rot
    return finish(obj, material, name, smooth)


def tapered_box(name, material, loc, bot, top, height, rot=(0, 0, 0)):
    """Caixa afunilada: bot/top = (meia-largura x, meia-profundidade y)."""
    hb, ht, h = bot, top, height / 2.0
    verts = [(-hb[0], -hb[1], -h), (hb[0], -hb[1], -h),
             (hb[0], hb[1], -h), (-hb[0], hb[1], -h),
             (-ht[0], -ht[1], h), (ht[0], -ht[1], h),
             (ht[0], ht[1], h), (-ht[0], ht[1], h)]
    faces = [(0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (3, 0, 4, 7),
             (4, 5, 6, 7), (3, 2, 1, 0)]
    return custom(name, material, verts, faces, loc, rot)


def cape(name, material, top_z, bot_z, top_half, bot_half, top_y, bot_y):
    """Capa atras do corpo (+Y), grade curva com espessura (Solidify)."""
    cols, rows = 4, 5
    verts = []
    for r in range(rows):
        t = r / (rows - 1)              # 0 topo -> 1 barra
        z = top_z + (bot_z - top_z) * t
        half = top_half + (bot_half - top_half) * t
        y = top_y + (bot_y - top_y) * (t ** 1.4)
        for c in range(cols):
            s = c / (cols - 1) * 2 - 1  # -1 .. 1
            # bordas um pouco para a frente, centro para tras
            verts.append((s * half, y - 0.05 * (s * s), z))
    faces = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            a = r * cols + c
            faces.append((a, a + 1, a + cols + 1, a + cols))
    obj = custom(name, material, verts, faces, loc=(0, 0, 0), smooth=True)
    mod = obj.modifiers.new("Espessura", "SOLIDIFY")
    mod.thickness = 0.025
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def face(prefix, skin, eye_dark, white, blush, cx, cy, cz, r,
         brow_mat=None, mouth=True):
    """Olhos (branco+iris), sobrancelhas, nariz, boca e bochechas.
    (cx,cy,cz) = centro da cabeca, r = raio aproximado; frente = -Y."""
    for side, sx in (("R", -1), ("L", 1)):
        ex = cx + sx * r * 0.38
        ey = cy - r * 0.86
        ez = cz + r * 0.08
        ell(prefix + "_EyeWhite_" + side, white, (ex, ey, ez),
            (r * 0.20, r * 0.10, r * 0.26), seg=7, rings=5)
        ell(prefix + "_Eye_" + side, eye_dark, (ex, ey - r * 0.07, ez),
            (r * 0.11, r * 0.06, r * 0.16), seg=7, rings=5)
        if brow_mat is not None:
            box(prefix + "_Brow_" + side, brow_mat,
                (ex, ey - r * 0.03, ez + r * 0.42),
                (r * 0.34, r * 0.07, r * 0.09),
                rot=(0, 0, sx * math.radians(-8)))
        if blush is not None:
            ell(prefix + "_Cheek_" + side, blush,
                (cx + sx * r * 0.62, cy - r * 0.72, cz - r * 0.28),
                (r * 0.20, r * 0.07, r * 0.13), seg=7, rings=4)
    ell(prefix + "_Nose", skin, (cx, cy - r * 0.97, cz - r * 0.18),
        (r * 0.13, r * 0.12, r * 0.16), seg=7, rings=5)
    if mouth:
        ell(prefix + "_Mouth", eye_dark, (cx, cy - r * 0.90, cz - r * 0.48),
            (r * 0.17, r * 0.055, r * 0.06), seg=7, rings=4)


def arm(prefix, side, sx, shoulder, elbow, wrist, sleeve, forearm_mat,
        hand_mat, r_up=0.085, r_fore=0.065):
    limb(prefix + "_ArmUpper_" + side, sleeve, shoulder, elbow,
         r_up, r_up * 0.82)
    limb(prefix + "_ArmLower_" + side, forearm_mat, elbow, wrist,
         r_fore * 1.12, r_fore * 0.9)
    ell(prefix + "_Hand_" + side, hand_mat,
        (wrist[0] + sx * 0.01, wrist[1], wrist[2] - 0.055),
        (0.055, 0.05, 0.075), seg=7, rings=5)


def leg(prefix, side, sx, hip, knee, ankle, pants, boot, toe_y=-0.045):
    limb(prefix + "_LegUpper_" + side, pants, hip, knee, 0.105, 0.082)
    limb(prefix + "_LegLower_" + side, boot, knee, ankle, 0.082, 0.062)
    # bota: cano curto + pe apontando para a frente (-Y)
    cyl(prefix + "_BootCuff_" + side, boot,
        (ankle[0], ankle[1], ankle[2] + 0.07), 0.078, 0.17, verts=9)
    ell(prefix + "_Boot_" + side, boot,
        (ankle[0], ankle[1] + toe_y, 0.055), (0.075, 0.14, 0.058),
        seg=9, rings=6)


# --------------------------------------------------------------------------
# Heroi jogavel (~1.80 m)
# --------------------------------------------------------------------------
def build_hero(clear=True):
    if clear:
        clear_scene()
    skin = mat("Hero_Skin", (0.96, 0.72, 0.55), 0.65)
    hair = mat("Hero_Hair", (0.30, 0.16, 0.08), 0.85)
    tunic = mat("Hero_Tunic", (0.07, 0.38, 0.42), 0.85)        # verde-azulado
    tunic_dark = mat("Hero_TunicDark", (0.05, 0.26, 0.30), 0.85)
    armor = mat("Hero_Armor", (0.62, 0.72, 0.78), 0.38, metallic=0.75)
    gold = mat("Hero_Gold", (0.95, 0.66, 0.20), 0.35, metallic=0.8)
    leather = mat("Hero_Leather", (0.38, 0.22, 0.12), 0.9)
    pants = mat("Hero_Pants", (0.16, 0.20, 0.38), 0.9)          # azul-marinho
    scarf = mat("Hero_Scarf", (0.85, 0.30, 0.18), 0.9)          # coral
    cape_mat = mat("Hero_Cape", (0.06, 0.30, 0.38), 0.9)
    blade = mat("Hero_Blade", (0.80, 0.90, 0.95), 0.22, metallic=0.9,
                emission=(0.15, 0.55, 0.60), emission_strength=0.35)
    gem = mat("Hero_Gem", (0.20, 0.90, 0.90), 0.25,
              emission=(0.10, 0.80, 0.85), emission_strength=1.6)
    white = mat("Hero_EyeWhite", (0.98, 0.98, 0.98), 0.4)
    dark = mat("Hero_EyeDark", (0.10, 0.07, 0.06), 0.4)
    blush = mat("Hero_Blush", (0.96, 0.55, 0.45), 0.8)

    # --- pernas e botas (quadril ~0.88) ---
    for side, sx in (("R", -1), ("L", 1)):
        leg("Hero", side, sx,
            hip=(sx * 0.13, 0, 0.90), knee=(sx * 0.15, -0.01, 0.52),
            ankle=(sx * 0.16, 0, 0.10), pants=pants, boot=leather)
        torus("Hero_BootTrim_" + side, gold, (sx * 0.16, 0, 0.17),
              0.078, 0.014, major_seg=9, minor_seg=4)

    # --- torso: tunica afunilada + peitoral de armadura + cinto ---
    cone("Hero_TunicSkirt", tunic_dark, (0, 0, 0.94), 0.27, 0.21, 0.30,
         verts=12, scale=(1.0, 0.78, 1.0), smooth=True)
    cone("Hero_Torso", tunic, (0, 0, 1.16), 0.215, 0.255, 0.46,
         verts=12, scale=(1.08, 0.76, 1.0), smooth=True)
    ell("Hero_Chestplate", armor, (0, -0.095, 1.20), (0.215, 0.105, 0.205),
        seg=11, rings=7)
    box("Hero_ChestTrim", gold, (0, -0.19, 1.335), (0.24, 0.02, 0.03))
    ell("Hero_ChestGem", gem, (0, -0.205, 1.20), (0.045, 0.025, 0.06),
        seg=7, rings=5)
    cyl("Hero_Belt", leather, (0, 0, 0.99), 0.235, 0.09, verts=10,
        scale=(1.05, 0.80, 1.0))
    box("Hero_Buckle", gold, (0, -0.195, 0.99), (0.09, 0.03, 0.06))
    # bolsinha no cinto
    tapered_box("Hero_Pouch", leather, (0.24, -0.06, 0.92),
                bot=(0.055, 0.045), top=(0.065, 0.05), height=0.13)
    box("Hero_PouchFlap", tunic_dark, (0.24, -0.115, 0.965), (0.10, 0.02, 0.04))

    # --- capa e cachecol ---
    cape("Hero_Cape", cape_mat, top_z=1.36, bot_z=0.38,
         top_half=0.27, bot_half=0.40, top_y=0.17, bot_y=0.36)
    torus("Hero_Scarf", scarf, (0, -0.01, 1.40), 0.155, 0.055,
          rot=(math.radians(10), 0, 0), scale=(1.0, 0.92, 1.0),
          major_seg=10, minor_seg=4)
    tapered_box("Hero_ScarfTail", scarf, (0.24, 0.02, 1.14),
                bot=(0.045, 0.02), top=(0.058, 0.024), height=0.36,
                rot=(math.radians(4), 0, math.radians(10)))

    # --- ombreiras e bracos (levemente afastados) ---
    for side, sx in (("R", -1), ("L", 1)):
        ell("Hero_Pauldron_" + side, armor, (sx * 0.30, 0, 1.335),
            (0.135, 0.125, 0.105), seg=9, rings=6)
        ell("Hero_PauldronStud_" + side, gold, (sx * 0.415, -0.02, 1.36),
            (0.028, 0.04, 0.04), seg=7, rings=5)
    arm("Hero", "R", -1, (-0.31, 0, 1.30), (-0.43, -0.03, 1.04),
        (-0.47, -0.07, 0.80), tunic, armor, leather)
    arm("Hero", "L", 1, (0.31, 0, 1.30), (0.43, -0.02, 1.04),
        (0.46, -0.05, 0.81), tunic, armor, leather)
    # punhos dourados
    for side, sx in (("R", -1), ("L", 1)):
        cyl("Hero_Cuff_" + side, gold, (sx * 0.465, -0.06, 0.85),
            0.072, 0.06, verts=8, rot=(math.radians(8), sx * math.radians(10), 0))

    # --- espada na mao direita (x negativo), lamina para cima/fora ---
    grip = Vector((-0.48, -0.07, 0.74))
    axis = Vector((-0.30, -0.10, 1.0)).normalized()
    pommel = grip - axis * 0.09
    guard_c = grip + axis * 0.10
    tip = grip + axis * 0.92
    limb("Hero_SwordGrip", leather, tuple(pommel), tuple(guard_c),
         0.028, 0.028, verts=8)
    ell("Hero_SwordPommel", gold, tuple(pommel), (0.042, 0.042, 0.042),
        seg=7, rings=5)
    guard = box("Hero_SwordGuard", gold, tuple(guard_c), (0.24, 0.045, 0.04))
    guard.rotation_mode = "QUATERNION"
    guard.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(axis)
    blade_obj = limb("Hero_SwordBlade", blade, tuple(guard_c), tuple(tip),
                     0.052, 0.004, verts=4, smooth=False)
    blade_obj.scale = (1.0, 0.30, 1.0)
    ell("Hero_SwordGem", gem, tuple(guard_c + Vector((0, -0.035, 0))),
        (0.030, 0.018, 0.030), seg=7, rings=5)

    # --- pescoco, cabeca e rosto ---
    cyl("Hero_Neck", skin, (0, 0, 1.42), 0.075, 0.14, verts=10)
    ell("Hero_Head", skin, (0, -0.01, 1.60), (0.205, 0.19, 0.23),
        seg=11, rings=7)
    for side, sx in (("R", -1), ("L", 1)):
        ell("Hero_Ear_" + side, skin, (sx * 0.20, 0.0, 1.59),
            (0.035, 0.045, 0.06), seg=7, rings=5)
    face("Hero", skin, dark, white, blush, 0, -0.01, 1.60, 0.205,
         brow_mat=hair)

    # --- cabelo: capacete + franja espetada + laterais ---
    ell("Hero_Hair", hair, (0, 0.035, 1.665), (0.225, 0.21, 0.225),
        seg=11, rings=7)
    fringe = [(-0.13, -0.15, 1.735, 18), (-0.045, -0.18, 1.76, 6),
              (0.05, -0.18, 1.76, -6), (0.14, -0.145, 1.725, -18)]
    for i, (x, y, z, tilt) in enumerate(fringe):
        cone("Hero_HairSpike_%d" % i, hair, (x, y, z), 0.052, 0.008, 0.17,
             verts=7, rot=(math.radians(115), 0, math.radians(tilt)),
             smooth=True)
    cone("Hero_HairTop", hair, (0.02, 0.03, 1.845), 0.065, 0.01, 0.16,
         verts=7, rot=(math.radians(-18), math.radians(-12), 0), smooth=True)
    for side, sx in (("R", -1), ("L", 1)):
        cone("Hero_HairSide_" + side, hair, (sx * 0.20, -0.03, 1.58),
             0.055, 0.012, 0.24, verts=7,
             rot=(math.radians(6), sx * math.radians(10), 0), smooth=True)
    # faixa dourada na testa com gema de Aurora
    torus("Hero_Headband", gold, (0, 0.005, 1.705), 0.205, 0.022,
          rot=(math.radians(8), 0, 0), scale=(1.0, 0.94, 1.0),
          major_seg=12, minor_seg=4)
    ell("Hero_HeadbandGem", gem, (0, -0.20, 1.72), (0.035, 0.02, 0.045),
        seg=7, rings=5)


# --------------------------------------------------------------------------
# Guardiao do vale (~1.90 m) com cajado-lanterna
# --------------------------------------------------------------------------
def build_guardian(clear=True):
    if clear:
        clear_scene()
    skin = mat("Guardian_Skin", (0.78, 0.52, 0.36), 0.65)
    beard = mat("Guardian_Beard", (0.82, 0.84, 0.86), 0.95)
    robe = mat("Guardian_Robe", (0.13, 0.34, 0.22), 0.9)        # verde-floresta
    robe_dark = mat("Guardian_RobeDark", (0.09, 0.24, 0.16), 0.9)
    bronze = mat("Guardian_Bronze", (0.72, 0.48, 0.22), 0.4, metallic=0.8)
    leather = mat("Guardian_Leather", (0.34, 0.20, 0.11), 0.9)
    wood = mat("Guardian_Wood", (0.36, 0.23, 0.13), 0.9)
    amber = mat("Guardian_LanternGlass", (1.0, 0.66, 0.20), 0.35,
                emission=(1.0, 0.58, 0.14), emission_strength=2.6)
    white = mat("Guardian_EyeWhite", (0.98, 0.98, 0.98), 0.4)
    dark = mat("Guardian_EyeDark", (0.09, 0.06, 0.05), 0.4)

    for side, sx in (("R", -1), ("L", 1)):
        leg("Guardian", side, sx,
            hip=(sx * 0.14, 0, 0.94), knee=(sx * 0.16, -0.01, 0.55),
            ankle=(sx * 0.17, 0, 0.10), pants=robe_dark, boot=leather)

    # manto longo afunilado + peitoral de bronze + cinto com fivela
    cone("Guardian_RobeSkirt", robe_dark, (0, 0, 0.86), 0.34, 0.24, 0.62,
         verts=12, scale=(1.0, 0.80, 1.0), smooth=True)
    cone("Guardian_Torso", robe, (0, 0, 1.24), 0.235, 0.27, 0.48,
         verts=12, scale=(1.10, 0.78, 1.0), smooth=True)
    ell("Guardian_Chestplate", bronze, (0, -0.105, 1.29),
        (0.23, 0.11, 0.215), seg=11, rings=7)
    ell("Guardian_ChestMedallion", amber, (0, -0.22, 1.24),
        (0.05, 0.025, 0.065), seg=7, rings=5)
    cyl("Guardian_Belt", leather, (0, 0, 1.06), 0.255, 0.10, verts=12,
        scale=(1.06, 0.81, 1.0))
    box("Guardian_Buckle", bronze, (0, -0.21, 1.06), (0.12, 0.03, 0.075))
    cape("Guardian_Cape", robe_dark, top_z=1.44, bot_z=0.30,
         top_half=0.30, bot_half=0.44, top_y=0.19, bot_y=0.40)

    # ombreiras de bronze
    for side, sx in (("R", -1), ("L", 1)):
        ell("Guardian_Pauldron_" + side, bronze, (sx * 0.325, 0, 1.42),
            (0.145, 0.135, 0.11), seg=9, rings=6)
    # braco direito solto; esquerdo (x+) segura o cajado
    arm("Guardian", "R", -1, (-0.33, 0, 1.38), (-0.45, -0.02, 1.10),
        (-0.48, -0.05, 0.86), robe, robe_dark, skin, r_up=0.095)
    arm("Guardian", "L", 1, (0.33, 0, 1.38), (0.47, -0.04, 1.14),
        (0.52, -0.10, 1.04), robe, robe_dark, skin, r_up=0.095)
    cyl("Guardian_Cuff_R", bronze, (-0.48, -0.045, 0.92), 0.075, 0.07,
        verts=10, rot=(math.radians(6), math.radians(-10), 0))
    cyl("Guardian_Cuff_L", bronze, (0.495, -0.09, 1.06), 0.075, 0.07,
        verts=10, rot=(math.radians(20), math.radians(12), 0))

    # --- cajado com lanterna pendurada (x = 0.52) ---
    cyl("Guardian_Staff", wood, (0.52, -0.10, 1.02), 0.032, 2.04, verts=8)
    cone("Guardian_StaffTip", bronze, (0.52, -0.10, 2.10), 0.045, 0.006,
         0.16, verts=8)
    limb("Guardian_StaffArm", wood, (0.52, -0.10, 1.98),
         (0.74, -0.10, 1.94), 0.026, 0.022, verts=8)
    cyl("Guardian_LanternChain", bronze, (0.74, -0.10, 1.87), 0.012, 0.12,
        verts=6)
    cone("Guardian_LanternRoof", robe, (0.74, -0.10, 1.80), 0.13, 0.02,
         0.10, verts=4, rot=(0, 0, math.radians(45)))
    box("Guardian_LanternGlass", amber, (0.74, -0.10, 1.66),
        (0.15, 0.15, 0.19))
    box("Guardian_LanternBase", bronze, (0.74, -0.10, 1.55),
        (0.17, 0.17, 0.03))
    for i, (dx, dy) in enumerate(((1, 1), (1, -1), (-1, 1), (-1, -1))):
        box("Guardian_LanternCorner_%d" % i, bronze,
            (0.74 + dx * 0.082, -0.10 + dy * 0.082, 1.665),
            (0.024, 0.024, 0.20))
    torus("Guardian_StaffRing", bronze, (0.52, -0.10, 1.55), 0.045, 0.014,
          major_seg=10, minor_seg=4)

    # --- cabeca, capuz, barba ---
    cyl("Guardian_Neck", skin, (0, 0, 1.50), 0.08, 0.14, verts=10)
    ell("Guardian_Head", skin, (0, -0.02, 1.68), (0.20, 0.185, 0.225),
        seg=11, rings=7)
    face("Guardian", skin, dark, white, None, 0, -0.02, 1.68, 0.20,
         brow_mat=None, mouth=False)
    # capuz: esfera atras/acima + ponta caindo nas costas
    ell("Guardian_Hood", robe, (0, 0.055, 1.72), (0.245, 0.23, 0.26),
        seg=11, rings=8)
    cone("Guardian_HoodPoint", robe_dark, (0, 0.20, 1.62), 0.11, 0.015,
         0.42, verts=8, rot=(math.radians(38), 0, 0), smooth=True)
    torus("Guardian_HoodTrim", bronze, (0, -0.115, 1.70), 0.205, 0.02,
          rot=(math.radians(90), 0, 0), scale=(1.0, 1.12, 1.0),
          major_seg=12, minor_seg=4)
    # barba longa + bigode (boca escondida)
    cone("Guardian_Beard", beard, (0, -0.16, 1.37), 0.055, 0.16, 0.44,
         verts=10, scale=(1.12, 0.58, 1.0), smooth=True)
    for side, sx in (("R", -1), ("L", 1)):
        ell("Guardian_Mustache_" + side, beard,
            (sx * 0.065, -0.185, 1.575), (0.07, 0.038, 0.042),
            seg=7, rings=5, rot=(0, 0, sx * math.radians(18)))


# --------------------------------------------------------------------------
# Aldeaa (~1.65 m) com chapeu de palha e cesta de macas
# --------------------------------------------------------------------------
def build_villager(clear=True):
    if clear:
        clear_scene()
    skin = mat("Villager_Skin", (0.88, 0.60, 0.42), 0.65)
    hair = mat("Villager_Hair", (0.16, 0.09, 0.06), 0.85)
    dress = mat("Villager_Dress", (0.88, 0.38, 0.30), 0.9)     # coral
    dress_dark = mat("Villager_DressDark", (0.72, 0.27, 0.22), 0.9)
    apron = mat("Villager_Apron", (0.97, 0.90, 0.76), 0.9)     # creme
    straw = mat("Villager_Straw", (0.92, 0.76, 0.42), 0.95)
    ribbon = mat("Villager_Ribbon", (0.10, 0.55, 0.55), 0.85)
    leather = mat("Villager_Leather", (0.40, 0.24, 0.13), 0.9)
    basket_mat = mat("Villager_Basket", (0.66, 0.46, 0.26), 0.95)
    apple = mat("Villager_Apple", (0.85, 0.16, 0.14), 0.55)
    apple2 = mat("Villager_AppleGold", (0.95, 0.70, 0.18), 0.55)
    leaf = mat("Villager_Leaf", (0.20, 0.55, 0.24), 0.85)
    white = mat("Villager_EyeWhite", (0.98, 0.98, 0.98), 0.4)
    dark = mat("Villager_EyeDark", (0.09, 0.06, 0.05), 0.4)
    blush = mat("Villager_Blush", (0.95, 0.50, 0.42), 0.8)

    # sapatinhos sob a barra do vestido
    for side, sx in (("R", -1), ("L", 1)):
        limb("Villager_LegLower_" + side, skin, (sx * 0.11, 0, 0.34),
             (sx * 0.12, -0.01, 0.08), 0.062, 0.05)
        ell("Villager_Shoe_" + side, leather, (sx * 0.12, -0.075, 0.055),
            (0.07, 0.14, 0.055), seg=8, rings=5)
        ell("Villager_ShoeBow_" + side, ribbon, (sx * 0.12, -0.17, 0.095),
            (0.045, 0.03, 0.025), seg=7, rings=4)

    # vestido rodado + barra + avental
    cone("Villager_DressSkirt", dress, (0, 0, 0.60), 0.41, 0.20, 0.84,
         verts=14, scale=(1.0, 0.88, 1.0), smooth=True)
    torus("Villager_DressHem", dress_dark, (0, 0, 0.20), 0.395, 0.028,
          scale=(1.0, 0.88, 1.0), major_seg=12, minor_seg=4)
    cone("Villager_Torso", dress, (0, 0, 1.12), 0.195, 0.225, 0.40,
         verts=12, scale=(1.05, 0.78, 1.0), smooth=True)
    ell("Villager_Apron", apron, (0, -0.20, 0.84), (0.19, 0.055, 0.44),
        seg=10, rings=7, rot=(math.radians(9), 0, 0))
    box("Villager_ApronPocket", ribbon, (0.09, -0.285, 0.55),
        (0.11, 0.025, 0.11), rot=(math.radians(10), 0, 0))
    cyl("Villager_Sash", ribbon, (0, 0, 0.95), 0.215, 0.08, verts=12,
        scale=(1.05, 0.80, 1.0))
    # laco nas costas
    for side, sx in (("R", -1), ("L", 1)):
        cone("Villager_Bow_" + side, ribbon, (sx * 0.10, 0.19, 0.97),
             0.02, 0.075, 0.16, verts=7,
             rot=(math.radians(90), 0, sx * math.radians(55)), smooth=True)
    ell("Villager_BowKnot", ribbon, (0, 0.185, 0.97), (0.04, 0.035, 0.04),
        seg=7, rings=5)
    # gola branca
    torus("Villager_Collar", apron, (0, -0.01, 1.315), 0.125, 0.038,
          rot=(math.radians(12), 0, 0), scale=(1.0, 0.9, 1.0),
          major_seg=10, minor_seg=4)

    # bracos: manga bufante + antebraco de pele; esquerdo segura a cesta
    for side, sx in (("R", -1), ("L", 1)):
        ell("Villager_Sleeve_" + side, dress, (sx * 0.265, 0, 1.24),
            (0.105, 0.10, 0.115), seg=8, rings=5)
    arm("Villager", "R", -1, (-0.27, 0, 1.22), (-0.38, -0.03, 1.00),
        (-0.42, -0.06, 0.79), dress, skin, skin, r_up=0.07, r_fore=0.055)
    arm("Villager", "L", 1, (0.27, 0, 1.22), (0.39, -0.04, 1.01),
        (0.44, -0.09, 0.84), dress, skin, skin, r_up=0.07, r_fore=0.055)

    # --- cesta de macas na mao esquerda ---
    bx, by = 0.47, -0.10
    cone("Villager_Basket", basket_mat, (bx, by, 0.62), 0.125, 0.175, 0.24,
         verts=12, smooth=True)
    torus("Villager_BasketRim", leather, (bx, by, 0.74), 0.175, 0.022,
          major_seg=12, minor_seg=4)
    torus("Villager_BasketBand", leather, (bx, by, 0.60), 0.152, 0.016,
          major_seg=12, minor_seg=4)
    torus("Villager_BasketHandle", basket_mat, (bx, by, 0.76), 0.165, 0.02,
          rot=(0, math.radians(90), 0), major_seg=12, minor_seg=4)
    apples = [(-0.07, -0.04, apple), (0.06, -0.06, apple2),
              (0.0, 0.07, apple), (-0.02, -0.01, apple2)]
    for i, (dx, dy, m) in enumerate(apples):
        ell("Villager_Apple_%d" % i, m, (bx + dx, by + dy, 0.78),
            (0.052, 0.052, 0.05), seg=7, rings=5)
        cyl("Villager_AppleStem_%d" % i, leather,
            (bx + dx, by + dy, 0.835), 0.008, 0.035, verts=5)
    ell("Villager_AppleLeaf", leaf, (bx + 0.03, by - 0.02, 0.83),
        (0.04, 0.015, 0.02), seg=7, rings=4, rot=(0, 0, math.radians(30)))

    # --- cabeca, cabelo com coque e trancas, chapeu de palha ---
    cyl("Villager_Neck", skin, (0, 0, 1.33), 0.065, 0.12, verts=10)
    ell("Villager_Head", skin, (0, -0.01, 1.50), (0.19, 0.175, 0.215),
        seg=11, rings=7)
    for side, sx in (("R", -1), ("L", 1)):
        ell("Villager_Ear_" + side, skin, (sx * 0.185, 0.0, 1.49),
            (0.032, 0.042, 0.055), seg=7, rings=5)
    face("Villager", skin, dark, white, blush, 0, -0.01, 1.50, 0.19,
         brow_mat=hair)
    ell("Villager_Hair", hair, (0, 0.04, 1.555), (0.21, 0.20, 0.215),
        seg=11, rings=7)
    ell("Villager_HairBun", hair, (0, 0.16, 1.66), (0.095, 0.09, 0.09),
        seg=8, rings=5)
    for side, sx in (("R", -1), ("L", 1)):
        limb("Villager_Braid_" + side, hair, (sx * 0.20, -0.04, 1.50),
             (sx * 0.225, -0.07, 1.16), 0.040, 0.026, verts=8)
        ell("Villager_BraidTie_" + side, ribbon,
            (sx * 0.227, -0.07, 1.13), (0.034, 0.034, 0.03),
            seg=7, rings=5)
        cone("Villager_BraidTip_" + side, hair, (sx * 0.228, -0.07, 1.06),
             0.008, 0.032, 0.10, verts=7, smooth=True)
    # chapeu: aba larga + copa + fita + florzinha
    cone("Villager_HatBrim", straw, (0, 0.01, 1.665), 0.34, 0.20, 0.055,
         verts=16, rot=(math.radians(4), 0, 0), smooth=True)
    ell("Villager_HatCrown", straw, (0, 0.015, 1.695), (0.20, 0.19, 0.115),
        seg=9, rings=6)
    torus("Villager_HatRibbon", ribbon, (0, 0.012, 1.665), 0.20, 0.028,
          rot=(math.radians(4), 0, 0), scale=(1.0, 0.95, 1.0),
          major_seg=12, minor_seg=4)
    ell("Villager_HatFlower", dress, (0.17, -0.13, 1.68),
        (0.05, 0.035, 0.05), seg=7, rings=5)
    ell("Villager_HatFlowerCore", straw, (0.185, -0.16, 1.685),
        (0.025, 0.02, 0.025), seg=7, rings=5)


# --------------------------------------------------------------------------
# Raposa de Aurora (~0.62 m de altura nas orelhas)
# --------------------------------------------------------------------------
def build_fox(clear=True):
    if clear:
        clear_scene()
    fur = mat("Fox_Fur", (0.92, 0.46, 0.14), 0.9)               # laranja
    fur_dark = mat("Fox_FurDark", (0.78, 0.33, 0.10), 0.9)
    cream = mat("Fox_Cream", (0.99, 0.93, 0.82), 0.9)
    dark = mat("Fox_Dark", (0.16, 0.10, 0.08), 0.6)
    pink = mat("Fox_InnerEar", (0.97, 0.62, 0.58), 0.85)
    crystal = mat("Fox_Crystal", (0.25, 0.90, 0.92), 0.25,
                  emission=(0.12, 0.80, 0.85), emission_strength=1.8)
    white = mat("Fox_EyeWhite", (0.98, 0.98, 0.98), 0.4)

    # corpo horizontal (cabeca na frente -Y, cauda atras +Y)
    ell("Fox_Body", fur, (0, 0.02, 0.34), (0.165, 0.27, 0.155),
        seg=11, rings=8)
    ell("Fox_Chest", cream, (0, -0.20, 0.30), (0.125, 0.13, 0.14),
        seg=9, rings=7)
    ell("Fox_Belly", cream, (0, 0.03, 0.245), (0.13, 0.21, 0.10),
        seg=9, rings=6)
    # cristalzinho de Aurora no peito
    cone("Fox_ChestCrystal", crystal, (0, -0.30, 0.27), 0.010, 0.032,
         0.09, verts=6, rot=(math.radians(180), 0, 0))

    # patas (frente/traseiras) com meias escuras e pezinhos
    for name, x, y in (("Front_R", -0.095, -0.17), ("Front_L", 0.095, -0.17),
                       ("Back_R", -0.115, 0.20), ("Back_L", 0.115, 0.20)):
        limb("Fox_Leg_" + name, fur, (x, y, 0.30), (x, y, 0.13),
             0.052, 0.042, verts=8)
        limb("Fox_Sock_" + name, dark, (x, y, 0.14), (x, y - 0.01, 0.05),
             0.043, 0.038, verts=8)
        ell("Fox_Paw_" + name, dark, (x, y - 0.045, 0.038),
            (0.045, 0.068, 0.038), seg=7, rings=5)
    # coxas traseiras fofinhas
    for side, sx in (("R", -1), ("L", 1)):
        ell("Fox_Thigh_" + side, fur, (sx * 0.145, 0.19, 0.30),
            (0.085, 0.13, 0.14), seg=9, rings=6)

    # cauda grande e fofa curvando para cima, ponta creme
    tail_pts = [(0, 0.27, 0.34, 0.10), (0, 0.41, 0.38, 0.135),
                (0, 0.51, 0.47, 0.145), (0, 0.54, 0.59, 0.12)]
    for i, (x, y, z, r) in enumerate(tail_pts):
        ell("Fox_Tail_%d" % i, fur, (x, y, z),
            (r * 0.92, r * 1.05, r * 1.18), seg=9, rings=7)
    ell("Fox_TailTip", cream, (0, 0.52, 0.705), (0.078, 0.088, 0.10),
        seg=9, rings=7)

    # cabeca, bochechas, focinho
    ell("Fox_Head", fur, (0, -0.30, 0.47), (0.165, 0.155, 0.155),
        seg=11, rings=7)
    for side, sx in (("R", -1), ("L", 1)):
        cone("Fox_CheekTuft_" + side, cream, (sx * 0.145, -0.31, 0.39),
             0.055, 0.010, 0.15, verts=7,
             rot=(0, sx * math.radians(118), 0), smooth=True)
    ell("Fox_Muzzle", cream, (0, -0.435, 0.425), (0.088, 0.11, 0.072),
        seg=10, rings=7)
    ell("Fox_Nose", dark, (0, -0.555, 0.45), (0.035, 0.028, 0.026),
        seg=7, rings=5)
    ell("Fox_Mouth", dark, (0, -0.53, 0.395), (0.035, 0.02, 0.014),
        seg=7, rings=4)
    # olhos grandes e brilhantes
    for side, sx in (("R", -1), ("L", 1)):
        ell("Fox_EyeWhite_" + side, white, (sx * 0.082, -0.425, 0.515),
            (0.042, 0.026, 0.055), seg=7, rings=5)
        ell("Fox_Eye_" + side, dark, (sx * 0.082, -0.447, 0.515),
            (0.026, 0.016, 0.038), seg=7, rings=5)
        ell("Fox_EyeShine_" + side, white, (sx * 0.072, -0.46, 0.54),
            (0.011, 0.008, 0.014), seg=6, rings=4)
        ell("Fox_Cheek_" + side, pink, (sx * 0.125, -0.415, 0.43),
            (0.04, 0.02, 0.028), seg=7, rings=4)
    # orelhas pontudas com interior rosa e pontinha escura
    for side, sx in (("R", -1), ("L", 1)):
        cone("Fox_Ear_" + side, fur, (sx * 0.105, -0.27, 0.66),
             0.075, 0.008, 0.24, verts=8,
             rot=(math.radians(-6), sx * math.radians(14), 0),
             scale=(1.0, 0.62, 1.0), smooth=True)
        cone("Fox_EarInner_" + side, pink, (sx * 0.10, -0.30, 0.64),
             0.038, 0.006, 0.14, verts=8,
             rot=(math.radians(-6), sx * math.radians(14), 0),
             scale=(1.0, 0.4, 1.0), smooth=True)
    # mechinha de pelo entre as orelhas + cristalzinho na testa
    cone("Fox_HeadTuft", fur_dark, (0, -0.30, 0.625), 0.05, 0.008, 0.13,
         verts=7, rot=(math.radians(28), 0, 0), smooth=True)
    cone("Fox_ForeheadCrystal", crystal, (0, -0.44, 0.565), 0.005, 0.022,
         0.06, verts=6, rot=(math.radians(150), 0, 0))


# --------------------------------------------------------------------------
# Raiz, exportacao e render de conferencia
# --------------------------------------------------------------------------
# (slug, nome do no raiz, construtor, escala final, camera, alvo)
# A escala fica no no raiz do .glb e acerta a altura total:
# heroi ~1.81 m (com cabelo), guardiao ~1.86 m (capuz; cajado ~2.05 m),
# aldeaa ~1.65 m (com chapeu), raposa ~0.62 m (orelhas; ponta da
# cauda ~0.63 m).
CHARACTERS = [
    ("hero", "Hero", build_hero, 0.92, (1.7, -3.5, 1.35), (0, 0, 0.90)),
    ("npc_guardian", "Guardian", build_guardian, 0.94,
     (1.9, -3.9, 1.45), (0.1, 0, 1.0)),
    ("npc_villager", "Villager", build_villager, 0.91,
     (1.6, -3.2, 1.25), (0.05, 0, 0.82)),
    ("pet_fox", "Fox", build_fox, 0.80, (0.95, -1.75, 0.58),
     (0, -0.05, 0.32)),
]


def add_root(root_name, scale=1.0):
    """No raiz vazio nos pes; todas as partes viram filhas dele."""
    root = bpy.data.objects.new(root_name, None)
    bpy.context.collection.objects.link(root)
    root.location = (OX, OY, 0)
    bpy.context.view_layer.update()
    inv = root.matrix_world.inverted()
    for obj in CURRENT:
        obj.parent = root
        obj.matrix_parent_inverse = inv
    root.scale = (scale, scale, scale)  # depois: senao o inverse cancela
    bpy.context.view_layer.update()
    return root


def scene_stats(objects):
    tris = sum(len(p.vertices) - 2 for o in objects for p in o.data.polygons)
    xs, ys, zs = [], [], []
    for o in objects:
        for corner in o.bound_box:
            w = o.matrix_world @ Vector(corner)
            xs.append(w.x)
            ys.append(w.y)
            zs.append(w.z)
    return tris, (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs)), \
        min(zs), max(zs)


def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def render_preview(path, cam_loc, target, res=(800, 1000)):
    scene = bpy.context.scene
    # mundo claro e neutro
    world = bpy.data.worlds.new("PreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (0.90, 0.93, 0.96, 1.0)
    bg.inputs[1].default_value = 0.55

    # chao suave para sombra de contato
    bpy.ops.mesh.primitive_circle_add(
        vertices=32, radius=7.0, fill_type="NGON", location=(0, 0, 0))
    ground = bpy.context.active_object
    ground.name = "PreviewGround"
    gmat = bpy.data.materials.new("PreviewGroundMat")
    gmat.use_nodes = True
    gmat.node_tree.nodes["Principled BSDF"].inputs[
        "Base Color"].default_value = (0.82, 0.85, 0.80, 1.0)
    gmat.diffuse_color = (0.80, 0.84, 0.76, 1.0)
    ground.data.materials.append(gmat)
    bpy.ops.mesh.primitive_plane_add(size=30.0, location=(0, 3.5, 4.0),
                                     rotation=(math.radians(90), 0, 0))
    backdrop = bpy.context.active_object
    backdrop.name = "PreviewBackdrop"
    backdrop.data.materials.append(gmat)

    bpy.ops.object.light_add(type="SUN", location=(3, -4, 6))
    sun = bpy.context.active_object
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(52), math.radians(18),
                          math.radians(-32))
    bpy.ops.object.light_add(type="AREA", location=(-3.5, -4, 3))
    fill = bpy.context.active_object
    fill.data.energy = 260
    fill.data.size = 4
    look_at(fill, target)

    bpy.ops.object.camera_add(location=cam_loc)
    cam = bpy.context.active_object
    cam.data.lens = 52
    look_at(cam, target)
    scene.camera = cam

    # Workbench: rapido em headless/sem GPU e mostra as cores dos
    # materiais (diffuse_color). Eevee headless demora minutos por frame
    # em renderizacao por software; para conferencia visual basta isto.
    scene.render.engine = "BLENDER_WORKBENCH"
    shading = scene.display.shading
    shading.light = "STUDIO"
    shading.color_type = "MATERIAL"
    shading.show_cavity = True
    shading.cavity_type = "WORLD"
    shading.show_shadows = True
    shading.shadow_intensity = 0.55
    shading.studiolight_rotate_z = math.radians(-35)
    shading.background_type = "VIEWPORT"
    shading.background_color = (0.86, 0.90, 0.94)
    scene.display.render_aa = "FXAA"
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.35
    scene.render.filepath = path
    scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    print("PREVIEW_OK %s" % path)


def export_character(slug, root_name, builder, scale, cam_loc, target):
    global OX, OY
    OX, OY = 0.0, 0.0
    builder(clear=True)
    root = add_root(root_name, scale)
    bpy.context.view_layer.update()
    meshes = [o for o in CURRENT if o.type == "MESH"]
    tris, dims, zmin, zmax = scene_stats(meshes)

    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(BLEND_DIR, exist_ok=True)
    os.makedirs(PREVIEW_DIR, exist_ok=True)
    blend_path = os.path.join(BLEND_DIR, slug + ".blend")
    glb_path = os.path.join(MODELS_DIR, slug + ".glb")

    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.object.select_all(action="DESELECT")
    root.select_set(True)
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_apply=False,   # mantem pivos das partes p/ animar por codigo
        export_yup=True,      # frente -Y (Blender) -> +Z (glTF)
    )
    print("CHAR_STATS %s objects=%d tris=%d dims=%.2fx%.2fx%.2f "
          "zmin=%.3f zmax=%.3f glb_bytes=%d" % (
              slug, len(meshes), tris, dims[0], dims[1], dims[2],
              zmin, zmax, os.path.getsize(glb_path)))

    render_preview(os.path.join(PREVIEW_DIR, slug + ".png"), cam_loc, target)


def render_group():
    """Foto de grupo com os 4 personagens lado a lado."""
    global OX, OY, CURRENT
    clear_scene()
    spots = [(build_guardian, 0.94, -1.78, 0.05),
             (build_hero, 0.92, -0.60, -0.05),
             (build_villager, 0.91, 0.58, 0.0),
             (build_fox, 0.80, 1.50, -0.38)]
    for builder, scale, dx, dy in spots:
        OX, OY = dx, dy
        CURRENT = []
        builder(clear=False)
        add_root("GroupRoot", scale)
    OX, OY = 0.0, 0.0
    render_preview(os.path.join(PREVIEW_DIR, "grupo.png"),
                   (0.55, -6.5, 1.85), (-0.08, 0, 0.92), res=(1600, 1000))


def main():
    bpy.context.preferences.filepaths.save_version = 0  # sem .blend1
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0
    for slug, root_name, builder, scale, cam_loc, target in CHARACTERS:
        export_character(slug, root_name, builder, scale, cam_loc, target)
    render_group()
    print("MAKE_CHARACTERS_OK characters=%d" % len(CHARACTERS))


if __name__ == "__main__":
    main()
