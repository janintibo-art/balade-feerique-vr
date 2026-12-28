class_name Joueur extends XROrigin3D
signal casque(porte: bool)    # retire, ou couvert par un menu du systeme : porte = faux
signal recentree()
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
var recentre_a_faire := 0      # en images ou la tete est suivie
var recentre_doux := false     # vrai : ne rien changer si la tete est deja a sa place
const ETAGE_NOIR := 1 << 19   # voile et texte d'attente : ce que la camera voit encore pendant la preparation des effets
enum Veille {AUCUNE, MENU, JEU}
var veille := Veille.AUCUNE
var _depose := true            # le casque n'est pas encore sur la tete
var _calibre := false
var _tete := Vector3.ZERO      # place moyenne de la tete, par rapport a celle prevue
var _calme := 0.0
var _depuis := 0.0             # temps ecoule depuis le dernier recentrage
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
	cam.add_child(v); voile = v; v.layers |= ETAGE_NOIR
	attente = Panneau.texte("La rivière s'éveille…", 0.07, Color(1.0, 0.90, 0.78)); attente.position = Vector3(0, -0.05, -2.0); attente.no_depth_test = true; attente.render_priority = 126; attente.outline_render_priority = 125; attente.visible = false; attente.layers |= ETAGE_NOIR; cam.add_child(attente)

## Ce que le casque annonce, et qui s'en occupe (tools/casque.gd verifie que ces noms existent). user_presence_changed demande
## le reglage xr/openxr/extensions/user_presence.
const ECOUTE := {"pose_recentered": "_demande", "session_visible": "_couvert", "session_synchronized": "_retire", "session_stopping": "_retire", "session_focussed": "_remis",
	"user_presence_changed": "_presence", "instance_exiting": "_fermer", "session_loss_pending": "_fermer"}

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
	for s in ECOUTE:
		if xr.has_signal(s): xr.connect(s, Callable(self, ECOUTE[s]))
	return true

# --- le casque est souvent pose sur la table au lancement : la vue attend la tete, puis se recentre d'elle-meme
func _demande() -> void: recentre_a_faire = 2; recentre_doux = false
var couvert := false   # personne ne regarde : casque retire, ou menu du systeme par-dessus le jeu
func _couvert() -> void: couvert = true; casque.emit(false)
func _retire() -> void: _depose = true; couvert = true; casque.emit(false)
func _remis() -> void:
	couvert = false
	if _depose: _depose = false; recentre_doux = recentre_a_faire == 0; recentre_a_faire = 30
	casque.emit(true)
var _la := true
func _presence(la: bool) -> void:
	_la = la
	if la: _remis(); return
	await get_tree().create_timer(0.7).timeout   # remonter le casque sur son nez n'arrete pas la partie
	if not _la: _retire()
# ferme depuis le tableau de bord du casque, ou casque debranche : Godot previent, mais ne quitte pas de lui-meme
func _fermer() -> void: get_tree().quit()

func tete_suivie() -> bool:
	var t := XRServer.get_tracker(&"head") as XRPositionalTracker; var p: XRPose = t.get_pose(&"default") if t else null
	return p != null and p.has_tracking_data

func _veiller(dt: float) -> void:
	if not tete_suivie(): return
	var p := decal * cam.position; _depuis += dt
	_tete = _tete.lerp(p, 1.0 - exp(-dt / 0.5)); _calme = _calme + dt if p.distance_to(_tete) < 0.12 else 0.0
	if recentre_a_faire > 0:
		if recentre_a_faire > 1 or not recentre_doux or _calme > 0.4: recentre_a_faire -= 1   # le temps d'ajuster le casque
		if recentre_a_faire == 0:
			if recentre_doux and Vector2(p.x, p.z).length() < 0.25 and absf(p.y) < 0.20 and absf((decal.basis * cam.transform.basis).get_euler().y) < 0.6: recentree.emit()   # la vue est bonne : seul le panneau de pause revient devant
			else: recentrer()
		return
	# la tete s'est installee ailleurs (casque mis apres le lancement, joueur qui s'assoit) : la vue l'y rejoint
	var loin := Vector2(_tete.x, _tete.z).length(); var haut := absf(_tete.y)
	if veille == Veille.MENU and _calme > 0.8 and (loin > 0.50 or haut > 0.28): recentrer()
	elif veille == Veille.JEU:
		var debut := _depuis < 25.0   # on s'installe ; ensuite, se pencher vers l'eau ne deplace plus rien
		if _calme > (0.8 if debut else 4.0) and (loin > (0.45 if debut else 1.1) or haut > (0.25 if debut else 0.60)): decal.origin -= _tete; _tete = Vector3.ZERO; _calme = 0.0; fondu = 1.0

## Cadence du casque (72, 90 ou 120 images par seconde), connue seulement une fois la seance commencee.
func lire_cadence() -> float:
	var xr := XRServer.find_interface("OpenXR"); var c: float = xr.display_refresh_rate if xr else 0.0
	if c > 1.0: cadence = c
	return cadence

## garder_cap : au changement de parcours, l'avant reste celui du siege, meme si l'on regarde une carte sur le cote.
func recentrer(garder_cap := false) -> void:
	if not vr: cap = 0.0; tangage = 0.0
	elif not tete_suivie(): recentre_a_faire = 2; recentre_doux = false; return   # la tete n'est pas encore connue
	else:
		var b := Basis(Vector3.UP, -cam.transform.basis.get_euler().y)
		if garder_cap and _calibre and absf(wrapf(b.get_euler().y - decal.basis.get_euler().y, -PI, PI)) < 1.05: b = decal.basis
		_calibre = true; fondu = 1.0; decal = Transform3D(b, -(b * cam.position)); _tete = Vector3.ZERO; _calme = 0.0; _depuis = 0.0; recentre_a_faire = 0
	placer(base); recentree.emit()

func placer(t: Transform3D) -> void:
	base = t
	global_transform = base * (decal if vr else Transform3D.IDENTITY)
	if not vr: cam.transform = Transform3D(Basis.from_euler(Vector3(tangage, cap, 0)), Vector3.ZERO)

var _clique := false   # un clic plus court qu'une image (pave tactile, PC lent) echappe a is_mouse_button_pressed
func _input(e: InputEvent) -> void:
	if vr: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: _clique = true
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		cap = wrapf(cap - e.relative.x * 0.0028, -PI, PI); tangage = clampf(tangage - e.relative.y * 0.0028, -1.4, 1.4)

var _clic := 0.0   # depuis quand le stick droit est enfonce : un appui involontaire ne doit pas faire tourner la vue
func _process(dt: float) -> void:
	if vr: _veiller(dt); _clic = _clic + dt if manettes[1].is_button_pressed("primary_click") else 0.0
	else: var q := get_viewport().get_visible_rect().size; cam.fov = clampf(rad_to_deg(2.0 * atan(1.28 * q.y / maxf(q.x, 1.0))), 78.0, 115.0)   # fenetre etroite : la vue s'elargit, et les quatre cartes du menu restent a l'ecran
	fondu = move_toward(fondu, fondu_cible, dt * 2.2)
	voile_m.set_shader_parameter("fondu", smoothstep(0.0, 1.0, fondu))
	var tu := tunnel if vr and tunnel_actif else 0.0; voile_m.set_shader_parameter("tunnel", tu); voile.visible = fondu > 0.002 or tu > 0.01
	_presse.clear()
	for n in ["choisir_g", "choisir_d", "menu", "recentrer", "ax", "by"]:
		var v := _etat(n); _presse[n] = v and not _avant.get(n, false); _avant[n] = v
	_clique = false

func _etat(n: String) -> bool:
	if vr:
		match n:
			"choisir_g": return manettes[0].get_float("trigger") > 0.6
			"choisir_d": return manettes[1].get_float("trigger") > 0.6
			"menu": return manettes[0].is_button_pressed("menu_button") or manettes[0].is_button_pressed("by_button")
			"recentrer": return _clic > 0.6
			"ax": return manettes[1].is_button_pressed("ax_button")
			"by": return manettes[1].is_button_pressed("by_button")
		return false
	match n:
		"choisir_d": return _clique or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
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

## Conduite facile : gachette droite pour avancer et accelerer, gauche pour freiner (Maj et Espace au clavier). Un doigt pose sans appuyer ne compte pas.
func gaz() -> float: return _appui(gachette(1)) if vr else float(_t(KEY_SHIFT))
func frein() -> float: return _appui(gachette(0)) if vr else float(_t(KEY_SPACE))
static func _appui(v: float) -> float: return clampf((v - 0.15) / 0.75, 0.0, 1.0)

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
