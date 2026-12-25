"""
Eldoria 0.2.4 - modelos 3D low-poly proprios (Vale das Lanternas).

Gera 4 modelos originais, sem texturas externas, apenas materiais coloridos
simples (Principled BSDF), origem no chao (z=0 na base) e escala em metros:

  (a) arvore do Vale      ~3.5 m de altura
  (b) lanterna do Vale    ~2.0 m de altura (vidro ambar brilhante)
  (c) cristal de Aurora   ~1.0 m de altura (cluster ciano)
  (d) cabana simples      ~4.0 m de largura

Uso (headless):
  blender --background --factory-startup --python tools/blender/make_models.py

Saidas:
  assets/models/eldoria_{tree,lantern,crystal,cabin}_024.glb
  tools/blender/eldoria_{tree,lantern,crystal,cabin}_024.blend
"""
import math
import os

import bpy


# --------------------------------------------------------------------------
# Infra
# --------------------------------------------------------------------------
def repo_root():
    try:
        here = os.path.dirname(os.path.abspath(__file__))
    except NameError:
        here = os.getcwd()
    # tools/blender/make_models.py -> raiz do repo fica dois niveis acima.
    return os.path.abspath(os.path.join(here, "..", ".."))


ROOT = repo_root()
MODELS_DIR = os.path.join(ROOT, "assets", "models")
BLEND_DIR = os.path.join(ROOT, "tools", "blender")


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras,
                  bpy.data.lights):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def material(name, color, roughness=0.85, emission=None, emission_strength=0.0,
             metallic=0.0):
    """Material simples colorido, sem textura. color/emission em RGB 0..1."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        # Blender 4.x: "Emission Color" / "Emission Strength"
        # (3.x usava "Emission"); tenta os dois nomes.
        for key in ("Emission Color", "Emission"):
            if key in bsdf.inputs:
                bsdf.inputs[key].default_value = (*emission, 1.0)
                break
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    mat.diffuse_color = (*color, 1.0)
    return mat


def finish(obj, mat, name=None):
    if name:
        obj.name = name
    if mat is not None:
        obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = False  # flat shading: visual low-poly
    return obj


def cube(name, mat, location, scale):
    bpy.ops.mesh.primitive_cube_add(location=location)
    obj = bpy.context.active_object
    obj.scale = scale  # cubo padrao tem 2 m de lado
    return finish(obj, mat, name)


def cone(name, mat, location, radius1, radius2, depth, vertices=7,
         rotation=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices, radius1=radius1, radius2=radius2, depth=depth,
        location=location, rotation=rotation)
    return finish(bpy.context.active_object, mat, name)


def cylinder(name, mat, location, radius, depth, vertices=8,
             rotation=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=depth,
        location=location, rotation=rotation)
    return finish(bpy.context.active_object, mat, name)


def blob(name, mat, location, scale, subdivisions=1):
    """Icosfera achatada (copa de arvore / pedra)."""
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=subdivisions, radius=1.0, location=location)
    obj = bpy.context.active_object
    obj.scale = scale
    return finish(obj, mat, name)


def sphere(name, mat, location, radius, segments=8, rings=5):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=segments, ring_count=rings, radius=radius,
        location=location)
    return finish(bpy.context.active_object, mat, name)


# --------------------------------------------------------------------------
# (a) Arvore do Vale - ~3.5 m
# --------------------------------------------------------------------------
def build_tree():
    clear_scene()
    bark = material("Tronco", (0.32, 0.19, 0.10), roughness=0.95)
    leaf_dark = material("CopaEscura", (0.10, 0.38, 0.16))
    leaf_mid = material("CopaMedia", (0.16, 0.52, 0.20))
    leaf_light = material("CopaClara", (0.30, 0.66, 0.26))
    glow = material("FrutoAurora", (0.35, 0.95, 0.90),
                    emission=(0.20, 0.90, 0.85), emission_strength=1.6)

    # Tronco afunilado + raizes curtas
    cone("Tronco", bark, (0, 0, 0.85), 0.24, 0.11, 1.7, vertices=7)
    for i, ang in enumerate((0.3, 2.4, 4.4)):
        x, y = 0.22 * math.cos(ang), 0.22 * math.sin(ang)
        cone("Raiz%d" % i, bark, (x, y, 0.24), 0.10, 0.03, 0.45,
             vertices=5, rotation=(0.9 * math.sin(ang), -0.9 * math.cos(ang), 0))
    # Galhos
    cone("GalhoE", bark, (-0.42, 0.05, 1.85), 0.07, 0.025, 1.0, vertices=5,
         rotation=(0.15, 0.85, 0))
    cone("GalhoD", bark, (0.42, -0.05, 1.95), 0.07, 0.025, 1.0, vertices=5,
         rotation=(-0.15, -0.85, 0))
    cone("GalhoTopo", bark, (0, 0, 2.15), 0.06, 0.02, 0.9, vertices=5)

    # Copa em camadas de esferas achatadas (topo ~3.5 m)
    blob("CopaBaixa", leaf_dark, (0, 0, 2.15), (1.25, 1.15, 0.62))
    blob("CopaEsquerda", leaf_mid, (-0.72, 0.18, 2.55), (0.78, 0.70, 0.52))
    blob("CopaDireita", leaf_mid, (0.72, -0.15, 2.65), (0.80, 0.72, 0.55))
    blob("CopaTopo", leaf_light, (0, 0, 3.02), (0.82, 0.78, 0.50))

    # Frutinhos brilhantes de Aurora
    for i, (x, y, z) in enumerate(((-0.9, 0.55, 2.15), (0.95, 0.35, 2.35),
                                    (0.25, -1.0, 2.3), (-0.45, -0.8, 2.75),
                                    (0.55, 0.7, 2.95), (-0.2, 0.75, 3.15))):
        sphere("Fruto%d" % i, glow, (x, y, z), 0.07, segments=6, rings=4)


# --------------------------------------------------------------------------
# (b) Lanterna do Vale das Lanternas - ~2.0 m
# --------------------------------------------------------------------------
def build_lantern():
    clear_scene()
    wood = material("MadeiraEscura", (0.23, 0.14, 0.08), roughness=0.9)
    metal = material("MetalEscuro", (0.12, 0.12, 0.14), roughness=0.55,
                     metallic=0.6)
    roof_mat = material("TelhaVerde", (0.10, 0.34, 0.30), roughness=0.8)
    glass = material("VidroAmbar", (1.0, 0.62, 0.15), roughness=0.35,
                     emission=(1.0, 0.55, 0.12), emission_strength=2.4)
    stone = material("Pedra", (0.42, 0.44, 0.46), roughness=0.95)

    cylinder("BasePedra", stone, (0, 0, 0.07), 0.26, 0.14, vertices=8)
    cylinder("BaseMadeira", wood, (0, 0, 0.20), 0.15, 0.14, vertices=8)
    cylinder("Poste", wood, (0, 0, 0.90), 0.055, 1.30, vertices=8)
    cylinder("Colar", metal, (0, 0, 1.38), 0.10, 0.07, vertices=8)

    # Caixa da lanterna: vidro ambar + moldura
    cube("VidroAmbar", glass, (0, 0, 1.62), (0.155, 0.155, 0.19))
    cube("PlacaInferior", metal, (0, 0, 1.425), (0.20, 0.20, 0.025))
    cube("PlacaSuperior", metal, (0, 0, 1.825), (0.20, 0.20, 0.025))
    for i, (sx, sy) in enumerate(((1, 1), (1, -1), (-1, 1), (-1, -1))):
        cube("Canto%d" % i, metal, (0.175 * sx, 0.175 * sy, 1.625),
             (0.025, 0.025, 0.20))

    # Telhadinho piramidal + ponteira (topo ~2.0 m)
    cone("Telhadinho", roof_mat, (0, 0, 1.93), 0.36, 0.02, 0.20,
         vertices=4, rotation=(0, 0, math.radians(45)))
    sphere("Ponteira", metal, (0, 0, 2.03), 0.035, segments=6, rings=4)


# --------------------------------------------------------------------------
# (c) Cristal de Aurora - ~1.0 m
# --------------------------------------------------------------------------
def build_crystal():
    clear_scene()
    rock = material("Rocha", (0.36, 0.38, 0.42), roughness=0.95)
    cyan = material("CristalAurora", (0.20, 0.85, 0.90), roughness=0.25,
                    emission=(0.10, 0.75, 0.85), emission_strength=1.5)
    cyan_light = material("CristalClaro", (0.55, 0.97, 0.98), roughness=0.2,
                          emission=(0.35, 0.92, 0.95), emission_strength=1.8)
    cyan_deep = material("CristalProfundo", (0.05, 0.55, 0.72), roughness=0.3,
                         emission=(0.02, 0.45, 0.65), emission_strength=1.2)

    blob("BaseRocha", rock, (0, 0, 0.16), (0.42, 0.38, 0.16))
    blob("Pedrinha", rock, (0.34, 0.20, 0.08), (0.16, 0.14, 0.08))

    # Cristal principal (~1.0 m) e satelites inclinados; base enterrada
    # na rocha, pontas para cima (cones hexagonais afunilados).
    cone("CristalPrincipal", cyan, (0, 0, 0.55), 0.19, 0.015, 0.95,
         vertices=6)
    cone("CristalE", cyan_light, (-0.24, 0.06, 0.36), 0.12, 0.01, 0.62,
         vertices=6, rotation=(0.10, 0.42, 0))
    cone("CristalD", cyan_deep, (0.25, -0.04, 0.32), 0.11, 0.01, 0.55,
         vertices=6, rotation=(-0.08, -0.45, 0))
    cone("CristalFundo", cyan, (0.05, 0.24, 0.30), 0.09, 0.01, 0.48,
         vertices=6, rotation=(-0.40, 0.08, 0))
    cone("CristalFrente", cyan_light, (-0.06, -0.26, 0.24), 0.08, 0.01, 0.40,
         vertices=6, rotation=(0.45, -0.05, 0))


# --------------------------------------------------------------------------
# (d) Cabana simples - ~4.0 m de largura
# --------------------------------------------------------------------------
def roof_prism(name, mat, half_w, half_d, z_base, z_top):
    """Telhado de duas aguas (prisma) com cumeeira ao longo de X."""
    verts = [(-half_w, -half_d, z_base), (half_w, -half_d, z_base),
             (half_w, half_d, z_base), (-half_w, half_d, z_base),
             (-half_w, 0.0, z_top), (half_w, 0.0, z_top)]
    faces = [(0, 1, 5, 4),   # agua da frente
             (3, 2, 5, 4),   # agua de tras (normal invertida abaixo)
             (0, 4, 3),      # empena esquerda
             (1, 2, 5),      # empena direita
             (0, 3, 2, 1)]   # base
    # Corrige orientacao da agua de tras e da base.
    faces[1] = (2, 3, 4, 5)
    faces[4] = (0, 1, 2, 3)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return finish(obj, mat, name)


def build_cabin():
    clear_scene()
    wall = material("ParedeMadeira", (0.55, 0.38, 0.22), roughness=0.9)
    wood_dark = material("MadeiraEscura", (0.30, 0.19, 0.10), roughness=0.9)
    roof_mat = material("TelhaTerracota", (0.62, 0.24, 0.13), roughness=0.85)
    stone = material("Pedra", (0.45, 0.46, 0.48), roughness=0.95)
    window_glow = material("JanelaAmbar", (1.0, 0.70, 0.25), roughness=0.35,
                           emission=(1.0, 0.60, 0.15), emission_strength=1.8)
    metal = material("MetalEscuro", (0.12, 0.12, 0.14), roughness=0.55,
                     metallic=0.6)

    # Fundacao de pedra + paredes (4.0 x 3.0 m, pe-direito ate 2.35 m)
    cube("Fundacao", stone, (0, 0, 0.13), (2.10, 1.60, 0.13))
    cube("Paredes", wall, (0, 0, 1.30), (2.00, 1.50, 1.05))
    # Cantos de madeira
    for i, (sx, sy) in enumerate(((1, 1), (1, -1), (-1, 1), (-1, -1))):
        cube("Canto%d" % i, wood_dark, (1.98 * sx, 1.48 * sy, 1.30),
             (0.09, 0.09, 1.05))

    # Telhado de duas aguas com beiral (cumeeira ~3.65 m)
    roof_prism("Telhado", roof_mat, 2.35, 1.85, 2.32, 3.65)
    cylinder("Cumeeira", wood_dark, (0, 0, 3.66), 0.07, 4.75, vertices=6,
             rotation=(0, math.radians(90), 0))

    # Chamine de pedra
    cube("Chamine", stone, (1.25, 0.55, 3.35), (0.22, 0.22, 0.55))
    cube("ChamineTopo", stone, (1.25, 0.55, 3.94), (0.28, 0.28, 0.06))

    # Porta na frente (y negativo) + macaneta + degrau
    cube("Porta", wood_dark, (-0.85, -1.52, 1.05), (0.42, 0.045, 0.80))
    cube("MolduraPorta", wood_dark, (-0.85, -1.53, 1.90), (0.50, 0.05, 0.07))
    sphere("Macaneta", metal, (-0.55, -1.59, 1.05), 0.045,
           segments=6, rings=4)
    cube("Degrau", stone, (-0.85, -1.80, 0.08), (0.55, 0.28, 0.08))

    # Janelas ambar brilhantes (frente e lateral)
    cube("JanelaFrenteMoldura", wood_dark, (0.85, -1.52, 1.45),
         (0.42, 0.045, 0.42))
    cube("JanelaFrente", window_glow, (0.85, -1.54, 1.45),
         (0.34, 0.03, 0.34))
    cube("JanelaLateralMoldura", wood_dark, (2.02, 0.30, 1.45),
         (0.045, 0.42, 0.42))
    cube("JanelaLateral", window_glow, (2.04, 0.30, 1.45),
         (0.03, 0.34, 0.34))


# --------------------------------------------------------------------------
# Exportacao
# --------------------------------------------------------------------------
MODELS = [
    ("eldoria_tree_024", build_tree),
    ("eldoria_lantern_024", build_lantern),
    ("eldoria_crystal_024", build_crystal),
    ("eldoria_cabin_024", build_cabin),
]


def export_model(name, builder):
    builder()

    # Aplica transformacoes: geometria no lugar, origem na origem do mundo
    # (chao, z=0 na base de cada modelo).
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    objects = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    tris = sum(len(p.vertices) - 2 for o in objects
               for p in o.data.polygons)
    xs, ys, zs = [], [], []
    for o in objects:
        for corner in o.bound_box:
            world = o.matrix_world @ __import__("mathutils").Vector(corner)
            xs.append(world.x)
            ys.append(world.y)
            zs.append(world.z)
    dims = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))

    os.makedirs(MODELS_DIR, exist_ok=True)
    os.makedirs(BLEND_DIR, exist_ok=True)
    blend_path = os.path.join(BLEND_DIR, name + ".blend")
    glb_path = os.path.join(MODELS_DIR, name + ".glb")

    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
    )
    print("MODEL_STATS %s objects=%d tris=%d dims=%.2fx%.2fx%.2f "
          "zmin=%.3f zmax=%.3f glb_bytes=%d" % (
              name, len(objects), tris, dims[0], dims[1], dims[2],
              min(zs), max(zs), os.path.getsize(glb_path)))


def main():
    # Unidade metrica (padrao do Blender ja e metro; deixa explicito).
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0
    for name, builder in MODELS:
        export_model(name, builder)
    print("MAKE_MODELS_OK models=%d" % len(MODELS))


if __name__ == "__main__":
    main()
