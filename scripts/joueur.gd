class_name Joueur extends XROrigin3D
## Le joueur : casque + manettes en VR, souris + clavier sur PC.
## base = pose des yeux au repos (fournie par le mode de jeu) ; decal = recentrage du casque.
var vr := false
var cam := XRCamera3D.new()
var manettes: Array[XRController3D] = []   # 0 gauche, 1 droite
var visees: Array[XRController3D] = []
var base := Transform3D.IDENTITY
var decal := Transform3D.IDENTITY
var cap := 0.0
var tangage := 0.0
var souris_libre := true
var tunnel := 0.0
var tunnel_actif := true
var fondu := 1.0
var fondu_cible := 0.0
var voile_m: ShaderMaterial
var voile: MeshInstance3D
var attente: Label3D
var _avant := {}
var _presse := {}
var recentre_a_faire := 0
var cadence := 72.0

func _ready() -> void:
	cam.near = 0.05; cam.far = 3000.0; cam.fov = 78.0
	add_child(cam); cam.current = true
	for k in 2:
		for pose_ in ["grip", "aim"]:
			var c := XRController3D.new(); c.tracker = &"left_hand" if k == 0 else &"right_hand"; c.pose = StringName(pose_)
			add_child(c)
			if pose_ == "grip": manettes.append(c)
			else: visees.append(c)
	var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 24; s.rings = 16
	voile_m = ShaderMaterial.new(); voile_m.shader = load("res://shaders/tunnel.gdshader"); voile_m.render_priority = 120
	var v := MeshInstance3D.new(); v.mesh = s; v.material_override = voile_m; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(v); voile = v
	attente = Panneau.texte("La rivière s'éveille…", 0.07, Color(1.0, 0.90, 0.78)); attente.position = Vector3(0, -0.05, -2.0); attente.no_depth_test = true; attente.render_priority = 126; attente.outline_render_priority = 125; attente.visible = false; cam.add_child(attente)

func demarrer_vr() -> bool:
	var xr := XRServer.find_interface("OpenXR")
	if xr == null or not xr.is_initialized(): return false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	get_viewport().use_xr = true
	vr = true
	recentre_a_faire = 20
	if not Monde.mobile: cadence = 90.0 # valeur courante sur PC, si le casque ne donne pas la sienne
	if Monde.mobile:
		xr.set_cpu_level(OpenXRInterface.PERF_SETTINGS_LEVEL_SUSTAINED_HIGH); xr.set_gpu_level(OpenXRInterface.PERF_SETTINGS_LEVEL_SUSTAINED_HIGH)
		if Monde.niveau == 2: get_viewport().msaa_3d = Viewport.MSAA_4X
	if xr.has_signal("pose_recentered"): xr.connect("pose_recentered", func() -> void: recentre_a_faire = 2)
	return true

## Cadence du casque (72, 90 ou 120 images par seconde), connue seulement une fois la seance commencee.
func lire_cadence() -> float:
	var xr := XRServer.find_interface("OpenXR"); var c: float = xr.display_refresh_rate if xr else 0.0
	if c > 1.0: cadence = c
	return cadence

func recentrer() -> void:
	if not vr: cap = 0.0; tangage = 0.0; return
	var b := Basis(Vector3.UP, -cam.transform.basis.get_euler().y)
	decal = Transform3D(b, -(b * cam.position))

func placer(t: Transform3D) -> void:
	base = t
	global_transform = base * (decal if vr else Transform3D.IDENTITY)
	if not vr: cam.transform = Transform3D(Basis.from_euler(Vector3(tangage, cap, 0)), Vector3.ZERO)

func _input(e: InputEvent) -> void:
	if vr: return
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		cap = wrapf(cap - e.relative.x * 0.0028, -PI, PI); tangage = clampf(tangage - e.relative.y * 0.0028, -1.4, 1.4)

func _process(dt: float) -> void:
	if recentre_a_faire > 0:
		recentre_a_faire -= 1
		if recentre_a_faire == 0: recentrer()
	fondu = move_toward(fondu, fondu_cible, dt * 2.2)
	voile_m.set_shader_parameter("fondu", smoothstep(0.0, 1.0, fondu))
	var tu := tunnel if vr and tunnel_actif else 0.0; voile_m.set_shader_parameter("tunnel", tu); voile.visible = fondu > 0.002 or tu > 0.01
	_presse.clear()
	for n in ["choisir_g", "choisir_d", "menu", "recentrer", "ax", "by"]:
		var v := _etat(n); _presse[n] = v and not _avant.get(n, false); _avant[n] = v

func _etat(n: String) -> bool:
	if vr:
		match n:
			"choisir_g": return manettes[0].get_float("trigger") > 0.6
			"choisir_d": return manettes[1].get_float("trigger") > 0.6
			"menu": return manettes[0].is_button_pressed("menu_button") or manettes[0].is_button_pressed("by_button")
			"recentrer": return manettes[1].is_button_pressed("primary_click") or manettes[0].is_button_pressed("primary_click")
			"ax": return manettes[1].is_button_pressed("ax_button")
			"by": return manettes[1].is_button_pressed("by_button")
		return false
	match n:
		"choisir_d": return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		"menu": return Input.is_physical_key_pressed(KEY_ESCAPE)
		"recentrer": return Input.is_physical_key_pressed(KEY_R)
	return false

func presse(n: String) -> bool: return _presse.get(n, false)

var ordre_auto := Vector2.ZERO
func stick(k: int) -> Vector2:
	if ordre_auto != Vector2.ZERO: return ordre_auto if k == 0 else Vector2.ZERO
	if vr:
		var v := manettes[k].get_vector2("primary")
		return v if v.length() > 0.18 else Vector2.ZERO
	if k == 0:
		var v := Vector2(float(_t(KEY_D)) - float(_t(KEY_A)), float(_t(KEY_W)) - float(_t(KEY_S)))
		v += Vector2(float(_t(KEY_RIGHT)) - float(_t(KEY_LEFT)), float(_t(KEY_UP)) - float(_t(KEY_DOWN)))
		return v.limit_length(1.0)
	return Vector2.ZERO

func _t(k: Key) -> bool: return Input.is_physical_key_pressed(k)

func grip(k: int) -> float: return manettes[k].get_float("grip") if vr else 0.0
func gachette(k: int) -> float: return manettes[k].get_float("trigger") if vr else 0.0

func main_monde(k: int) -> Transform3D: return manettes[k].global_transform

func rayon(k: int) -> Array:
	if vr:
		var t := visees[k].global_transform
		return [t.origin, -t.basis.z.normalized()]
	var m := get_viewport().get_mouse_position()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: m = get_viewport().get_visible_rect().size * 0.5
	return [cam.project_ray_origin(m), cam.project_ray_normal(m)]

func vibrer(k: int, amp: float, duree: float) -> void:
	if vr: manettes[k].trigger_haptic_pulse("haptic", 0.0, clampf(amp, 0, 1), duree, 0.0)
