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
	ciel(); motes(); Eclats.teinter(b)
	if not mobile: RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); if finesse > 0: affiner()
	for m in decor.get_children():
		if m is Marker3D: embrun(m)
	for h: Array in R.chutes:
		if h[2] < 6.0 and h[1] > 1.2: pied_de_chute(float(h[0]) + float(h[2]))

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

## Au pied d'une grande chute : un rideau de brume sur toute la largeur, et des gouttes qui sautent.
func pied_de_chute(s: float) -> void:
	var w := R.demi_largeur(s) * 0.85 * sqrt(1.0 + pow(R.dcx(s), 2.0)); var tr := Transform3D(Basis(), Vector3(R.cx(s), R.eau_y(s) + 0.35, -s)) # la levre des chutes suit l'axe x
	var p := Eclats.brume(10 if mobile else 34, Vector3(0, 1.1, -1.5), 1.0, 5.6, 4.6); p.one_shot = false; p.explosiveness = 0.0; p.preprocess = 4.6; p.emitting = true; p.transform = tr.translated_local(Vector3(0, 0, -1.4)); p.visibility_range_end = 150.0
	var pm: ParticleProcessMaterial = p.process_material; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(w * 1.1, 0.2, 2.2); pm.gravity = Vector3(0, -0.25, 0); pm.spread = 40.0; pm.damping_min = 0.1; pm.damping_max = 0.4
	(p.draw_pass_1 as QuadMesh).material = matiere_brume(R.eau_y(s), 1.0 if mobile else 0.62); add_child(p)
	if mobile: return
	var q := Eclats.gouttes(90, Vector3(0, 3.6, 0), 34.0, 1.0, 0.95, Vector2(0.03, 0.09)); q.one_shot = false; q.explosiveness = 0.0; q.preprocess = 1.0; q.emitting = true; q.transform = tr; q.visibility_range_end = 70.0
	var qm: ParticleProcessMaterial = q.process_material; qm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; qm.emission_box_extents = Vector3(w, 0.1, 0.5); add_child(q)

## Brume d'un lieu : eclairee par son ombre et un peu de soleil, fondue a la hauteur de l'eau.
func matiere_brume(eau: float, force: float) -> ShaderMaterial:
	var mb := ShaderMaterial.new(); mb.shader = load("res://shaders/brume.gdshader"); mb.render_priority = 4; mb.set_shader_parameter("bruit", load("res://assets/bruit.png")); mb.set_shader_parameter("eau", eau); mb.set_shader_parameter("force", force)
	var c := (b.ambiante as Color).srgb_to_linear() * float(b.ambiante_e) + (b.soleil_c as Color).srgb_to_linear() * float(b.soleil_e) * 0.15
	mb.set_shader_parameter("teinte", Color(minf(c.r, 0.9), minf(c.g, 0.9), minf(c.b, 0.9)).linear_to_srgb()); return mb

## Au pied d'une cascade de la rive.
func embrun(m: Marker3D) -> void:
	for h: Array in R.chutes: if h[2] < 6.0 and h[1] > 1.2 and absf(-m.global_position.z - float(h[0]) - float(h[2]) - 1.0) < 0.6: return # deja fait par pied_de_chute
	var t: float = m.get_meta("taille"); var p := Eclats.brume(4 if mobile else 16, Vector3(0, 1.3, 0), 1.0, t * 1.7, 3.6); p.one_shot = false; p.explosiveness = 0.0; p.preprocess = 3.6; p.emitting = true; p.position = m.global_position; p.visibility_range_end = 140.0
	var pm: ParticleProcessMaterial = p.process_material; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(t * 0.8, 0.2, t * 0.6); pm.gravity = Vector3(0, -0.25, 0); pm.spread = 45.0; pm.damping_min = 0.1; pm.damping_max = 0.4
	(p.draw_pass_1 as QuadMesh).material = matiere_brume(m.global_position.y - 0.3, 0.9 if mobile else 0.60); add_child(p)

var fige := false   # pause ou chargement : l'eau attend avec le bateau
func _process(dt: float) -> void:
	if not fige: temps += clampf(dt, 0.0005, 0.04)   # le meme pas que le bateau, dans main.gd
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
const PRES := [26.0, 62.0, 85.0]
func alleger(decor: Node) -> void:
	for n in decor.get_children():
		if not n is GeometryInstance3D: continue
		var nom := String(n.name); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nom.begins_with("Lit") and Biomes.genre(cle) != "canyoning": n.visible = false   # fond cache par l'eau profonde
		for k in PORTEES: if nom.begins_with(k): n.visibility_range_end = PORTEES[k][niveau]
		if nom.begins_with("Lianes"):   # la portee compte depuis le centre du lot (40 m) : charge 30 m plus tot, il ne surgit plus d'un bloc
			n.visibility_range_end += 30.0
			if int(nom) >= 100: (n.material_override as ShaderMaterial).set_shader_parameter("pousse", PORTEES.Lianes[niveau])   # et chaque plante de paroi grandit a son tour
		if nom.begins_with("Herbe") or nom.begins_with("Fleurs"):   # charge 14 m plus tot, chaque touffe pousse a son tour : un lot de 20 m surgissait d'un bloc devant le bateau
			n.visibility_range_end = PORTEES.Herbe[niveau] + 14.0; (n.material_override as ShaderMaterial).set_shader_parameter("pousse", PORTEES.Herbe[niveau] + 3.0)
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
	var ombre: ShaderMaterial   # herbe et fleurs a l'ombre : sans ombre portee, elles brillaient comme des lampes jaunes au pied des falaises sombres
	for n in decor.get_children():
		if not n is GeometryInstance3D: continue
		if cle == "rafting_x" and (n.name.begins_with("Herbe") or n.name.begins_with("Fleurs")) and a_l_ombre(n.name, sol):
			if not ombre: ombre = n.material_override.duplicate(); ombre.set_shader_parameter("borne", 0.45)
			n.material_override = ombre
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

## Une falaise cache-t-elle le soleil au milieu d'un lot d'herbe, pres de l'eau ? « Herbe12_-1 » : 20 m de la rive gauche, a partir de 220 m.
func a_l_ombre(nom: String, vers: Vector3) -> bool:
	var q := nom.trim_prefix("Herbe").trim_prefix("Fleurs").split("_"); var s := float(q[0]) * 20.0 - 10.0; var d := 5.0
	var x := R.cx(s) + float(q[1]) * (R.demi_largeur(s) + 2.0) * sqrt(1.0 + pow(R.dcx(s), 2.0)); var p := Vector3(x, R.sol(x, s), -s)
	while d < 170.0:
		var o := p + vers * d
		if R.sol(o.x, -o.z) > o.y + 1.1 + 0.05 * d: return true
		d *= 1.25
	return false

## Part de lumiere ambiante, de soleil, de voile du ciel et de reflet, puis teinte (rouge, vert, bleu), ajustees pour retrouver l'image du PC.
const REGLAGES_QUEST := {
	"kayak": {"sol": [2.15, 0.64, 0.075, 1.0, 1.04, 1.04, 0.71], "feuillage": [1.45, 1.0, 0.15, 1.0], "eau": [0.89, 1.0, 0.13, 1.27]},
	"canoe": {"sol": [2.70, 1.0, 0.0, 1.0, 0.92, 1.49, 1.0], "feuillage": [3.0, 2.2, 0.05, 1.0, 1.12, 1.49, 1.12], "eau": [1.35, 1.0, 0.0, 1.0, 1.22, 2.70, 1.22]},
	"rafting": {"sol": [3.05, 0.45, 0.03, 1.0, 1.19, 0.94, 0.61], "feuillage": [2.0, 1.0, 0.0, 1.0], "eau": [1.0, 1.0, 0.05, 1.35]},
	"kayak_x": {"sol": [1.82, 1.35, 0.0, 1.0, 1.26, 1.0, 1.0], "feuillage": [1.35, 0.74, 0.15, 1.0], "eau": [2.46, 0.55, 0.0, 1.0]},
	"canoe_x": {"sol": [2.46, 1.0, 0.05, 1.0, 1.0, 1.25, 0.82], "feuillage": [3.0, 1.07, 0.0, 1.0, 1.22, 1.22, 0.82], "eau": [2.46, 1.0, 0.0, 1.98, 1.12, 1.0, 0.67]},
	"rafting_x": {"sol": [2.15, 0.72, 0.0, 1.0, 1.12, 1.06, 1.0], "feuillage": [1.0, 2.0, 0.05, 1.0, 0.82, 1.0, 1.0], "eau": [1.24, 1.26, 0.0, 1.82]},
	"canyoning_x": {"sol": [1.43, 1.16, 0.147, 1.0, 1.22, 1.09, 0.92], "feuillage": [2.46, 1.35, 0.05, 1.0, 1.0, 1.22, 1.0], "eau": [1.25, 1.0, 0.0, 0.74, 1.0, 1.49, 1.0]},
	"canyoning": {"sol": [1.97, 0.80, 0.04, 1.0, 1.07, 1.0, 0.86], "feuillage": [1.97, 1.0, 0.08, 1.0], "eau": [1.31, 1.0, 0.0, 1.35]},
}
func regler_quest(fam: String, r: Array) -> void:
	var cs: Color = (b.soleil_c as Color).srgb_to_linear() * float(b.soleil_e) * float(r[1]); var ca: Color = (b.ambiante as Color).srgb_to_linear() * float(b.ambiante_e)
	var ecume := Vector3.ONE   # l'ecume et les chutes gardent leur blanc : la teinte n'est que pour l'eau
	if r.size() > 4: var te := Color(r[4], r[5], r[6]); cs *= te; ca *= te; ecume = Vector3(1.0 / te.r, 1.0 / te.g, 1.0 / te.b) * (0.30 * te.r + 0.59 * te.g + 0.11 * te.b)
	for m in _quest.get(fam, []):
		m.set_shader_parameter("q_soleil", Vector3(cs.r, cs.g, cs.b)); m.set_shader_parameter("q_amb", Vector3(ca.r, ca.g, ca.b) * float(r[0]))
		m.set_shader_parameter("q_voile", Vector3(ca.r, ca.g, ca.b) * float(r[2])); m.set_shader_parameter("q_reflet", float(r[3])); m.set_shader_parameter("q_ecume", ecume)

## Sur PC, on mesure le temps de la carte graphique et l'on choisit la finesse d'image qui tient la cadence du casque.
## Chaque ligne : echelle de l'image, lissage des bords, vrais reflets, lueur, puis le cout mesure par rapport a la premiere.
const FINESSES := [[1.0, Viewport.MSAA_4X, true, true, 1.0], [1.0, Viewport.MSAA_2X, true, true, 0.86], [0.85, Viewport.MSAA_2X, true, true, 0.66], [0.72, Viewport.MSAA_2X, false, true, 0.47], [0.62, Viewport.MSAA_2X, false, false, 0.34]]
static var finesse := 0
var _t_pc := -2.0
var _ms_pc := 0.0
var _n_pc := 0
var _avis := 0
func surveiller_pc(dt: float, cadence: float) -> void:
	_t_pc += dt
	if _t_pc < 0.0: return
	_ms_pc += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); _n_pc += 1
	if _t_pc < 2.0: return
	var ms := _ms_pc / _n_pc; _t_pc = 0.0; _ms_pc = 0.0; _n_pc = 0
	var budget := 1000.0 / cadence * 0.86; var vise := finesse; var ici: float = FINESSES[finesse][4]
	if ms > budget:
		while vise < FINESSES.size() - 1 and ms * float(FINESSES[vise][4]) / ici > budget * 0.92: vise += 1
	elif finesse > 0 and ms * float(FINESSES[finesse - 1][4]) / ici < budget * 0.72: vise = finesse - 1
	_avis = _avis + 1 if vise != finesse else 0
	if _avis < 2: return
	_avis = 0; finesse = vise; affiner(); print("Carte graphique : %.1f ms pour %.1f ms possibles, finesse %d" % [ms, budget, finesse])

func affiner() -> void:
	var f: Array = FINESSES[finesse]; var vp := get_viewport(); vp.scaling_3d_scale = f[0]; vp.msaa_3d = f[1]; env.glow_enabled = f[3]
	for n in get_node("Decor").get_children():
		if n is MeshInstance3D and n.name.begins_with("Eau"): ((n as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("miroir", 1.0 if f[2] else 0.0)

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
