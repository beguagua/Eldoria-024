extends Reference
# Monta personagens: usa o .glb de assets/models/characters/ se existir
# (hero.glb, npc_guardian.glb, npc_villager.glb, pet_fox.glb) com escala
# automática para a altura alvo; senão, monta um personagem estilizado
# com primitivas (fallback gracioso, sem travar o jogo).
# Direção de arte voxel (docs/DIRECAO_DE_ARTE.md): proporções chunky
# (largura +16%, altura -2%), paleta de aventura menos pastel, toon
# shading e contorno violeta escuro leve (next_pass com grow).

static func make(kind: String, target_height: float) -> Spatial:
	var root := Spatial.new()
	root.name = "Visual_" + kind
	var path := "res://assets/models/characters/" + kind + ".glb"
	if ResourceLoader.exists(path):
		var scene = load(path)
		if scene:
			var inst = scene.instance()
			root.add_child(inst)
			_normalize(inst, target_height)
			# chunky: mais largo e um tiquinho mais baixo, pés no chão
			inst.scale = Vector3(inst.scale.x * 1.16, inst.scale.y * 0.98, inst.scale.z * 1.16)
			_restyle(inst, 0.012 if kind == "pet_fox" else 0.016)
			return root
	_build_fallback(root, kind)
	return root

# Paleta de aventura: aprofunda o pastel (pele/olhos/creme quase intactos),
# toon shading e contorno. Materiais são duplicados, nunca muta o import.
static func _restyle(inst: Node, outline_amount: float) -> void:
	var outline := SpatialMaterial.new()
	outline.flags_unshaded = true
	outline.albedo_color = Color(0.16, 0.12, 0.28)  # violeta escuro, não preto
	outline.params_cull_mode = SpatialMaterial.CULL_FRONT
	outline.params_grow = true
	outline.params_grow_amount = outline_amount
	var stack := [inst]
	while not stack.empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is MeshInstance):
			continue
		var mi := n as MeshInstance
		for i in range(mi.mesh.get_surface_count()):
			var mat = mi.get_surface_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			if not (mat is SpatialMaterial):
				continue
			var m: SpatialMaterial = mat.duplicate()
			var name := m.resource_name.to_lower()
			var soft := name.find("skin") >= 0 or name.find("eye") >= 0 or \
				name.find("blush") >= 0 or name.find("cream") >= 0 or name.find("white") >= 0
			var c := m.albedo_color
			if m.albedo_texture != null:
				# rosto/roupa pixel-art 64px do Blender: nearest, sem tingir
				m.albedo_texture.flags = Texture.FLAG_MIPMAPS | Texture.FLAG_REPEAT  # nearest
			elif soft:
				m.albedo_color = Color.from_hsv(c.h, min(1.0, c.s * 1.12), c.v * 0.97, c.a)
			elif c.v > 0.92 and c.s < 0.15:
				m.albedo_color = Color(0.96, 0.92, 0.82)
			else:
				m.albedo_color = Color.from_hsv(c.h, min(1.0, c.s * 1.45 + 0.1), c.v * 0.88, c.a)
			m.params_diffuse_mode = SpatialMaterial.DIFFUSE_TOON
			m.params_specular_mode = SpatialMaterial.SPECULAR_TOON
			m.next_pass = outline
			mi.set_surface_material(i, m)

static func _normalize(inst: Spatial, target_height: float) -> void:
	# mede a AABB combinada dos MeshInstances e escala p/ a altura alvo,
	# apoiando os pés em y=0.
	var merged := AABB()
	var first := true
	var stack := [inst]
	while not stack.empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is MeshInstance:
			var mi := n as MeshInstance
			var local: AABB = mi.get_aabb()
			# transforma os 8 cantos para o espaço do inst
			var xf := Transform.IDENTITY
			var cur: Node = mi
			while cur != null and cur != inst:
				if cur is Spatial:
					xf = (cur as Spatial).transform * xf
				cur = cur.get_parent()
			for i in range(8):
				var corner := local.position + Vector3(
					local.size.x if i & 1 else 0.0,
					local.size.y if i & 2 else 0.0,
					local.size.z if i & 4 else 0.0)
				var p: Vector3 = xf.xform(corner)
				if first:
					merged = AABB(p, Vector3.ZERO)
					first = false
				else:
					merged = merged.expand(p)
	if first or merged.size.y <= 0.01:
		return
	var s := target_height / merged.size.y
	inst.scale = Vector3.ONE * s
	inst.translation = Vector3(-merged.get_center().x * s, -merged.position.y * s, -merged.get_center().z * s)

static func _mat(color: Color, emission := 0.0) -> SpatialMaterial:
	var m := SpatialMaterial.new()
	m.albedo_color = color
	m.roughness = 0.75
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy = emission
	return m

static func _part(parent: Spatial, mesh: Mesh, color: Color, pos: Vector3, rot := Vector3.ZERO, emission := 0.0) -> MeshInstance:
	var mi := MeshInstance.new()
	mi.mesh = mesh
	mi.material_override = _mat(color, emission)
	mi.translation = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

static func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 20
	m.rings = 12
	return m

static func _box(s: Vector3) -> CubeMesh:
	var m := CubeMesh.new()
	m.size = s
	return m

static func _cone(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = 0.02
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	return m

static func _cyl(r1: float, r2: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r1
	m.bottom_radius = r2
	m.height = h
	m.radial_segments = 18
	return m

static func _build_fallback(root: Spatial, kind: String) -> void:
	if kind == "pet_fox":
		_build_fox(root)
		return
	var skin := Color(0.96, 0.76, 0.58)
	var tunic := Color(0.05, 0.42, 0.46)
	var cape := Color(0.5, 0.1, 0.16)
	var hair := Color(0.3, 0.18, 0.1)
	var pants := Color(0.32, 0.24, 0.18)
	if kind == "npc_guardian":
		tunic = Color(0.2, 0.3, 0.62)
		cape = Color(0.85, 0.68, 0.3)
		hair = Color(0.85, 0.85, 0.88)
	elif kind == "npc_villager":
		tunic = Color(0.45, 0.62, 0.28)
		cape = Color(0.6, 0.42, 0.22)
		hair = Color(0.12, 0.1, 0.1)
	# pernas e botas
	for side in [-1.0, 1.0]:
		_part(root, _cyl(0.09, 0.11, 0.62), pants, Vector3(0.14 * side, 0.36, 0))
		_part(root, _box(Vector3(0.17, 0.12, 0.3)), Color(0.25, 0.16, 0.1), Vector3(0.14 * side, 0.06, 0.05))
	# túnica (cone) + cinto + peito
	_part(root, _cyl(0.24, 0.42, 0.72), tunic, Vector3(0, 0.98, 0))
	_part(root, _cyl(0.27, 0.27, 0.14), Color(0.4, 0.26, 0.14), Vector3(0, 1.08, 0))
	_part(root, _sphere(0.07), Color(1.0, 0.82, 0.35), Vector3(0, 1.08, 0.27), Vector3.ZERO, 0.6)
	# capa atrás
	_part(root, _box(Vector3(0.52, 1.05, 0.07)), cape, Vector3(0, 0.95, -0.3), Vector3(9, 0, 0))
	# braços
	for side in [-1.0, 1.0]:
		_part(root, _cyl(0.08, 0.09, 0.58), tunic, Vector3(0.36 * side, 1.12, 0), Vector3(0, 0, 14 * side))
		_part(root, _sphere(0.09), skin, Vector3(0.44 * side, 0.84, 0.02))
	# cabeça, cabelo, olhos, nariz
	_part(root, _sphere(0.24), skin, Vector3(0, 1.62, 0))
	var hair_mesh := _sphere(0.255)
	_part(root, hair_mesh, hair, Vector3(0, 1.7, -0.045))
	_part(root, _sphere(0.235), skin, Vector3(0, 1.6, 0.045))
	for side in [-1.0, 1.0]:
		_part(root, _sphere(0.032), Color(0.08, 0.08, 0.12), Vector3(0.085 * side, 1.64, 0.26))
	_part(root, _sphere(0.04), Color(0.9, 0.62, 0.45), Vector3(0, 1.56, 0.27))
	# acessório por tipo
	if kind == "hero":
		# lanterna dourada na mão direita
		_part(root, _box(Vector3(0.16, 0.22, 0.16)), Color(1.0, 0.72, 0.3), Vector3(0.5, 0.72, 0.12), Vector3.ZERO, 1.6)
		_part(root, _cone(0.14, 0.12), Color(0.35, 0.25, 0.15), Vector3(0.5, 0.89, 0.12))
	elif kind == "npc_guardian":
		# cajado com cristal
		_part(root, _cyl(0.035, 0.045, 1.9), Color(0.4, 0.28, 0.16), Vector3(0.52, 0.95, 0.1))
		_part(root, _sphere(0.13), Color(0.45, 0.9, 1.0), Vector3(0.52, 1.98, 0.1), Vector3.ZERO, 1.8)
		_part(root, _cone(0.3, 0.42), Color(0.2, 0.3, 0.62), Vector3(0, 1.92, 0))
	else:
		# chapéu de palha da aldeã
		_part(root, _cyl(0.42, 0.42, 0.04), Color(0.9, 0.78, 0.45), Vector3(0, 1.84, 0))
		_part(root, _sphere(0.24), Color(0.9, 0.78, 0.45), Vector3(0, 1.86, 0))

static func _build_fox(root: Spatial) -> void:
	var orange := Color(0.92, 0.5, 0.18)
	var cream := Color(0.98, 0.92, 0.82)
	_part(root, _sphere(0.3), orange, Vector3(0, 0.42, 0)).scale = Vector3(0.85, 0.8, 1.35)
	_part(root, _sphere(0.22), orange, Vector3(0, 0.66, 0.42))
	_part(root, _cone(0.13, 0.3), cream, Vector3(0, 0.58, 0.66), Vector3(90, 0, 0))
	_part(root, _sphere(0.045), Color(0.1, 0.08, 0.08), Vector3(0, 0.6, 0.8))
	for side in [-1.0, 1.0]:
		_part(root, _cone(0.09, 0.26), orange, Vector3(0.13 * side, 0.92, 0.38), Vector3(0, 0, -10 * side))
		_part(root, _sphere(0.035), Color(0.08, 0.08, 0.1), Vector3(0.09 * side, 0.72, 0.6))
		for z in [0.24, -0.26]:
			_part(root, _cyl(0.055, 0.065, 0.36), orange, Vector3(0.16 * side, 0.18, z))
	# cauda fofa com ponta clara
	_part(root, _sphere(0.2), orange, Vector3(0, 0.52, -0.52)).scale = Vector3(0.8, 0.9, 1.5)
	_part(root, _sphere(0.15), cream, Vector3(0, 0.58, -0.78)).scale = Vector3(0.75, 0.85, 1.1)
