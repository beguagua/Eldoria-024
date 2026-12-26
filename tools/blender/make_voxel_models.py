#!/usr/bin/env python3
"""Eldoria 0.2.4 - modelos 3D QUADRADOS (voxel/blocky) no Blender headless.

Correção de direção de arte: nada de low-poly arredondado "brinquedo de
bebê". Tudo é cubo/bloco chunky estilo aventura voxel (só o estilo das
referências em docs/DIRECAO_DE_ARTE.md; arte 100% original), com texturas
pixel-art próprias: 32px/bloco (voxel_*.png) e 64px/personagem
(char_*.png), sombra colorida roxo-azulada, sem preto/branco puros.

Gera .blend + .glb leves, substituindo os modelos usados pela Godot:
  godot/assets/models/characters/{hero,npc_guardian,npc_villager,pet_fox}.glb
  godot/assets/models/eldoria_{tree,cabin,lantern,crystal}_024.glb
  tools/blender/voxel/*.blend

Convenções (iguais às dos modelos anteriores, p/ não quebrar a Godot):
  - metros, origem nos pés (z=0 no Blender -> y=0 no .glb);
  - frente = -Y no Blender (-> +Z no .glb);
  - cada parte é um objeto nomeado com pivô no centro da parte.
Escala-alvo: herói ~1.80m, guardião ~1.95m, aldeã ~1.68m, raposa ~0.75m,
árvore ~4.4m, cabana ~4.6m de largura, lanterna ~2.0m, cristal ~1.25m
(a Godot normaliza personagens pela altura e escala props como antes).

Uso (a partir da raiz do repo):
  blender --background --factory-startup \
      --python tools/blender/make_voxel_models.py
"""
import math
import os

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
TEX_DIR = os.path.join(ROOT, "godot", "assets", "textures")
CHAR_DIR = os.path.join(ROOT, "godot", "assets", "models", "characters")
MODEL_DIR = os.path.join(ROOT, "godot", "assets", "models")
BLEND_DIR = os.path.join(ROOT, "tools", "blender", "voxel")

MATS = {}


def hex2rgb(h):
    # hex e sRGB; Principled/glTF trabalham em linear - converter, senao
    # a Godot clareia tudo (azul vira verde-agua, laranja vira amarelo).
    h = h.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


def mat(name, color=None, tex=None, emission=0.0, metallic=0.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.92
    bsdf.inputs["Metallic"].default_value = metallic
    if tex:
        img = bpy.data.images.load(os.path.join(TEX_DIR, tex))
        node = m.node_tree.nodes.new("ShaderNodeTexImage")
        node.image = img
        node.interpolation = "Closest"  # pixel-art nítida
        m.node_tree.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
    elif color:
        r, g, b = hex2rgb(color)
        bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
    if emission > 0:
        r, g, b = hex2rgb(color or "#FFCC88")
        bsdf.inputs["Emission Color"].default_value = (r, g, b, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission
    MATS[name] = m
    return m


def cube(name, loc, size, material, rot=(0, 0, 0), uv=(1.0, 1.0)):
    """Um bloco. material pode ser dict {direcao: material} p/ faces
    diferentes (frente '-y', tras '+y', lados 'x', topo '+z', base '-z')."""
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    ob = bpy.context.active_object
    ob.name = name
    ob.scale = size
    ob.rotation_euler = tuple(math.radians(a) for a in rot)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if uv != (1.0, 1.0):
        layer = ob.data.uv_layers.active
        for loop in layer.data:
            loop.uv = (loop.uv.x * uv[0], loop.uv.y * uv[1])
    if isinstance(material, dict):
        slots = []
        for key in ("-y", "+y", "x", "+z", "-z"):
            if key in material and material[key] not in slots:
                slots.append(material[key])
        for m in slots:
            ob.data.materials.append(m)
        for poly in ob.data.polygons:
            n = poly.normal
            if n.y < -0.5:
                key = "-y"
            elif n.y > 0.5:
                key = "+y"
            elif n.z > 0.5:
                key = "+z"
            elif n.z < -0.5:
                key = "-z"
            else:
                key = "x"
            poly.material_index = slots.index(material.get(key, slots[0]))
    else:
        ob.data.materials.append(material)
    return ob


def clear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for item in list(block):
            if item.users == 0:
                block.remove(item)
    MATS.clear()


def export(name, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(BLEND_DIR, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, name + ".blend"))
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(out_dir, name + ".glb"),
        export_format="GLB", export_apply=True, export_yup=True)
    tris = sum(len(o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    print(f"[voxel] {name}: {len(bpy.data.objects)} objetos, {tris} faces -> "
          f"{os.path.join(out_dir, name + '.glb')}")


# ------------------------------------------------------------------ herói
def hero():
    clear()
    skin = mat("Hero_Skin", "#EEB78C")
    face = mat("Hero_SkinFace", tex="char_hero_face.png")
    hair = mat("Hero_Hair", "#4E2E1C")
    tunic = mat("Hero_Tunic", "#126E74")
    tunic_front = mat("Hero_TunicFront", tex="char_hero_tunic.png")
    cape = mat("Hero_Cape", "#7E1A2A")
    scarf = mat("Hero_Scarf", "#D8542E")
    pants = mat("Hero_Pants", "#3E4A6E")
    leather = mat("Hero_Leather", "#6E482C")
    gold = mat("Hero_Gold", "#E8B04A", metallic=0.35)
    blade = mat("Hero_Blade", "#C8D2E2", metallic=0.55)
    for side, sx in (("L", 1), ("R", -1)):
        cube(f"Boot_{side}", (0.17 * sx, -0.03, 0.09), (0.24, 0.38, 0.18), leather)
        cube(f"Leg_{side}", (0.17 * sx, 0, 0.42), (0.26, 0.3, 0.52), pants)
        cube(f"Arm_{side}", (0.47 * sx, 0, 1.06), (0.22, 0.26, 0.58), tunic,
             rot=(0, 7 * sx, 0))
        cube(f"Hand_{side}", (0.52 * sx, 0, 0.74), (0.2, 0.22, 0.2), skin)
        cube(f"Shoulder_{side}", (0.44 * sx, 0, 1.36), (0.3, 0.34, 0.18), gold)
    cube("Torso", (0, 0, 1.08), (0.66, 0.4, 0.66),
         {"-y": tunic_front, "+y": cape, "x": tunic, "+z": tunic, "-z": leather})
    cube("Cape", (0, 0.27, 0.92), (0.62, 0.1, 0.98), cape, rot=(6, 0, 0))
    cube("CapeTrim", (0, 0.33, 0.46), (0.62, 0.08, 0.12), gold, rot=(6, 0, 0))
    cube("Scarf", (0, 0, 1.46), (0.5, 0.46, 0.16), scarf)
    cube("ScarfTail", (0.2, 0.26, 1.24), (0.2, 0.08, 0.42), scarf, rot=(8, 0, -6))
    cube("Head", (0, 0, 1.72), (0.54, 0.5, 0.52),
         {"-y": face, "+y": hair, "x": skin, "+z": hair, "-z": skin})
    cube("HairTop", (0, 0.03, 2.0), (0.58, 0.54, 0.14), hair)
    cube("HairBack", (0, 0.27, 1.78), (0.58, 0.1, 0.5), hair)
    # espada de blocos na mão direita
    cube("SwordGrip", (-0.52, -0.02, 0.66), (0.09, 0.09, 0.3), leather, rot=(24, 0, 0))
    cube("SwordGuard", (-0.52, -0.09, 0.5), (0.3, 0.08, 0.07), gold, rot=(24, 0, 0))
    cube("SwordBlade", (-0.52, -0.18, 0.3), (0.13, 0.045, 0.52), blade, rot=(24, 0, 0))
    cube("SwordTip", (-0.52, -0.28, 0.1), (0.09, 0.04, 0.14), blade, rot=(24, 0, 0))
    export("hero", CHAR_DIR)


def guardian():
    clear()
    skin = mat("Guardian_Skin", "#EEB78C")
    face = mat("Guardian_SkinFace", tex="char_guardian_face.png")
    beard = mat("Guardian_Beard", "#EEE8D8")
    robe = mat("Guardian_Robe", "#2C3E8C")
    robe_front = mat("Guardian_RobeFront", tex="char_guardian_robe.png")
    robe_dark = mat("Guardian_RobeDark", "#24326E")
    gold = mat("Guardian_Gold", "#E8B04A", metallic=0.35)
    leather = mat("Guardian_Leather", "#6E482C")
    wood = mat("Guardian_Wood", tex="voxel_log.png")
    glass = mat("Guardian_LanternGlass", "#FFBE5A", emission=1.8)
    # manto em degraus alargando para baixo
    cube("RobeBase", (0, 0, 0.28), (0.86, 0.62, 0.56), robe_dark)
    cube("RobeMid", (0, 0, 0.78), (0.74, 0.54, 0.5), robe)
    cube("Torso", (0, 0, 1.24), (0.68, 0.46, 0.52),
         {"-y": robe_front, "+y": robe_dark, "x": robe, "+z": robe, "-z": robe_dark})
    cube("Belt", (0, 0, 1.0), (0.76, 0.56, 0.14), leather)
    for side, sx in (("L", 1), ("R", -1)):
        cube(f"Sleeve_{side}", (0.5 * sx, 0, 1.14), (0.3, 0.34, 0.66), robe,
             rot=(0, 9 * sx, 0))
        cube(f"Hand_{side}", (0.58 * sx, -0.04, 0.8), (0.2, 0.22, 0.2), skin)
        cube(f"Boot_{side}", (0.2 * sx, -0.22, 0.07), (0.24, 0.34, 0.14), leather)
    cube("Head", (0, 0, 1.72), (0.54, 0.5, 0.52),
         {"-y": face, "+y": beard, "x": skin, "+z": skin, "-z": beard})
    cube("BeardFront", (0, -0.27, 1.42), (0.46, 0.1, 0.44), beard)
    # chapéu em pirâmide de blocos
    cube("HatBrim", (0, 0, 2.0), (0.84, 0.8, 0.1), robe)
    cube("Hat1", (0, 0, 2.14), (0.56, 0.52, 0.2), robe)
    cube("Hat2", (0.04, 0.02, 2.32), (0.4, 0.38, 0.18), robe_dark, rot=(0, 0, 8))
    cube("Hat3", (0.1, 0.04, 2.48), (0.24, 0.22, 0.16), robe, rot=(0, 0, 18))
    cube("HatBand", (0, 0, 2.06), (0.6, 0.56, 0.08), gold)
    # cajado-lanterna
    cube("Staff", (0.66, -0.12, 0.95), (0.09, 0.09, 1.9), wood)
    cube("StaffTop", (0.66, -0.12, 1.94), (0.34, 0.34, 0.1), leather)
    cube("StaffGlass", (0.66, -0.12, 1.74), (0.26, 0.26, 0.32), glass)
    cube("StaffBase", (0.66, -0.12, 1.55), (0.34, 0.34, 0.08), leather)
    export("npc_guardian", CHAR_DIR)


def villager():
    clear()
    skin = mat("Villager_Skin", "#F0BC92")
    face = mat("Villager_SkinFace", tex="char_villager_face.png")
    hair = mat("Villager_Hair", "#342628")
    dress = mat("Villager_Dress", "#AC4034")
    dress_front = mat("Villager_DressFront", tex="char_villager_dress.png")
    dress_dark = mat("Villager_DressDark", "#8C3434")
    straw = mat("Villager_Straw", "#E3C078")
    leather = mat("Villager_Leather", "#6E482C")
    basket = mat("Villager_Basket", tex="voxel_planks.png")
    apple = mat("Villager_Apple", "#D63A34")
    apple_gold = mat("Villager_AppleGold", "#F0B23E", emission=0.35)
    leaf = mat("Villager_Leaf", tex="voxel_leaves.png")
    cube("DressBase", (0, 0, 0.26), (0.8, 0.58, 0.52), dress_dark)
    cube("DressMid", (0, 0, 0.72), (0.68, 0.5, 0.46), dress)
    cube("Torso", (0, 0, 1.12), (0.6, 0.42, 0.46),
         {"-y": dress_front, "+y": dress_dark, "x": dress, "+z": dress, "-z": dress_dark})
    for side, sx in (("L", 1), ("R", -1)):
        cube(f"Arm_{side}", (0.44 * sx, 0, 1.04), (0.2, 0.24, 0.52), dress,
             rot=(0, 8 * sx, 0))
        cube(f"Hand_{side}", (0.5 * sx, -0.02, 0.74), (0.18, 0.2, 0.18), skin)
        cube(f"Shoe_{side}", (0.17 * sx, -0.2, 0.06), (0.22, 0.32, 0.12), leather)
    cube("Head", (0, 0, 1.56), (0.52, 0.48, 0.5),
         {"-y": face, "+y": hair, "x": hair, "+z": hair, "-z": skin})
    cube("HairBun", (0, 0.28, 1.78), (0.3, 0.22, 0.3), hair)
    cube("HatBrim", (0, 0, 1.84), (0.86, 0.82, 0.08), straw)
    cube("HatTop", (0, 0, 1.96), (0.5, 0.46, 0.18), straw)
    cube("HatRibbon", (0, 0, 1.89), (0.54, 0.5, 0.07), mat("Villager_Ribbon", "#2E8C7A"))
    # cesta de maçãs no braço esquerdo
    cube("Basket", (0.62, -0.18, 0.62), (0.44, 0.4, 0.36), basket)
    cube("BasketRim", (0.62, -0.18, 0.82), (0.5, 0.46, 0.08), leather)
    for i, (dx, dy, m) in enumerate(((-0.1, -0.08, apple), (0.1, 0.06, apple),
                                     (0.0, -0.02, apple_gold), (0.12, -0.12, apple))):
        cube(f"Apple_{i}", (0.62 + dx, -0.18 + dy, 0.92), (0.16, 0.16, 0.16), m)
    cube("BasketLeaf", (0.5, -0.3, 0.98), (0.2, 0.06, 0.14), leaf, rot=(0, 0, 24))
    export("npc_villager", CHAR_DIR)


def fox():
    clear()
    fur = mat("Fox_Fur", "#D96A28")
    fur_dark = mat("Fox_FurDark", "#C45E3A")
    cream = mat("Fox_Cream", "#FAF0D6")
    face = mat("Fox_SkinFace", tex="char_fox_face.png")
    nose = mat("Fox_Nose", "#3A2A4E")
    crystal = mat("Fox_Crystal", "#5ADCE6", emission=1.2)
    cube("Body", (0, 0.08, 0.44), (0.52, 0.92, 0.5), fur)
    cube("Chest", (0, -0.36, 0.42), (0.44, 0.16, 0.44), cream)
    cube("Head", (0, -0.52, 0.72), (0.56, 0.5, 0.52),
         {"-y": face, "+y": fur, "x": fur, "+z": fur, "-z": cream})
    cube("Snout", (0, -0.86, 0.62), (0.3, 0.24, 0.26), cream)
    cube("Nose", (0, -1.0, 0.68), (0.14, 0.08, 0.12), nose)
    for side, sx in (("L", 1), ("R", -1)):
        cube(f"Ear_{side}", (0.19 * sx, -0.46, 1.1), (0.2, 0.12, 0.34), fur,
             rot=(0, 10 * sx, 0))
        cube(f"EarInner_{side}", (0.19 * sx, -0.54, 1.08), (0.11, 0.05, 0.2),
             mat("Fox_InnerEar", "#F4B8A0"), rot=(0, 10 * sx, 0))
        cube(f"LegFront_{side}", (0.17 * sx, -0.28, 0.16), (0.18, 0.2, 0.34), fur)
        cube(f"LegBack_{side}", (0.17 * sx, 0.4, 0.16), (0.2, 0.24, 0.34), fur_dark)
        cube(f"PawFront_{side}", (0.17 * sx, -0.32, 0.05), (0.2, 0.26, 0.1), nose)
        cube(f"PawBack_{side}", (0.17 * sx, 0.38, 0.05), (0.2, 0.26, 0.1), nose)
    cube("ForeheadCrystal", (0, -0.56, 1.06), (0.16, 0.1, 0.22), crystal, rot=(45, 0, 0))
    # cauda em blocos subindo, ponta creme
    cube("Tail1", (0, 0.62, 0.5), (0.36, 0.34, 0.36), fur, rot=(-18, 0, 0))
    cube("Tail2", (0, 0.88, 0.72), (0.42, 0.36, 0.42), fur, rot=(-30, 0, 0))
    cube("Tail3", (0, 1.08, 1.0), (0.36, 0.32, 0.38), cream, rot=(-38, 0, 0))
    export("pet_fox", CHAR_DIR)


# ------------------------------------------------------------------- props
def tree():
    clear()
    log = mat("Tronco", tex="voxel_log.png")
    leaf = mat("CopaMedia", tex="voxel_leaves.png")
    leaf_dark = mat("CopaEscura", tex="voxel_leaves_dark.png")
    fruit = mat("FrutoAurora", "#F09E38", emission=0.7)
    cube("Trunk1", (0, 0, 0.55), (0.62, 0.62, 1.1), log)
    cube("Trunk2", (0.04, 0, 1.55), (0.5, 0.5, 0.95), log)
    cube("RootL", (0.48, 0.1, 0.14), (0.5, 0.34, 0.28), log)
    cube("RootR", (-0.48, -0.08, 0.14), (0.5, 0.34, 0.28), log)
    cube("Branch", (0.62, 0, 2.0), (0.85, 0.3, 0.3), log, rot=(0, 0, 14))
    layers = [(3.3, 2.55, leaf), (2.5, 3.45, leaf), (1.6, 4.25, leaf_dark)]
    for i, (size, z, m) in enumerate(layers):
        cube(f"Canopy{i}", (0, 0, z), (size, size, 0.95), m, rot=(0, 0, i * 12))
    for i, (x, y) in enumerate(((1.55, 1.55), (-1.55, 1.4), (1.4, -1.55), (-1.5, -1.5))):
        cube(f"CanopyCorner{i}", (x, y, 2.3), (1.05, 1.05, 0.85), leaf_dark)
    for i, (x, y, z) in enumerate(((1.7, -0.6, 2.6), (-1.65, 0.8, 2.9),
                                   (0.7, -1.7, 3.1), (-0.9, -1.2, 3.9), (1.2, 1.1, 3.6))):
        cube(f"Fruit{i}", (x, y, z), (0.24, 0.24, 0.24), fruit)
    export("eldoria_tree_024", MODEL_DIR)


def cabin():
    clear()
    planks = mat("ParedeMadeira", tex="voxel_planks.png")
    log = mat("Tronco", tex="voxel_log.png")
    dark_wood = mat("MadeiraEscura", "#5E3E2A")
    stone = mat("Pedra", tex="voxel_stone_brick.png")
    roof = mat("TelhaTerracota", tex="voxel_roof.png")
    glass = mat("JanelaAmbar", "#FFBE5A", emission=1.5)
    # fundação e paredes em painéis-bloco com UV repetindo a tábua
    cube("Foundation", (0, 0, 0.22), (4.9, 3.9, 0.44), stone, uv=(5, 1))
    cube("WallFront", (0, -1.72, 1.45), (4.6, 0.24, 2.05), planks, uv=(5, 2.2))
    cube("WallBack", (0, 1.72, 1.45), (4.6, 0.24, 2.05), planks, uv=(5, 2.2))
    cube("WallLeft", (-2.22, 0, 1.45), (0.24, 3.6, 2.05), planks, uv=(4, 2.2))
    cube("WallRight", (2.22, 0, 1.45), (0.24, 3.6, 2.05), planks, uv=(4, 2.2))
    for sx in (-1, 1):  # vigas de canto em tronco
        for sy in (-1, 1):
            cube(f"CornerPost{sx}{sy}", (2.3 * sx, 1.78 * sy, 1.45),
                 (0.34, 0.34, 2.2), log)
    cube("BeamFront", (0, -1.8, 2.52), (4.9, 0.3, 0.26), log)
    cube("BeamBack", (0, 1.8, 2.52), (4.9, 0.3, 0.26), log)
    # telhado em degraus de blocos (cumeeira ao longo de X)
    steps = [(5.3, 4.5, 2.78), (5.3, 3.5, 3.14), (5.3, 2.5, 3.5), (5.3, 1.4, 3.86)]
    for i, (w, d, z) in enumerate(steps):
        cube(f"RoofStep{i}", (0, 0, z), (w, d, 0.38), roof, uv=(6, 2))
    cube("Ridge", (0, 0, 4.18), (5.4, 0.55, 0.3), dark_wood)
    # porta, janelas âmbar com moldura, varanda
    cube("Door", (-0.9, -1.88, 1.28), (0.92, 0.14, 1.78), dark_wood)
    cube("DoorPlank", (-0.9, -1.96, 1.28), (0.14, 0.05, 1.7), log)
    cube("DoorKnob", (-0.56, -1.98, 1.28), (0.12, 0.08, 0.12),
         mat("MetalEscuro", "#4A4460", metallic=0.5))
    for i, (x, y, ry) in enumerate(((1.15, -1.86, 0), (-2.38, 0.4, 90), (2.38, -0.4, 90))):
        cube(f"WindowFrame{i}", (x, y, 1.62), (0.86, 0.14, 0.86), dark_wood,
             rot=(0, 0, ry))
        cube(f"WindowGlass{i}", (x, y, 1.62), (0.68, 0.18, 0.68), glass,
             rot=(0, 0, ry))
        cube(f"WindowBar{i}", (x, y, 1.62), (0.1, 0.2, 0.68), dark_wood,
             rot=(0, 0, ry))
    for sx in (-1, 1):
        cube(f"PorchPost{sx}", (1.9 * sx, -2.5, 1.05), (0.24, 0.24, 2.1), log)
    cube("PorchRoof", (0, -2.28, 2.2), (4.5, 1.35, 0.18), roof, uv=(5, 1.5))
    cube("PorchStep", (-0.9, -2.45, 0.14), (1.3, 0.9, 0.28), stone, uv=(2, 1))
    # chaminé de blocos
    cube("Chimney", (1.65, 0.75, 3.9), (0.72, 0.72, 1.7), stone, uv=(1.5, 2))
    cube("ChimneyCap", (1.65, 0.75, 4.82), (0.95, 0.95, 0.22), stone)
    export("eldoria_cabin_024", MODEL_DIR)


def lantern():
    clear()
    log = mat("Tronco", tex="voxel_log.png")
    dark = mat("MetalEscuro", "#3E3A56", metallic=0.4)
    glass = mat("VidroAmbar", "#FFBE5A", emission=2.0)
    stone = mat("Pedra", tex="voxel_stone.png")
    teal = mat("TelhaVerde", "#1E6E6A")
    cube("Base", (0, 0, 0.14), (0.62, 0.62, 0.28), stone)
    cube("Post", (0, 0, 0.95), (0.2, 0.2, 1.45), log)
    cube("Collar", (0, 0, 1.62), (0.34, 0.34, 0.14), dark)
    cube("Glass", (0, 0, 1.92), (0.44, 0.44, 0.5), glass)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cube(f"Frame{sx}{sy}", (0.24 * sx, 0.24 * sy, 1.92),
                 (0.09, 0.09, 0.56), dark)
    cube("RoofStep1", (0, 0, 2.26), (0.78, 0.78, 0.16), teal)
    cube("RoofStep2", (0, 0, 2.42), (0.52, 0.52, 0.16), teal)
    cube("Finial", (0, 0, 2.58), (0.2, 0.2, 0.2), mat("FrutoAurora", "#F09E38", emission=0.8))
    export("eldoria_lantern_024", MODEL_DIR)


def crystal():
    clear()
    deep = mat("CristalProfundo", "#2E7FC4", emission=0.55)
    mid = mat("CristalAurora", "#4FB8E8", emission=0.9)
    light = mat("CristalClaro", "#A8E8F4", emission=1.3)
    stone = mat("Rocha", tex="voxel_stone.png")
    cube("Base", (0, 0, 0.16), (0.95, 0.95, 0.32), stone)
    cube("BaseStep", (0, 0, 0.4), (0.68, 0.68, 0.2), stone, rot=(0, 0, 18))
    # cristal em cubos empilhados e girados (losango voxel)
    cube("ShardMain1", (0, 0, 0.72), (0.52, 0.52, 0.55), deep, rot=(0, 0, 45))
    cube("ShardMain2", (0, 0, 1.14), (0.42, 0.42, 0.5), mid, rot=(0, 0, 45))
    cube("ShardMain3", (0, 0, 1.52), (0.28, 0.28, 0.42), light, rot=(0, 0, 45))
    cube("ShardSideL", (-0.48, 0.12, 0.62), (0.3, 0.3, 0.66), mid, rot=(10, 14, 30))
    cube("ShardSideR", (0.5, -0.1, 0.55), (0.26, 0.26, 0.54), deep, rot=(-8, -16, 20))
    cube("ShardBack", (0.12, 0.48, 0.5), (0.24, 0.24, 0.48), light, rot=(16, 0, 40))
    export("eldoria_crystal_024", MODEL_DIR)


if __name__ == "__main__":
    hero()
    guardian()
    villager()
    fox()
    tree()
    cabin()
    lantern()
    crystal()
    print("[voxel] TODOS OS MODELOS QUADRADOS GERADOS")
