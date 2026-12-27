extends SceneTree
# Verifie sans image que chaque bateau avance, tourne et descend toute la riviere.
class FauxJoueur extends Joueur:
	var ordre := Vector2.ZERO
	func _ready() -> void: pass
	func stick(k: int) -> Vector2: return ordre if k == 0 else Vector2.ZERO

func _init() -> void: call_deferred("_go")
func _go() -> void:
	for g in OS.get_cmdline_user_args():
		if not Biomes.tous().has(g): continue
		var R := Riviere.new(Biomes.tous()[g])
		var res := []
		for essai in [Vector2.ZERO, Vector2(0, 1), Vector2(0.9, 0.3), Vector2(-0.9, 0.3), Vector2(0, -1)]:
			var b := Embarcation.new(); root.add_child(b); b.preparer(Biomes.genre(g), R, 30.0); b.assistance = 0.0 if essai.x != 0.0 else 1.0
			var j := FauxJoueur.new(); root.add_child(j); j.ordre = essai
			var p := Pagayeur.new(); root.add_child(p); p.preparer(b, j)
			var c0 := b.cap; var vm := 0.0; var im := 0.0; var n := 0
			for k in 72 * 12:
				b.avancer(1.0 / 72.0, p.actualiser(1.0 / 72.0))
				vm += (b.vit - R.courant(b.pos.x, -b.pos.z)).dot(b.avant()); n += 1
				for q in b.immersion: im = maxf(im, q)
			res.append("%s: propre %.2f m/s, s %.0f, cap %+.0f deg, immersion %.2f" % [essai, vm / n, -b.pos.z, rad_to_deg(wrapf(b.cap - c0, -PI, PI)), im])
			b.free(); p.free(); j.free()
		print("== ", g); for r in res: print("   ", r)
		# descente complete, avec et sans pagayer
		for o in [Vector2.ZERO, Vector2(0, 1)]:
			var b := Embarcation.new(); root.add_child(b); b.preparer(Biomes.genre(g), R, 6.0)
			var j := FauxJoueur.new(); root.add_child(j); j.ordre = o
			var p := Pagayeur.new(); root.add_child(p); p.preparer(b, j)
			var chocs := [0]; b.choc.connect(func(_f: float) -> void: chocs[0] += 1)
			var t := 0.0; var ymin := 0.0; var bloque := 0.0
			while not b.arrive and t < 1500.0:
				var z0 := b.pos.z
				b.avancer(1.0 / 60.0, p.actualiser(1.0 / 60.0)); t += 1.0 / 60.0
				if absf(b.pos.z - z0) < 0.002: bloque += 1.0 / 60.0
				ymin = maxf(ymin, absf(b.pos.y - R.surface(b.pos.x, b.pos.z, b.temps)))
			print("   descente ", o, " : arrive=", b.arrive, " en ", int(t / 60.0), " min ", int(t) % 60, " s, chocs ", chocs[0], ", ecart eau max %.2f m, immobile %.1f s" % [ymin, bloque])
			b.free(); p.free(); j.free()
	quit()
