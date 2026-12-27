extends Node3D
# Vitrine : un objet de Formes vu de plusieurs cotes sur fond neutre.
#   vitrine <objet> <distance> [angle:hauteur ...]  -> captures/v_<objet>.jpg (vues cote a cote)
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var nom := a[0]; var dist := float(a[1])
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.46, 0.60, 0.70); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.62, 0.74, 0.92); env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if a.has("agx") else Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var so := DirectionalLight3D.new(); so.rotation_degrees = Vector3(-46, 38, 0); so.light_color = Color(1.0, 0.95, 0.86); so.light_energy = 1.25; so.shadow_enabled = true; so.directional_shadow_max_distance = 12.0; add_child(so)
	var o: Node3D
	match nom:
		"raft": o = Formes.raft()
		"kayak": o = Formes.kayak()
		"canoe": o = Formes.canoe()
		"main_g": o = Formes.main(true)
		"main_d": o = Formes.main(false)
		"pagaie_double": o = Formes.pagaie_double()
		"pagaie_simple": o = Formes.pagaie_simple()
		"rame": o = Formes.rame()
	add_child(o)
	for c in o.get_children():
		if c.name == "Couvercle": c.visible = false
	var cam := Camera3D.new(); cam.fov = 40.0; cam.near = 0.01; add_child(cam); cam.make_current()
	var vues := []
	for q in a.slice(2):
		if ":" in q: vues.append(q)
	if vues.is_empty(): vues = ["30:25", "120:25", "210:25", "300:25"]
	var ims := []
	for q: String in vues:
		var p := q.split(":"); var an := deg_to_rad(float(p[0])); var h := deg_to_rad(float(p[1])); var cible := Vector3(float(p[2]), float(p[3]), float(p[4])) if p.size() > 4 else Vector3.ZERO
		var d := dist * (float(p[5]) if p.size() > 5 else 1.0)
		cam.position = cible + Vector3(sin(an) * cos(h), sin(h), cos(an) * cos(h)) * d; cam.look_at(cible)
		for k in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		ims.append(get_viewport().get_texture().get_image())
	var l: int = ims[0].get_width(); var hh: int = ims[0].get_height(); var col := 2; var lig := ceili(ims.size() / 2.0)
	var pl := Image.create(l * col, hh * lig, false, Image.FORMAT_RGB8)
	for k in ims.size():
		var im: Image = ims[k]; im.convert(Image.FORMAT_RGB8); pl.blit_rect(im, Rect2i(0, 0, l, hh), Vector2i((k % 2) * l, (k / 2) * hh))
	pl.save_jpg("res://captures/v_%s.jpg" % nom, 0.92); get_tree().quit()
