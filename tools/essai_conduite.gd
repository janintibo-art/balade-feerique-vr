extends SceneTree
# Conduite facile, sans image : gachettes et stick dans les six rivieres. Avancer, freiner, repartir, tourner, vrais gestes, descente entiere.
const Pilote := preload("res://tools/pilote.gd")
class Faux extends Joueur:
	var o := Vector2.ZERO; var g := [0.0, 0.0]; var h := [Transform3D.IDENTITY, Transform3D.IDENTITY]
	func _ready() -> void: pass
	func _process(_dt: float) -> void: pass
	func stick(k: int) -> Vector2: return o if k == 0 else Vector2.ZERO
	func gachette(k: int) -> float: return g[k]
	func main_monde(k: int) -> Transform3D: return h[k]
const DT := 1.0 / 72.0
var rates := 0
var j: Faux; var b: Embarcation; var p: Pagayeur; var R: Riviere
func _init() -> void: call_deferred("_go")
func verif(quoi: String, ok: bool) -> void:
	rates += int(not ok); print("   ", "ok   " if ok else "ECHEC", "  ", quoi)
func neuf(cle: String, s: float, facile := true) -> void:
	for n in [p, b, j]: if n: n.free()
	j = Faux.new(); j.vr = true; root.add_child(j); b = Embarcation.new(); root.add_child(b); b.preparer(Biomes.genre(cle), R, s); p = Pagayeur.new(); root.add_child(p); p.preparer(b, j); p.facile = facile
## Rend [vitesse en plus du courant, vitesse par rapport a la rive, plus forte acceleration], moyennes sur les 2,5 dernieres secondes.
func rouler(t: float, geste := false) -> Array:
	var n := int(t / DT); var pr := 0.0; var so := 0.0; var am := 0.0; var v0 := b.vit
	for i in n:
		if not geste:   # mains posees : pales hors de l'eau
			for k in 2: j.h[k] = b.global_transform * Transform3D(Basis(), (b.c.siege as Vector3) + Vector3(0.3 * (2 * k - 1), float(b.c.oeil) - (0.70 if b.genre == "rafting" else 0.35), -0.4))
		else:
			var h := Pilote.mains(b.genre, b.c, i * DT * TAU * 0.38, 0)   # sans forcer : lent, et a peine dans l'eau
			for k in 2: j.h[k] = b.global_transform * Transform3D(Basis(), h[k] + Vector3(0, 0.08 if b.genre != "rafting" else -0.03, 0))
		b.avancer(DT, p.actualiser(DT))
		if i >= n - 180: pr += (b.vit - R.courant(b.pos.x, -b.pos.z)).dot(b.avant()) / 180.0; so += b.vit.length() / 180.0
		if i % 18 == 17: am = maxf(am, (b.vit - v0).length() / 0.25); v0 = b.vit
	return [pr, so, am]
func _go() -> void:
	for cle in OS.get_cmdline_user_args():
		R = Riviere.new(Biomes.tous()[cle]); var ex: bool = R.cfg.get("extreme", false); print("== ", cle)
		var s := 30.0; while R.remous(s) > 0.02 or R.remous(s + 25.0) > 0.02: s += 5.0   # eau calme
		neuf(cle, s); var rien := rouler(4.0)
		neuf(cle, s); j.g = [0.0, 1.0]; var plein := rouler(4.0)
		neuf(cle, s); j.g = [0.0, 0.5]; var demi := rouler(4.0)
		print("      sans rien %.2f, a moitie %.2f, a fond %.2f m/s en plus du courant ; acceleration %.1f m/s2" % [rien[0], demi[0], plein[0], plein[2]])
		verif("la gachette fait avancer, et doser change l'allure", plein[0] > 1.4 and demi[0] > rien[0] + 0.4 and plein[0] > demi[0] + 0.3)
		neuf(cle, s); j.g = [0.0, 1.0]; rouler(2.0); var v0 := b.vit.length(); j.g = [1.0, 0.0]; var fr := rouler(4.0); print("      frein : de %.2f a %.2f m/s, %.1f m/s2" % [v0, fr[1], fr[2]])
		verif("la gachette gauche freine", fr[1] < (0.8 if not ex else v0 * 0.6))
		j.g = [0.0, 1.0]; verif("et le bateau repart", rouler(3.0)[1] > 1.5)
		for sg: float in [-1.0, 1.0]:
			neuf(cle, s); j.g = [0.0, 1.0]; j.o = Vector2(sg, 0.0); var c0 := b.cap; var t := 0.0; var vi := 0.0
			for i in 6: rouler(0.5); vi = maxf(vi, -sg * wrapf(b.cap - c0, -PI, PI))
			verif("tourne %s : %.0f degres en 3 s" % ["a droite" if sg > 0 else "a gauche", rad_to_deg(vi)], vi > 0.25)
		neuf(cle, s, false); var dur := rouler(5.0, true); neuf(cle, s, true); var doux := rouler(5.0, true); print("      vrais gestes : %.2f m/s avant, %.2f en conduite facile" % [dur[0], doux[0]]); verif("les coups de pagaie portent mieux", doux[0] > 0.5 and (doux[0] > dur[0] + 0.3 or doux[0] > 1.4))
		# toute la riviere a fond, a la gachette et au stick ; le pilote ne donne que la direction
		neuf(cle, 6.0); var co: Course = null
		if ex: co = Course.new(); root.add_child(co); co.preparer(R, b.genre, Color.WHITE); co.attente = 0.0; co.porte.connect(func(ok: bool, _n: int, _t: int, _o: Vector3) -> void: if ok: b.pousser(1.1))
		var chocs := [0]; b.choc.connect(func(_f: float) -> void: chocs[0] += 1); var t := 0.0
		while not b.arrive and t < 700.0: t += DT; j.g[1] = 1.0; j.o = Vector2(Pilote.bateau(b, co).x, 0.0); b.avancer(DT, p.actualiser(DT)); if co: co.actualiser(DT, b.pos)
		verif("riviere descendue en %s, %d chocs%s" % [Course.temps(t), chocs[0], ", portes %d/%d, total %s, medailles %s" % [co.passees, co.portes.size(), Course.temps(co.total()), R.cfg.get("medailles")] if co else ""], b.arrive)
		if co: co.free()
	print("== TOUT BON" if rates == 0 else "== %d ECHEC(S)" % rates); quit()
