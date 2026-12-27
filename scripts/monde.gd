class_name Monde extends Node3D
## Charge un decor cuit et l'habille : ciel, lumiere, brume, lucioles, embruns, ambiance sonore.
var cle := ""
var b: Dictionary
var R: Riviere
var env: Environment
var soleil: DirectionalLight3D
var lointain: Node3D
var temps := 0.0
static var mobile := false

func charger(c: String) -> void:
	cle = c; b = Biomes.tous()[c]; R = Riviere.new(b)
	var decor: Node3D = load("res://mondes/%s.scn" % c).instantiate()
	add_child(decor)
	lointain = decor.get_node("Lointain")
	decor.name = "Decor"
	if mobile: materiaux_quest(decor); alleger(decor)
	ciel(); motes()
	for m in decor.get_children():
		if m is Marker3D: embrun(m)

func ciel() -> void:
	var we := WorldEnvironment.new(); env = Environment.new(); we.environment = env; add_child(we)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/ciel.gdshader"); sm.set_shader_parameter("bruit", load("res://assets/bruit.png"))
	for k in b.ciel: sm.set_shader_parameter(k, b.ciel[k])
	var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = b.ambiante; env.ambient_light_energy = b.ambiante_e
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15; env.tonemap_white = 5.0
	env.fog_enabled = true; env.fog_light_color = b.brume; env.fog_density = b.brume_d; env.fog_sky_affect = 0.0; env.fog_sun_scatter = 0.18
	if not mobile:
		env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.04; env.glow_hdr_threshold = 1.05
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		env.adjustment_enabled = true; env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.03
	soleil = DirectionalLight3D.new(); soleil.rotation_degrees = b.soleil; soleil.light_color = b.soleil_c; soleil.light_energy = b.soleil_e
	soleil.light_specular = 0.8
	if not mobile:
		soleil.shadow_enabled = true; soleil.directional_shadow_max_distance = 95.0; soleil.shadow_blur = 1.4; soleil.shadow_opacity = 0.85
		soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(soleil)

func motes() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2, 2)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/lucioles.gdshader")
	m.set_shader_parameter("halo", load("res://assets/halo.png")); m.set_shader_parameter("couleur_a", b.motes[0]); m.set_shader_parameter("couleur_b", b.motes[1])
	m.set_shader_parameter("taille", b.motes[2] * (2.0 if mobile else 1.0)); m.set_shader_parameter("force", minf(b.motes[3], 0.9) if mobile else b.motes[3]); m.set_shader_parameter("chute", b.motes[4])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = 160 if mobile else 340
	var r := RandomNumberGenerator.new(); r.seed = 5
	for k in mm.instance_count:
		mm.set_instance_transform(k, Transform3D()); mm.set_instance_color(k, Color.WHITE); mm.set_instance_custom_data(k, Color(r.randf(), r.randf(), r.randf(), r.randf()))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)

func embrun(m: Marker3D) -> void:
	var p := GPUParticles3D.new(); p.amount = 6 if mobile else 26; p.lifetime = 2.6; p.position = m.global_position; p.preprocess = 2.0
	var t: float = m.get_meta("taille") * (0.8 if mobile else 1.0)
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(t, 0.2, t * 0.7)
	pm.direction = Vector3.UP; pm.spread = 50; pm.initial_velocity_min = 0.6; pm.initial_velocity_max = 2.0; pm.gravity = Vector3(0, -0.35, 0)
	pm.scale_min = 0.7; pm.scale_max = 1.6
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.3, Color(1, 1, 1, 0.20))
	var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt; p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(t, t)
	var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = load("res://assets/halo.png"); sm.vertex_color_use_as_albedo = true; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.albedo_color = (b.brume as Color).lerp(Color.WHITE, 0.6); sm.disable_receive_shadows = true
	q.material = sm; p.draw_pass_1 = q; p.visibility_range_end = 140.0; add_child(p)

func _process(dt: float) -> void:
	temps += dt
	RenderingServer.global_shader_parameter_set("temps_eau", temps)
	var c := get_viewport().get_camera_3d()
	if c and lointain: lointain.global_position = Vector3(c.global_position.x, R.eau_y(clampf(-c.global_position.z, 0, R.longueur)), c.global_position.z)

var _sous := false
func plonger(oui: bool) -> void:
	if oui == _sous: return
	_sous = oui
	if oui: env.fog_light_color = (b.eau.clair as Color).lerp(b.eau.profond, 0.45); env.fog_density = 0.16; env.fog_sky_affect = 1.0
	else: env.fog_light_color = b.brume; env.fog_density = b.brume_d; env.fog_sky_affect = 0.0

## Casque autonome (Quest) : memes paysages, feuillage dose selon le casque et la fluidite mesuree.
## niveau 2 = Quest 3, 1 = Quest 2, 0 = secours (applique tout seul si l'image ne suit pas).
static var niveau := 1
const PORTEES := {"Herbe": [16.0, 24.0, 34.0], "Fleurs": [18.0, 26.0, 36.0], "Rochers": [55.0, 80.0, 110.0], "Cristaux": [70.0, 90.0, 130.0], "Champignons": [70.0, 90.0, 120.0], "Lanternes": [90.0, 120.0, 160.0], "Lianes": [60.0, 80.0, 110.0], "Orgues": [70.0, 100.0, 140.0], "Glacons": [50.0, 70.0, 100.0], "Gemmes": [110.0, 150.0, 200.0]}
const PRES := [26.0, 42.0, 60.0]
func alleger(decor: Node) -> void:
	for n in decor.get_children():
		if not n is GeometryInstance3D: continue
		var nom := String(n.name); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nom.begins_with("Lit") and Biomes.genre(cle) != "canyoning": n.visible = false   # fond cache par l'eau profonde
		for k in PORTEES: if nom.begins_with(k): n.visibility_range_end = PORTEES[k][niveau]
		if n is MultiMeshInstance3D:
			var mm: MultiMesh = n.multimesh; var part := 1.0
			if nom.begins_with("ArbresL"): n.visibility_range_begin = PRES[niveau]; n.visibility_range_end = [240.0, 330.0, 420.0][niveau]
			elif nom.begins_with("ArbresIles"): part = [0.4, 0.6, 1.0][niveau]
			elif nom.begins_with("Arbres"): n.visibility_range_end = PRES[niveau]
			elif nom.begins_with("Foret"): part = [0.25, 0.42, 0.75][niveau]; n.visibility_range_end = [220.0, 300.0, 380.0][niveau]
			elif nom.begins_with("Herbe"): part = [0.40, 0.62, 0.90][niveau]
			mm.visible_instance_count = -1 if part >= 1.0 else int(ceil(mm.instance_count * part))

## Materiaux Quest : la lumiere est calculee par sommet au lieu d'etre calculee par pixel.
var _quest := {}   # famille d'effet -> materiaux
func materiaux_quest(decor: Node) -> void:
	_quest = {}
	var vus := {}; var sol := Basis.from_euler(Vector3(deg_to_rad(b.soleil.x), deg_to_rad(b.soleil.y), 0)).z.normalized()
	for n in decor.get_children():
		if not n is GeometryInstance3D: continue
		var ms := [n.material_override]
		if n is MeshInstance3D and n.mesh: for k in n.mesh.get_surface_count(): ms.append(n.mesh.surface_get_material(k))
		for m in ms:
			if not m is ShaderMaterial or vus.has(m): continue
			vus[m] = true; var fam: String = m.shader.resource_path.get_file().get_basename().trim_suffix("_q"); var ch := "res://shaders/%s_q.gdshader" % fam
			if not ResourceLoader.exists(ch): continue
			m.shader = load(ch); m.set_shader_parameter("q_dir", sol)
			if fam == "eau" and Biomes.genre(cle) == "canyoning": m.set_shader_parameter("plein", 0.62)
			if not _quest.has(fam): _quest[fam] = []
			_quest[fam].append(m)
	for fam in _quest: regler_quest(fam, REGLAGES_QUEST.get(cle, {}).get(fam, [1.0, 1.0, 0.0, 1.0]))

## Part de lumiere ambiante, de soleil, de voile du ciel et de reflet, puis teinte (rouge, vert, bleu), ajustees pour retrouver l'image du PC.
const REGLAGES_QUEST := {
	"kayak": {"sol": [1.75, 0.80, 0.045, 1.0], "feuillage": [1.45, 1.0, 0.15, 1.0], "eau": [0.89, 1.0, 0.13, 1.27]},
	"canoe": {"sol": [2.70, 1.0, 0.0, 1.0, 0.92, 1.49, 1.0], "feuillage": [3.0, 2.2, 0.05, 1.0, 1.12, 1.49, 1.12], "eau": [1.35, 1.0, 0.0, 1.0, 1.22, 2.70, 1.22]},
	"rafting": {"sol": [1.82, 0.80, 0.0, 1.0], "feuillage": [2.0, 1.0, 0.0, 1.0], "eau": [1.0, 1.0, 0.05, 1.35]},
	"kayak_x": {"sol": [1.82, 1.35, 0.0, 1.0, 1.26, 1.0, 1.0], "feuillage": [1.35, 0.74, 0.15, 1.0], "eau": [2.46, 0.55, 0.0, 1.0]},
	"canoe_x": {"sol": [2.46, 1.0, 0.05, 1.0, 1.0, 1.25, 0.82], "feuillage": [3.0, 1.07, 0.0, 1.0, 1.22, 1.22, 0.82], "eau": [2.46, 1.0, 0.0, 1.98, 1.12, 1.0, 0.67]},
	"rafting_x": {"sol": [2.15, 0.72, 0.0, 1.0, 1.12, 1.06, 1.0], "feuillage": [1.0, 2.0, 0.05, 1.0, 0.82, 1.0, 1.0], "eau": [1.24, 1.26, 0.0, 1.82]},
	"canyoning_x": {"sol": [1.43, 1.16, 0.147, 1.0, 1.22, 1.09, 0.92], "feuillage": [2.46, 1.35, 0.05, 1.0, 1.0, 1.22, 1.0], "eau": [1.25, 1.0, 0.0, 0.74, 1.0, 1.49, 1.0]},
	"canyoning": {"sol": [1.60, 0.82, 0.04, 1.0], "feuillage": [1.97, 1.0, 0.08, 1.0], "eau": [1.31, 1.0, 0.0, 1.35]},
}
func regler_quest(fam: String, r: Array) -> void:
	var cs: Color = (b.soleil_c as Color).srgb_to_linear() * float(b.soleil_e) * float(r[1]); var ca: Color = (b.ambiante as Color).srgb_to_linear() * float(b.ambiante_e)
	if r.size() > 4: var te := Color(r[4], r[5], r[6]); cs *= te; ca *= te
	for m in _quest.get(fam, []):
		m.set_shader_parameter("q_soleil", Vector3(cs.r, cs.g, cs.b)); m.set_shader_parameter("q_amb", Vector3(ca.r, ca.g, ca.b) * float(r[0]))
		m.set_shader_parameter("q_voile", Vector3(ca.r, ca.g, ca.b) * float(r[2])); m.set_shader_parameter("q_reflet", float(r[3]))

## Surveille la fluidite : deux mesures faibles de suite, et l'on adoucit les bords un peu moins puis l'on retire du feuillage lointain.
var _t_mesure := -3.0   # laisse passer les premieres secondes
var _n_mesure := 0
var _faibles := 0
func surveiller(dt: float, joueur: Joueur) -> void:
	_t_mesure += dt
	if _t_mesure < 0.0: return
	_n_mesure += 1
	if _t_mesure < 3.0: return
	var ips := _n_mesure / _t_mesure; var cadence := joueur.lire_cadence(); _t_mesure = 0.0; _n_mesure = 0
	_faibles = _faibles + 1 if ips < cadence * 0.92 else 0
	if _faibles < 2 or niveau == 0: return
	_faibles = 0; var vp := get_viewport()
	if vp.msaa_3d == Viewport.MSAA_4X: vp.msaa_3d = Viewport.MSAA_2X
	else: niveau -= 1; alleger(get_node("Decor"))
	print("Fluidite %.0f images/s sur %.0f : detail %d" % [ips, cadence, niveau])
