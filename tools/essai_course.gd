extends SceneTree
const Pilote := preload("res://tools/pilote.gd")
# Course complete sans image : un pilote automatique vise les portes. Dit combien sont atteignables,
# les temps, les vols dans les chutes et l'ecart entre le regard et le centre des portes.
class Faux extends Joueur:
	var o := Vector2.ZERO; var gr := [0.0, 0.0]
	func stick(k: int) -> Vector2: return o if k == 0 else Vector2.ZERO
	func grip(k: int) -> float: return gr[k]
	func gachette(_k: int) -> float: return 0.0
	func vibrer(_k: int, _a: float, _d: float) -> void: pass

func _init() -> void: call_deferred("_go")
func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.count(":") != 2: print("argument attendu : monde:retard:appui, par exemple kayak_x:0.25:1.0"); continue
		var q := a.split(":"); var cle := q[0]; var retard := float(q[1]); var appui := float(q[2])   # monde : retard de reaction (s) : force du stick
		var b: Dictionary = Biomes.tous()[cle]; var g := Biomes.genre(cle); var R := Riviere.new(b); var j := Faux.new(); root.add_child(j)
		var co := Course.new(); root.add_child(co); co.preparer(R, g, Color.WHITE)
		var bat: Embarcation; var pa: Pagayeur; var ca: Canyon; var vols := []; var ecarts := []; var chocs := [0]; 
		if g == "canyoning": ca = Canyon.new(); root.add_child(ca); ca.preparer(R, j, 6.0)
		else:
			bat = Embarcation.new(); root.add_child(bat); bat.preparer(g, R, 6.0); pa = Pagayeur.new(); root.add_child(pa); pa.preparer(bat, j); bat.tenu = true
			bat.choc.connect(func(_f: float) -> void: chocs[0] += 1)
			bat.retombee.connect(func(f: float, ou: Vector3) -> void: vols.append("s=%.0f vol %.2f s, force %.2f" % [-ou.z, bat.t_air, f]))
		var oeil := [Vector3.ZERO]
		co.compte.connect(func(n: int) -> void: if n == 0 and bat: bat.tenu = false)
		co.porte.connect(func(ok: bool, _n: int, _t: int, ou: Vector3) -> void:
			var i := co.suivante - 1; var d: Vector3 = oeil[0] - ou
			ecarts.append("%s%.0f(%+.1f,%+.1f)" % ["" if ok else "X", co.portes[i].s, R.ecart((oeil[0] as Vector3).x, co.portes[i].s) - co.portes[i].e, d.y] + (" v=%.1f" % bat.vit.length() if bat and absf(co.portes[i].e) < 0.01 else ""))
			if ok and bat: bat.pousser(1.1))
		var lent := 0.0; var pire := 0.0; var ou_lent := 0.0
		var dt := 1.0 / 72.0; var t := 0.0; var file := []; var vmax := 0.0; var creux := 0.0; var fini := false
		while not fini and t < 700.0:
			t += dt; var p: Vector3 = bat.pos if bat else ca.oeil; oeil[0] = bat.yeux().origin if bat else ca.oeil; var s := -p.z
			var ordre: Vector2 = Pilote.bateau(bat, co, appui) if bat else Pilote.canyon(ca, co, j, appui)
			file.append(ordre); if file.size() > int(retard / dt): j.o = file.pop_front()
			var retenu := co.actualiser(dt, p)
			if bat:
				bat.avancer(dt, pa.actualiser(dt)); fini = bat.arrive; vmax = maxf(vmax, bat.vit.length()); creux = maxf(creux, bat._eau_avant - bat.pos.y); lent = lent + dt if bat.vit.length() < 1.2 and co.parti and not fini else 0.0
				if lent > pire: pire = lent; ou_lent = s
			else:
				ca.temps = t
				if retenu: ca.patienter(dt)
				else: ca.actualiser(dt)
				fini = ca.arrive; vmax = maxf(vmax, ca.allure())
		var bout := -bat.pos.z if bat else 0.0; var t2 := 0.0
		if bat:
			while t2 < 12.0: t2 += dt; bat.avancer(dt, pa.actualiser(dt))
		print("== ", a, " : fini=", fini, ", chrono ", Course.temps(co.chrono), ", portes ", co.passees, "/", co.portes.size(), ", total ", Course.temps(co.total()), ", chocs ", chocs[0], ", vitesse max %.1f m/s" % vmax, (", creux %.2f m, glisse encore %.1f m, vitesse finale %.2f" % [creux, -bat.pos.z - bout, bat.vit.length()]) if bat else "")
		if not vols.is_empty(): print("   vols : %d, dont " % vols.size(), " | ".join(vols.filter(func(v: String) -> bool: return float(v.get_slice("vol ", 1)) > 0.55)))
		if bat: print("   plus long passage au ralenti (moins de 1,2 m/s) : %.1f s vers s=%.0f" % [pire, ou_lent])
		print("   portes (ecart cote, hauteur) : ", " ".join(ecarts))
		for n in [bat, pa, ca, co, j]: if n: n.free()
	quit()
