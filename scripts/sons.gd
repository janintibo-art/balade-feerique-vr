class_name Sons extends Node3D
## Ambiances, musiques et bruitages.
var musique: AudioStreamPlayer
var musique2: AudioStreamPlayer
var boucles := {}
var bus_monde := -1
var bus_musique := -1
var filtre: AudioEffectLowPassFilter
var volume_musique := 0.8
var cache := {}
var cascades: Array = []

func _ready() -> void:
	for n in ["Monde", "Musique"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, n); AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	bus_monde = AudioServer.get_bus_index("Monde"); bus_musique = AudioServer.get_bus_index("Musique")
	filtre = AudioEffectLowPassFilter.new(); filtre.cutoff_hz = 20000.0
	if AudioServer.get_bus_effect_count(bus_monde) == 0: AudioServer.add_bus_effect(bus_monde, filtre)
	musique = AudioStreamPlayer.new(); musique.bus = &"Musique"; add_child(musique)
	for n in ["riviere", "rapide", "oiseaux", "nuit", "vent", "corde"]:
		var p := AudioStreamPlayer.new(); p.bus = &"Monde"; p.volume_db = -80.0; add_child(p); boucles[n] = p; flux(n, true)
	# tout est lu des le lancement : aller chercher un son sur le disque au premier coup de pagaie figeait l'image
	flux("cascade", true)
	for n in ["plouf", "choc", "clic", "valider", "note", "envol", "fin", "pagaie1", "pagaie2", "pagaie3"]: flux(n)

func flux(nom: String, en_boucle := false) -> AudioStreamWAV:
	if cache.has(nom): return cache[nom]
	var s: AudioStreamWAV = load("res://assets/sons/%s.wav" % nom)
	if en_boucle:
		s = s.duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = int(s.get_length() * s.mix_rate)
	cache[nom] = s
	return s

func ambiance(cle: String) -> void:
	var extreme := cle.ends_with("_x")
	musique.stream = flux("musique_" + cle, true); musique.volume_db = -30.0; musique.play()
	create_tween().tween_property(musique, "volume_db", linear_to_db(maxf(volume_musique, 0.001)) - 7.0, 4.0)
	regler("riviere", 0.42); regler("oiseaux", 0.0 if cle == "canoe" or extreme else 0.30); regler("nuit", 0.42 if cle == "canoe" else 0.0)
	regler("vent", 0.12 if cle == "rafting" or extreme else 0.05); regler("rapide", 0.0); regler("corde", 0.0)

func regler(nom: String, v: float) -> void:
	var p: AudioStreamPlayer = boucles[nom]
	if v > 0.003:
		if not p.playing: p.stream = flux(nom, true); p.play(randf() * 4.0)
		p.volume_db = linear_to_db(v)
	elif p.playing: p.stop()

func brancher_cascades(points: Array) -> void:
	for c in cascades: c.queue_free()
	cascades.clear()
	for q in points:
		var p := AudioStreamPlayer3D.new(); p.bus = &"Monde"; p.stream = flux("cascade", true); p.unit_size = 7.0; p.max_distance = 60.0; p.volume_db = -5.0; p.position = q
		add_child(p); p.play(randf() * 5.0); cascades.append(p)

func jouer(nom: String, ou: Variant = null, vol := 1.0, hauteur := 1.0) -> void:
	if ou == null:
		var p := AudioStreamPlayer.new(); p.stream = flux(nom); p.volume_db = linear_to_db(maxf(vol, 0.001)); p.pitch_scale = hauteur; p.bus = &"Monde"
		add_child(p); p.finished.connect(p.queue_free); p.play()
	else:
		var p := AudioStreamPlayer3D.new(); p.stream = flux(nom); p.volume_db = linear_to_db(maxf(vol, 0.001)); p.pitch_scale = hauteur; p.bus = &"Monde"; p.unit_size = 4.0
		add_child(p); p.global_position = ou; p.finished.connect(p.queue_free); p.play()

const GAMMES := {"kayak": [2, 4, 6, 9, 11], "canoe": [9, 12, 14, 16, 19], "rafting": [7, 9, 11, 14, 16], "canyoning": [4, 6, 8, 11, 15],
	"kayak_x": [2, 5, 7, 9, 12], "canoe_x": [4, 7, 9, 11, 14], "rafting_x": [9, 12, 14, 16, 19], "canyoning_x": [-1, 2, 4, 6, 9]}
func note(cle: String, i: int, ou: Vector3) -> void:
	var g: Array = GAMMES[cle]; var demi: int = g[i % 5] + 12 * ((i / 5) % 2) - 12
	jouer("note", ou, 0.9, pow(2.0, demi / 12.0))

func sous_eau(oui: bool, dt: float) -> void:
	filtre.cutoff_hz = lerpf(filtre.cutoff_hz, 480.0 if oui else 20000.0, 1.0 - exp(-(9.0 if oui else 3.0) * dt))
