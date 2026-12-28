extends SceneTree
# (cas 0 a 3 : canyon d'emeraude ; 4 a 7 : gouffre aux cristaux, en Extreme ; 8 et 9 : l'un puis l'autre, a la gachette droite seule)
# Traverse tout le canyon sans image : au clavier, puis avec de fausses manettes VR (brasse, corde main apres main ; a 90 i/s, corde au stick puis a la gachette).
class Faux extends Joueur:
	var o := Vector2.ZERO; var gr := [0.0, 0.0]; var ga := 0.0; var gd := 0.0; var mains := [Vector3(-0.2, -0.4, -0.3), Vector3(0.2, -0.4, -0.3)]
	func stick(k: int) -> Vector2: return o if k == 0 else Vector2.ZERO
	func grip(k: int) -> float: return gr[k]
	func gachette(k: int) -> float: return ga if k == 0 else gd
	func main_monde(k: int) -> Transform3D: return base * Transform3D(Basis(), mains[k])
	func vibrer(_k: int, _a: float, _d: float) -> void: pass

func _init() -> void: call_deferred("_go")
func _go() -> void:
	for n in OS.get_cmdline_user_args():
		var cas: Array = [["clavier", false, 60.0], ["clavier 25 i/s", false, 25.0], ["manettes 72 i/s", true, 72.0], ["manettes 90 i/s", true, 90.0], ["gachette droite seule", true, 72.0]][int(n) % 4 if int(n) < 8 else 4]; var monde := "canyoning" if int(n) < 4 or int(n) == 8 else "canyoning_x"
		var R := Riviere.new(Biomes.tous()[monde]); var j := Faux.new(); root.add_child(j); j.vr = cas[1]
		var c := Canyon.new(); root.add_child(c); c.preparer(R, j, 6.0); var t := 0.0; var dt: float = 1.0 / float(cas[2]); var av := -1; var journal := []; var fige := 0.0; var fige_max := 0.0; var sous := 0.0; var bas := 1e9
		while not c.arrive and t < 600.0:
			t += dt; var s := -c.oeil.z; var but := Vector3(R.cx(s + 3.0), 0, -(s + 3.0)); var d := but - c.oeil; var cap := atan2(-d.x, -d.z)
			if j.vr: j.cam.rotation.y = cap - c.cap
			else: j.cap = cap
			j.o = Vector2(0, 1); j.gr = [0.0, 0.0]; j.ga = 0.0
			if j.vr and c.nage() and c.etat == Canyon.E.MARCHE and not (c.type() in ["rappel", "tyrolienne"] and R.chutes[c.idx][0] - s < 1.5):
				# brasse : les mains partent devant et reviennent vers les hanches, sous l'eau
				j.o = Vector2.ZERO; var ph := fposmod(t / 1.3, 1.0); var z := lerpf(-0.65, 0.05, ph / 0.55) if ph < 0.55 else lerpf(0.05, -0.65, (ph - 0.55) / 0.45); var y := -0.62 if ph < 0.55 else -0.25
				var b := Basis(Vector3.UP, cap - c.cap); j.mains = [b * Vector3(-0.25, y, z), b * Vector3(0.25, y, z)]
			elif j.vr and (c.etat == Canyon.E.RAPPEL or (c.type() in ["rappel", "tyrolienne"] and c.etat == Canyon.E.MARCHE)):
				# main apres main : la main qui tient remonte pendant que l'autre redescend
				var ph := fposmod(t / 1.0, 1.0); var h := 0 if ph < 0.5 else 1; var q := fposmod(ph * 2.0, 1.0)
				if c.etat == Canyon.E.RAPPEL: j.o = Vector2.ZERO   # stick lache : seules les mains font descendre
				j.gr = [1.0, 0.0] if h == 0 else [0.0, 1.0]; j.mains[h] = Vector3(-0.08 + 0.16 * h, lerpf(-0.55, 0.05, q), -0.35); j.mains[1 - h] = Vector3(0.08 - 0.16 * h, lerpf(0.05, -0.55, q), -0.35)
				if c.etat == Canyon.E.RAPPEL and int(n) % 4 == 3: j.gr = [0.0, 0.0]; j.o = Vector2(0, c.idx % 2); j.ga = 1.0 - c.idx % 2   # sans les mains : une corde au stick, l'autre a la gachette
			if int(n) >= 8: j.o = Vector2.ZERO; j.gr = [0.0, 0.0]; j.ga = 0.0; j.gd = 1.0; j.mains = [Vector3(-0.2, -0.4, -0.3), Vector3(0.2, -0.4, -0.3)]
			var o0 := c.oeil; c.temps = t; c.actualiser(dt)
			if c.etat != av: journal.append("%s s=%.0f t=%.0f" % [["marche", "saut", "plongee", "accroche", "rappel", "glisse", "tyrolienne"][c.etat], -c.oeil.z, t]); av = c.etat
			fige = fige + dt if c.oeil.distance_to(o0) < 0.0015 else 0.0; fige_max = maxf(fige_max, fige)
			if c.sous_eau(): sous += dt
			bas = minf(bas, c.oeil.y - R.sol(c.oeil.x, -c.oeil.z))
		if R.cfg.has("tyro"): # le cable ne doit traverser ni roche ni eau
			for i in R.chutes.size():
				if not R.cfg.tyro.has(str(i)): continue
				var mini_ := 1e9; var ou := 0.0
				for k in 101: var q := Canyon.cable(R, i, k / 100.0); var h := q.y - 2.75 - maxf(R.sol(q.x, -q.z), R.eau_y(-q.z) - 1.2); if k > 3 and h < mini_: mini_ = h; ou = -q.z
				var cote := 1e9; for k in range(6, 100): var q := Canyon.cable(R, i, k / 100.0); for sg in [-1.2, 1.2]: cote = minf(cote, q.y - 1.6 - R.sol(q.x + sg, -q.z))
				print("   tyrolienne : pieds a %.1f m au moins du sol (s=%.0f), %.1f m sur les cotes" % [mini_, ou, cote])
		print("== ", monde, " ", cas[0], " : arrive=", c.arrive, " en %d min %02d s, immobile max %.1f s, sous l'eau %.1f s, oeil au plus pres du sol %.2f m" % [int(t / 60.0), int(t) % 60, fige_max, sous, bas]); print("   ", ", ".join(journal), " | fin s=%.1f" % -c.oeil.z)
		c.free(); j.free()
	quit()
