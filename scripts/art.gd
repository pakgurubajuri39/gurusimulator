class_name Art
extends RefCounted
## art.gd — Tekstur & dekorasi prosedural (tanpa aset eksternal).

static func noise_tekstur(ukuran: int = 128, warna1: Color = Color.BLACK, warna2: Color = Color.WHITE, seed_nilai: int = 7) -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_nilai
	var img := Image.create(ukuran, ukuran, false, Image.FORMAT_RGBA8)
	for y in range(ukuran):
		for x in range(ukuran):
			img.set_pixel(x, y, warna1.lerp(warna2, rng.randf()))
	return ImageTexture.create_from_image(img)

static func kotak_tekstur(ukuran: int = 128, kotak: int = 8, warna1: Color = Color.WHITE, warna2: Color = Color.BLACK) -> ImageTexture:
	var img := Image.create(ukuran, ukuran, false, Image.FORMAT_RGBA8)
	var sisi: int = maxi(1, ukuran / kotak)
	for y in range(ukuran):
		for x in range(ukuran):
			var genap: bool = ((x / sisi) + (y / sisi)) % 2 == 0
			img.set_pixel(x, y, warna1 if genap else warna2)
	return ImageTexture.create_from_image(img)

## Lantai keramik krem untuk ruang kelas / ruang guru.
static func material_keramik() -> StandardMaterial3D:
	var tex := kotak_tekstur(128, 8, Color(0.82, 0.80, 0.74), Color(0.77, 0.75, 0.69))
	var m := Mats.tekstur(tex)
	m.uv1_scale = Vector3(4, 4, 1)
	return m

## Rumput bernoda: variasi hijau acak.
static func material_rumput() -> StandardMaterial3D:
	var tex := noise_tekstur(128, Color(0.27, 0.48, 0.25), Color(0.36, 0.60, 0.33), 11)
	var m := Mats.tekstur(tex)
	m.uv1_scale = Vector3(16, 16, 1)
	return m

# ---------------------------------------------------------------- DEKORASI
## Pohon sederhana: batang + tajuk bola.
static func pohon(induk: Node3D, pos: Vector3, skala: float = 1.0) -> Node3D:
	var g := MeshKit.grup(induk, "Pohon", pos)
	MeshKit.silinder(0.18 * skala, 1.6 * skala, Mats.kayu(Color(0.40, 0.28, 0.17)), g, Vector3(0, 0.8 * skala, 0), 8)
	MeshKit.bola(1.1 * skala, Mats.flat(Color(0.22, 0.50, 0.24)), g, Vector3(0, 2.2 * skala, 0), 10, 6)
	MeshKit.bola(0.8 * skala, Mats.flat(Color(0.26, 0.56, 0.27)), g, Vector3(0.5 * skala, 2.8 * skala, 0.2), 10, 6)
	return g

## Tiang bendera merah putih.
static func tiang_bendera(induk: Node3D, pos: Vector3) -> Node3D:
	var g := MeshKit.grup(induk, "TiangBendera", pos)
	MeshKit.silinder(0.06, 7.0, Mats.metal(), g, Vector3(0, 3.5, 0), 8)
	MeshKit.kotak(Vector3(1.2, 0.4, 0.02), Mats.flat(Color(0.85, 0.10, 0.13)), g, Vector3(0.62, 6.6, 0))
	MeshKit.kotak(Vector3(1.2, 0.4, 0.02), Mats.flat(Color(0.97, 0.97, 0.97)), g, Vector3(0.62, 6.2, 0))
	return g

## Bangku taman.
static func bangku(induk: Node3D, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var g := MeshKit.grup(induk, "Bangku", pos)
	g.rotation.y = rot_y
	var kayu := Mats.kayu()
	MeshKit.kotak(Vector3(1.4, 0.08, 0.45), kayu, g, Vector3(0, 0.45, 0))
	MeshKit.kotak(Vector3(1.4, 0.35, 0.06), kayu, g, Vector3(0, 0.7, -0.2))
	for sx in [-0.6, 0.6]:
		MeshKit.kotak(Vector3(0.06, 0.45, 0.4), Mats.metal(), g, Vector3(sx, 0.22, 0))
	return g

## Tulisan di papan tulis (Label3D).
static func tulisan_papan(induk: Node3D, teks: String, pos: Vector3) -> Label3D:
	var l := MeshKit.label3d(teks, induk, pos, 40, Color(0.92, 0.95, 0.92))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	return l

# ---------------------------------------------------------------- TEKSTUR REALISTIS
static var _tex_cache: Dictionary = {}

static func _noise_img(ukuran: int, freq: float, seed_nilai: int, oktaf: int = 3) -> Image:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.seed = seed_nilai
	n.fractal_octaves = oktaf
	return n.get_image(ukuran, ukuran, false, false)

static func _tex_dari(kunci: String, bikin: Callable) -> ImageTexture:
	if _tex_cache.has(kunci):
		return _tex_cache[kunci]
	var t: ImageTexture = bikin.call()
	_tex_cache[kunci] = t
	return t

## Warna dasar + variasi noise halus (cat tembok / beton / aspal / rumput).
static func tex_noise_warna(kunci: String, a: Color, b: Color, freq: float, seed_nilai: int, ukuran: int = 128) -> ImageTexture:
	return _tex_dari(kunci, func():
		var im := _noise_img(ukuran, freq, seed_nilai)
		var out := Image.create(ukuran, ukuran, false, Image.FORMAT_RGB8)
		for y in range(ukuran):
			for x in range(ukuran):
				var v := im.get_pixel(x, y).r
				out.set_pixel(x, y, a.lerp(b, v))
		out.generate_mipmaps()
		return ImageTexture.create_from_image(out))

## Keramik dengan nat (grout) dan variasi tiap ubin.
static func tex_keramik(dasar: Color = Color(0.82, 0.80, 0.74)) -> ImageTexture:
	return _tex_dari("keramik_" + dasar.to_html(), func():
		var u := 128
		var out := Image.create(u, u, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var tile := 64
		var warna_ubin: Array = []
		for i in range(4):
			warna_ubin.append(dasar.darkened(rng.randf() * 0.07))
		for y in range(u):
			for x in range(u):
				var tx := x / tile
				var ty := y / tile
				var c: Color = warna_ubin[(tx + ty * 2) % 4]
				if x % tile < 2 or y % tile < 2:
					c = dasar.darkened(0.30)
				out.set_pixel(x, y, c)
		out.generate_mipmaps()
		return ImageTexture.create_from_image(out))

## Serat kayu horizontal.
static func tex_kayu(dasar: Color = Color(0.50, 0.33, 0.19)) -> ImageTexture:
	return _tex_dari("kayu_" + dasar.to_html(), func():
		var u := 128
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.02
		n.seed = 3
		var out := Image.create(u, u, false, Image.FORMAT_RGB8)
		for y in range(u):
			for x in range(u):
				var v := n.get_noise_2d(x * 0.15, y * 3.0) * 0.5 + 0.5
				out.set_pixel(x, y, dasar.darkened(0.25).lerp(dasar.lightened(0.12), v))
		out.generate_mipmaps()
		return ImageTexture.create_from_image(out))

## Paving blok (batu bata persegi panjang) untuk jalan.
static func tex_paving() -> ImageTexture:
	return _tex_dari("paving", func():
		var u := 128
		var out := Image.create(u, u, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 9
		for by in range(4):
			for bx in range(4):
				var geser := 16 if by % 2 == 1 else 0
				var c := Color(0.62, 0.60, 0.56).darkened(rng.randf() * 0.12)
				for y in range(by * 32, by * 32 + 32):
					for x in range(bx * 32, bx * 32 + 32):
						var xx := (x + geser) % u
						var tepi := (y % 32) < 2 or (x % 32) < 2
						out.set_pixel(xx, y, Color(0.36, 0.35, 0.33) if tepi else c)
		out.generate_mipmaps()
		return ImageTexture.create_from_image(out))

static func _mat_tiling(tex: Texture2D, skala: Vector3, rough: float = 0.9, triplanar: bool = false) -> StandardMaterial3D:
	var m := Mats.tekstur(tex)
	m.roughness = rough
	m.uv1_scale = skala
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = skala
	return m

static func mat_plester(warna_a: Color = Color(0.90, 0.89, 0.85), warna_b: Color = Color(0.80, 0.79, 0.74)) -> StandardMaterial3D:
	var tex := tex_noise_warna("plester_" + warna_a.to_html(), warna_b, warna_a, 0.04, 21)
	return _mat_tiling(tex, Vector3(0.25, 0.25, 0.25), 0.95, true)

static func mat_keramik_lantai() -> StandardMaterial3D:
	return _mat_tiling(tex_keramik(), Vector3(0.5, 0.5, 0.5), 0.35, true)

static func mat_kayu_meja() -> StandardMaterial3D:
	return _mat_tiling(tex_kayu(), Vector3(1.0, 1.0, 1.0), 0.6, true)

static func mat_paving() -> StandardMaterial3D:
	return _mat_tiling(tex_paving(), Vector3(0.4, 0.4, 0.4), 0.9, true)

static func mat_aspal_lapangan() -> StandardMaterial3D:
	var tex := tex_noise_warna("aspal", Color(0.22, 0.23, 0.25), Color(0.34, 0.35, 0.37), 0.35, 33)
	return _mat_tiling(tex, Vector3(0.3, 0.3, 0.3), 0.85, true)

static func mat_rumput_nyata() -> StandardMaterial3D:
	var tex := tex_noise_warna("rumput2", Color(0.20, 0.38, 0.17), Color(0.40, 0.58, 0.28), 0.12, 44)
	return _mat_tiling(tex, Vector3(0.18, 0.18, 0.18), 1.0, true)

static func mat_atap() -> StandardMaterial3D:
	var tex := tex_noise_warna("atap", Color(0.45, 0.17, 0.14), Color(0.62, 0.26, 0.20), 0.2, 12)
	return _mat_tiling(tex, Vector3(0.3, 0.3, 0.3), 0.8, true)
