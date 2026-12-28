class_name Panneau extends Node3D
## Panneau flottant : cartes et boutons vises avec la manette ou la souris.
signal choisi(id: String)
var boutons: Array = []   # {id, noeud, mat, taille, texte}
var survol := -1
var vus := [-1, -1]     # bouton vise par chaque main
var actif := true
var lasers: Array = []
var ouverture := 0.0

func _ready() -> void:
	for k in 2:
		var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.0, 0.86, 0.60, 0.75); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.render_priority = 30; m.no_depth_test = true; m.disable_fog = true
		var c := CylinderMesh.new(); c.top_radius = 0.0016; c.bottom_radius = 0.0035; c.height = 1.0; c.radial_segments = 6
		var n := MeshInstance3D.new(); n.mesh = c; n.material_override = m; n.top_level = true; n.visible = false; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
		var s := SphereMesh.new(); s.radius = 0.012; s.height = 0.024; s.radial_segments = 10; s.rings = 6
		var b := MeshInstance3D.new(); b.mesh = s; b.material_override = m; b.top_level = true; b.visible = false; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b)
		lasers.append([n, b])

static func texte(t: String, taille: float, couleur := Color(1, 0.98, 0.93), largeur := 0.0, contour := 10) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font_size = 64; l.pixel_size = taille / 64.0; l.modulate = couleur; l.outline_size = contour; l.outline_modulate = Color(0.06, 0.05, 0.16, 0.85)
	l.render_priority = 22; l.outline_render_priority = 21; l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC; l.shaded = false; l.double_sided = false; l.no_depth_test = true   # lisible meme contre une paroi
	if largeur > 0.0: l.width = largeur / l.pixel_size; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

static func plaque(taille: Vector2, image: Texture2D = null, fond := Color(0.09, 0.09, 0.22, 0.80)) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = taille
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/plaque.gdshader"); m.set_shader_parameter("taille", taille); m.set_shader_parameter("fond", fond); m.render_priority = 20
	if image: m.set_shader_parameter("image", image); m.set_shader_parameter("avec_image", 1.0)
	var n := MeshInstance3D.new(); n.mesh = q; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func bouton(id: String, t: String, pos: Transform3D, taille: Vector2, image: Texture2D = null, sous := "") -> Node3D:
	var n := Node3D.new(); n.transform = pos; add_child(n)
	var p := plaque(taille, image); n.add_child(p)
	if image == null:
		var l := texte(t, _corps(t, taille)); l.position.z = 0.006; n.add_child(l)
		boutons.append({"id": id, "noeud": n, "mat": p.material_override, "taille": taille, "texte": l, "e": 0.0})
	else:
		var l := texte(t, 0.092, Color(1, 0.98, 0.93), 0.0, 24); l.position = Vector3(0, -taille.y * 0.5 + 0.262, 0.012); n.add_child(l)   # contour large : le bas des images peut etre blanc d'ecume
		var s := texte(sous, 0.038, Color(1.0, 0.90, 0.78), taille.x - 0.10, 24); s.outline_modulate.a = 1.0; s.position = Vector3(0, -taille.y * 0.5 + 0.112, 0.012); n.add_child(s)
		boutons.append({"id": id, "noeud": n, "mat": p.material_override, "taille": taille, "texte": l, "e": 0.0})
	return n

static func _corps(t: String, taille: Vector2) -> float: return minf(taille.y * 0.42, (taille.x - 0.07) / (t.length() * 0.56))

func renommer(id: String, t: String) -> void:
	for b in boutons: if b.id == id: (b.texte as Label3D).text = t; (b.texte as Label3D).pixel_size = _corps(t, b.taille) / 64.0

func actualiser(j: Joueur, dt: float) -> void:
	ouverture = minf(ouverture + dt * 2.5, 1.0); scale = Vector3.ONE * lerpf(0.88, 1.0, 1.0 - pow(1.0 - ouverture, 3.0))
	survol = -1
	for k in ([0, 1] if j.vr else [1]):
		var r: Array = j.rayon(k); var o: Vector3 = r[0]; var d: Vector3 = r[1]; var tmin := 6.0; var touche := -1
		for i in boutons.size():
			var t: Transform3D = (boutons[i].noeud as Node3D).global_transform; var n := t.basis.z.normalized(); var den := d.dot(n)
			if den > -0.01: continue
			var x := (t.origin - o).dot(n) / den
			if x < 0.0 or x > tmin: continue
			var loc := t.affine_inverse() * (o + d * x); var ta: Vector2 = boutons[i].taille
			if absf(loc.x) < ta.x * 0.5 and absf(loc.y) < ta.y * 0.5: tmin = x; touche = i
		if j.vr:
			var cyl: MeshInstance3D = lasers[k][0]; var bille: MeshInstance3D = lasers[k][1]; var lon := tmin if touche >= 0 else 1.6
			cyl.visible = true; bille.visible = touche >= 0
			var y := d; var xx := y.cross(Vector3.UP).normalized(); cyl.global_transform = Transform3D(Basis(xx, y * lon, xx.cross(y)), o + d * lon * 0.5); bille.global_position = o + d * tmin
		var avant: int = vus[k]; vus[k] = touche
		if touche >= 0:
			survol = touche
			if touche != avant: j.vibrer(k, 0.25, 0.03)
			if actif and ouverture > 0.8 and j.presse("choisir_g" if k == 0 else "choisir_d"):
				j.vibrer(k, 0.6, 0.06); choisi.emit(boutons[touche].id); return
	for i in boutons.size():
		var b: Dictionary = boutons[i]; b.e = move_toward(b.e, 1.0 if i in vus else 0.0, dt * 6.0)
		(b.mat as ShaderMaterial).set_shader_parameter("survol", b.e); (b.noeud as Node3D).scale = Vector3.ONE * (1.0 + 0.05 * b.e)
