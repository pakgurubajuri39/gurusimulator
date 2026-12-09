class_name MeshKit
extends RefCounted
## meshkit.gd — Pembuat mesh primitive prosedural + collider.

static func turunkan(mesh: Mesh, mat: Material, induk: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	mi.position = pos
	if induk != null:
		induk.add_child(mi)
	return mi

static func kotak(ukuran: Vector3, mat: Material, induk: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = ukuran
	return turunkan(bm, mat, induk, pos)

static func silinder(radius: float, tinggi: float, mat: Material, induk: Node3D,
		pos: Vector3 = Vector3.ZERO, sisi: int = 16) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = tinggi
	cm.radial_segments = sisi
	cm.rings = 1
	return turunkan(cm, mat, induk, pos)

static func kerucut(radius_bawah: float, radius_atas: float, tinggi: float, mat: Material,
		induk: Node3D, pos: Vector3 = Vector3.ZERO, sisi: int = 16) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius_atas
	cm.bottom_radius = radius_bawah
	cm.height = tinggi
	cm.radial_segments = sisi
	cm.rings = 1
	return turunkan(cm, mat, induk, pos)

static func bola(radius: float, mat: Material, induk: Node3D,
		pos: Vector3 = Vector3.ZERO, segmen: int = 16, cincin: int = 8) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = segmen
	sm.rings = cincin
	return turunkan(sm, mat, induk, pos)

static func bidang(ukuran: Vector2, mat: Material, induk: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = ukuran
	return turunkan(pm, mat, induk, pos)

static func datar(ukuran: Vector2, mat: Material, induk: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = ukuran
	return turunkan(qm, mat, induk, pos)

static func torus(inner: float, outer: float, mat: Material, induk: Node3D,
		pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var tm := TorusMesh.new()
	tm.inner_radius = inner
	tm.outer_radius = outer
	tm.rings = 24
	tm.ring_segments = 12
	return turunkan(tm, mat, induk, pos)

static func prism(ukuran: Vector3, mat: Material, induk: Node3D, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var p := PrismMesh.new()
	p.size = ukuran
	return turunkan(p, mat, induk, pos)

# ---------------------------------------------------------------- COLLIDER
static func collider_kotak(induk: Node3D, ukuran: Vector3, pos: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = ukuran
	cs.shape = shape
	body.add_child(cs)
	if induk != null:
		induk.add_child(body)
	return body

static func lantai_fisik(induk: Node3D, ukuran: Vector2, pos: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(ukuran.x, 0.4, ukuran.y)
	cs.shape = shape
	body.add_child(cs)
	if induk != null:
		induk.add_child(body)
	return body

# ---------------------------------------------------------------- UTIL
static func grup(induk: Node3D, nama: String, pos: Vector3 = Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.name = nama
	n.position = pos
	if induk != null:
		induk.add_child(n)
	return n

static func label3d(teks: String, induk: Node3D, pos: Vector3, ukuran: int = 48,
		warna: Color = Color(1, 1, 1)) -> Label3D:
	var l := Label3D.new()
	l.text = teks
	l.font_size = ukuran
	l.pixel_size = 0.005
	l.modulate = warna
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.outline_size = 6
	l.position = pos
	if induk != null:
		induk.add_child(l)
	return l

static func hilangkan_shadow(induk: Node3D) -> void:
	for c in induk.get_children():
		if c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hilangkan_shadow(c)
