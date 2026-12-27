extends SceneTree
# Fabrique toutes les textures du jeu (aucune image externe).
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.seed = 7
	atlas()
	noise_tile()
	water_normal()
	glow()
	quit()

func leaf(img: Image, ox: int, oy: int, size: int, p: Vector2, ang: float, l: float, w: float, v: float) -> void:
	var c := cos(ang); var s := sin(ang)
	var r := int(ceil(max(l, w)))
	for y in range(int(p.y) - r, int(p.y) + r + 1):
		for x in range(int(p.x) - r, int(p.x) + r + 1):
			if x < 2 or y < 2 or x >= size - 2 or y >= size - 2: continue
			var dx := x - p.x; var dy := y - p.y
			var a := (dx * c + dy * s) / l
			var b := (-dx * s + dy * c) / w
			var prof := 1.0 - a * a
			if prof <= 0.0 or absf(b) > prof * (1.0 - 0.25 * a): continue
			var k := v * (0.86 + 0.14 * a) * (0.9 if absf(b) < 0.09 else 1.0) * (1.0 - 0.12 * signf(b))
			img.set_pixel(ox + x, oy + y, Color(k, k, k, 1))

func atlas() -> void:
	var q := 512
	var img := Image.create(q * 2, q * 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.75, 0.75, 0.75, 0))
	# 0,0 : touffe de feuilles rondes
	for i in 230:
		var t := float(i) / 230.0
		var rad := (1.0 - t * 0.55) * 205.0 * sqrt(rng.randf())
		var a := rng.randf() * TAU
		var p := Vector2(256, 256) + Vector2(cos(a), sin(a)) * rad
		leaf(img, 0, 0, q, p, a + rng.randf_range(-0.9, 0.9), rng.randf_range(24, 38), rng.randf_range(11, 17), lerpf(0.62, 1.0, t) * rng.randf_range(0.9, 1.0))
	# 1,0 : rameau d'aiguilles (racine en haut, pointe en bas)
	for i in 420:
		var y := 20.0 + 470.0 * float(i) / 420.0
		var width := 215.0 * pow(sin(PI * clampf(y / 560.0 + 0.08, 0, 1)), 0.8)
		var side := 1.0 if i % 2 == 0 else -1.0
		var ln := width * rng.randf_range(0.5, 1.0)
		var ang := (PI * 0.5) - side * rng.randf_range(0.75, 1.1)
		var mid := Vector2(256, y) + Vector2(cos(ang), sin(ang)) * ln * 0.5
		leaf(img, q, 0, q, mid, ang, ln * 0.55, rng.randf_range(5, 9), rng.randf_range(0.65, 1.0))
	# 0,1 : touffe d'herbe (racine en bas)
	for i in 46:
		var bx := 256.0 + rng.randf_range(-120, 120)
		var lean := (bx - 256.0) / 120.0 * 0.45 + rng.randf_range(-0.2, 0.2)
		var h := rng.randf_range(230, 480)
		var v := rng.randf_range(0.7, 1.0)
		for k in 90:
			var t := k / 90.0
			var p := Vector2(bx + lean * h * t * t, 508 - h * t)
			var w := 8.0 * (1.0 - t) + 1.0
			for xx in range(int(p.x - w), int(p.x + w) + 1):
				for yy in range(int(p.y), int(p.y) + 7):
					if xx > 1 and yy > 1 and xx < 510 and yy < 510:
						var g := v * lerpf(0.45, 1.0, t)
						img.set_pixel(xx, q + yy, Color(g, g, g, 1))
	# 1,1 : fleur a cinq petales
	for k in 5:
		var a := TAU * k / 5.0 - PI / 2
		leaf(img, q, q, q, Vector2(256, 256) + Vector2(cos(a), sin(a)) * 125, a, 118, 82, 0.95)
	for y in range(200, 313):
		for x in range(200, 313):
			if Vector2(x - 256, y - 256).length() < 48: img.set_pixel(q + x, q + y, Color(1, 0.72, 0.15, 1))
	img.save_png("res://assets/feuillage.png")

func noise_tile() -> void:
	var a := FastNoiseLite.new(); a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; a.frequency = 0.012; a.fractal_octaves = 5
	var b := FastNoiseLite.new(); b.noise_type = FastNoiseLite.TYPE_CELLULAR; b.frequency = 0.03; b.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	b.fractal_type = FastNoiseLite.FRACTAL_NONE
	var c := FastNoiseLite.new(); c.seed = 4; c.frequency = 0.006; c.fractal_octaves = 3
	var ia := a.get_seamless_image(512, 512); var ib := b.get_seamless_image(512, 512); var ic := c.get_seamless_image(512, 512)
	var o := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			o.set_pixel(x, y, Color(ia.get_pixel(x, y).r, ib.get_pixel(x, y).r, ic.get_pixel(x, y).r))
	o.save_png("res://assets/bruit.png")

func water_normal() -> void:
	var a := FastNoiseLite.new(); a.seed = 9; a.frequency = 0.014; a.fractal_octaves = 4; a.fractal_gain = 0.45
	var h := a.get_seamless_image(512, 512)
	var o := Image.create(512, 512, false, Image.FORMAT_RGB8)
	for y in 512:
		for x in 512:
			var dx := h.get_pixel((x + 1) % 512, y).r - h.get_pixel((x + 511) % 512, y).r
			var dy := h.get_pixel(x, (y + 1) % 512).r - h.get_pixel(x, (y + 511) % 512).r
			var n := Vector3(-dx * 14.0, -dy * 14.0, 1).normalized()
			o.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, h.get_pixel(x, y).r))
	o.save_png("res://assets/eau.png")

func glow() -> void:
	var o := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := clampf(1.0 - Vector2(x - 63.5, y - 63.5).length() / 63.0, 0, 1)
			o.set_pixel(x, y, Color(1, 1, 1, d * d * d + 0.6 * smoothstep(0.75, 0.95, d)))
	o.save_png("res://assets/halo.png")
