class_name Eclats
## Gouttes etirees par leur vitesse et voiles de brume : coups de pagaie, plongeons, receptions de chute.

static var _mats := {}

static func matiere(brume: bool) -> ShaderMaterial:
	if not _mats.has(brume):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/goutte.gdshader"); m.render_priority = 4
		m.set_shader_parameter("flou", 1.0 if brume else 0.85); m.set_shader_parameter("force", 0.30 if brume else 0.95); m.set_shader_parameter("pres", Vector2(0.6, 2.2) if brume else Vector2(0.25, 0.8)); _mats[brume] = m
		if brume: m.set_shader_parameter("bruit", load("res://assets/bruit.png")); m.set_shader_parameter("dechire", 1.0)
	return _mats[brume]

## Les eclats prennent la lumiere du lieu : dores au soleil couchant, bleutes sous la lune.
static func teinter(b: Dictionary) -> void:
	var c := Color(0.90, 0.96, 1.0).lerp(b.soleil_c, 0.38) * (0.62 if b.get("nuit", false) else 1.0)
	for k: bool in [false, true]: matiere(k).set_shader_parameter("teinte", Color(c.r, c.g, c.b))

static func voile(taille: Vector2, brume := false) -> QuadMesh:
	var q := QuadMesh.new(); q.size = taille; q.material = matiere(brume); return q

## Prepare un jet de gouttes : v = vitesse moyenne, ouverture en degres, rayon de la zone d'ou elles partent.
static func gouttes(nb: int, v: Vector3, ouverture: float, rayon: float, duree := 1.3, taille := Vector2(0.015, 0.056)) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = nb; p.lifetime = duree; p.one_shot = true; p.explosiveness = 0.90; p.local_coords = false; p.emitting = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY; p.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 16, 40))
	var pm := ParticleProcessMaterial.new(); pm.direction = v.normalized(); pm.spread = ouverture; pm.initial_velocity_min = v.length() * 0.60; pm.initial_velocity_max = v.length() * 1.22; pm.gravity = Vector3(0, -8.5, 0); pm.scale_min = 0.30; pm.scale_max = 1.7
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = rayon; pm.color_ramp = _rampe([0.0, 0.7, 1.0], [1.0, 0.9, 0.0]); p.process_material = pm; p.draw_pass_1 = voile(taille)
	return p

## Bouffee de brume qui gonfle et s'efface.
static func brume(nb: int, v: Vector3, rayon: float, taille: float, duree := 1.5) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = nb; p.lifetime = duree; p.one_shot = true; p.explosiveness = 0.85; p.local_coords = false; p.emitting = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD; p.visibility_aabb = AABB(Vector3(-20, -8, -20), Vector3(40, 16, 40))
	var pm := ParticleProcessMaterial.new(); pm.direction = v.normalized(); pm.spread = 24.0; pm.initial_velocity_min = v.length() * 0.5; pm.initial_velocity_max = v.length(); pm.gravity = Vector3(0, -1.6, 0); pm.damping_min = 0.8; pm.damping_max = 1.6; pm.scale_min = 0.6; pm.scale_max = 1.3
	var c := Curve.new(); c.add_point(Vector2(0, 0.35)); c.add_point(Vector2(1, 1.0)); var ct := CurveTexture.new(); ct.curve = c; pm.scale_curve = ct
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = rayon; pm.color_ramp = _rampe([0.0, 0.18, 1.0], [0.0, 1.0, 0.0]); p.process_material = pm; p.draw_pass_1 = voile(Vector2(taille, taille), true)
	return p

## Lance un jet unique, qui disparait de lui-meme.
static func lancer(parent: Node, p: GPUParticles3D, ou: Vector3) -> void:
	p.position = ou; parent.add_child(p); p.emitting = true; p.finished.connect(p.queue_free)

static func _rampe(quand: Array, alpha: Array) -> GradientTexture1D:
	var g := Gradient.new(); g.offsets = PackedFloat32Array(quand); var cs := PackedColorArray()
	for a in alpha: cs.append(Color(1, 1, 1, a))
	g.colors = cs; var t := GradientTexture1D.new(); t.gradient = g; t.width = 32; return t
