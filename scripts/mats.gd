class_name Mats
extends RefCounted
## mats.gd — Pabrik material prosedural (di-cache agar hemat memori).

static var _cache: Dictionary = {}

static func _std(warna: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	m.roughness = clampf(rough, 0.0, 1.0)
	m.metallic = clampf(metal, 0.0, 1.0)
	m.resource_local_to_scene = false
	return m

static func flat(warna: Color, rough: float = 0.9) -> StandardMaterial3D:
	var key := "flat_%s_%.2f" % [warna.to_html(true), rough]
	if _cache.has(key):
		return _cache[key]
	var m := _std(warna, rough, 0.0)
	_cache[key] = m
	return m

static func metal(warna: Color = Color(0.72, 0.75, 0.79)) -> StandardMaterial3D:
	var key := "metal_%s" % warna.to_html(true)
	if _cache.has(key):
		return _cache[key]
	var m := _std(warna, 0.35, 0.85)
	_cache[key] = m
	return m

static func glass(warna: Color = Color(0.7, 0.85, 0.95, 0.35)) -> StandardMaterial3D:
	var key := "glass_%s" % warna.to_html(true)
	if _cache.has(key):
		return _cache[key]
	var m := _std(warna, 0.1, 0.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	_cache[key] = m
	return m

static func kayu(warna: Color = Color(0.55, 0.38, 0.22)) -> StandardMaterial3D:
	return flat(warna, 0.85)

static func beton() -> StandardMaterial3D:
	return flat(Color(0.72, 0.71, 0.68), 0.95)

static func dinding() -> StandardMaterial3D:
	return flat(Color(0.87, 0.88, 0.86), 0.9)

static func lantai_kelas() -> StandardMaterial3D:
	return flat(Color(0.80, 0.78, 0.72), 0.95)

static func rumput() -> StandardMaterial3D:
	return flat(Color(0.32, 0.55, 0.30), 1.0)

static func aspal() -> StandardMaterial3D:
	return flat(Color(0.28, 0.29, 0.31), 1.0)

static func papan_tulis() -> StandardMaterial3D:
	var key := "papan_tulis"
	if _cache.has(key):
		return _cache[key]
	var m := _std(Color(0.13, 0.27, 0.21), 0.95, 0.0)
	_cache[key] = m
	return m

static func kain(warna: Color) -> StandardMaterial3D:
	return flat(warna, 1.0)

static func emissive(warna: Color, energi: float = 1.2) -> StandardMaterial3D:
	var key := "emis_%s_%.2f" % [warna.to_html(true), energi]
	if _cache.has(key):
		return _cache[key]
	var m := _std(warna, 0.58, 0.0)
	m.emission_enabled = true
	m.emission = warna
	m.emission_energy_multiplier = energi
	_cache[key] = m
	return m

static func kulit(warna: Color = Color(0.85, 0.68, 0.55)) -> StandardMaterial3D:
	return flat(warna, 1.0)

static func tekstur(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.roughness = 0.9
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m

static func unlit(warna: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = warna
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if warna.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	return m

static func bersihkan_cache() -> void:
	_cache.clear()
