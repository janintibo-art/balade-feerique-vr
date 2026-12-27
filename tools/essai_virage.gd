extends SceneTree
const Pilote := preload("res://tools/pilote.gd")
# Pagayer d'un seul cote avec de vrais gestes : de combien tourne le bateau par rapport a la riviere ? -- mondes...
class Faux extends Joueur:
	var o := Vector2.ZERO
	func stick(k: int) -> Vector2: return o if k == 0 else Vector2.ZERO
	func vibrer(_k: int, _a: float, _d: float) -> void: pass

func _init() -> void: call_deferred("_go")
func _go() -> void:
	for cle in OS.get_cmdline_user_args():
		if not Biomes.tous().has(cle): continue
		var b: Dictionary = Biomes.tous()[cle]; var g := Biomes.genre(cle); var R := Riviere.new(b); var j := Faux.new(); root.add_child(j)
		# endroits calmes, larges et sans rocher
		var lieux := []; var s := 30.0
		while s < R.longueur - 90.0 and lieux.size() < 5:
			var bon := true
			for q in range(0, 36, 3): if R.remous(s + q) > 0.05: bon = false
			for r in R.rochers: if absf(r.y - s - 18.0) < 28.0: bon = false
			for c in R.chutes: if c[0] > s - 5.0 and c[0] < s + 45.0: bon = false
			if bon: lieux.append(s); s += 60.0
			else: s += 7.0
		for aide: float in [0.0, 1.0]:
			var l := "%-10s aide %.0f :" % [cle, aide]
			for cote in [-1, 1, 0, -2, 2]:   # 2 = au stick, vers la droite puis vers la gauche
				var d3 := 0.0; var d5 := 0.0; var av := 0.0; var d3max := 0.0
				for s0: float in lieux:
					var bat := Embarcation.new(); root.add_child(bat); bat.preparer(g, R, s0); bat.assistance = aide; var pa := Pagayeur.new(); root.add_child(pa); pa.preparer(bat, j); bat.levier = Pagayeur.gestes_levier(bat)
					bat.vit = R.courant(bat.pos.x, s0); bat.cap = atan2(-R.dcx(s0), 1.0); var t := 0.0; var dt := 1.0 / 72.0
					while t < 5.0:
						t += dt; var h := Pilote.mains(g, bat.c, t * TAU * 0.6, cote); var hh := [Transform3D(Basis(), h[0]), Transform3D(Basis(), h[1])]
						if absi(cote) == 2: j.vr = true; j.o = Vector2(-0.45 * cote, 0.4); bat.avancer(dt, pa.actualiser(dt))
						else: bat.avancer(dt, pa._kayak(hh) if g == "kayak" else (pa._canoe(hh) if g == "canoe" else pa._raft(hh)))
						var e := rad_to_deg(wrapf(bat.cap - atan2(-R.dcx(-bat.pos.z), 1.0), -PI, PI)); av += (bat.vit - R.courant(bat.pos.x, -bat.pos.z)).dot(bat.avant()) * dt / 5.0
						if absf(t - 3.0) < dt * 0.5: d3 += e; d3max = maxf(d3max, absf(e))
					d5 += rad_to_deg(wrapf(bat.cap - atan2(-R.dcx(-bat.pos.z), 1.0), -PI, PI)); bat.free(); pa.free()
				var n := float(lieux.size()); l += "  %s %+.0f a 3 s, %+.0f a 5 s (%.1f m/s)" % [["stick droite", "gauche", "deux", "droite", "stick gauche"][cote + 2], d3 / n, d5 / n, av / n]
			print(l)
		print("   lieux ", lieux)
	quit()
