extends SceneTree
# L'eau de la physique (Riviere.surface) est-elle bien celle que dessinent eau.gdshader et eau_q.gdshader ? Sinon, l'eau ou le fond entre dans le bateau.
# essai essai_eau <mondes>
const HAUT := 0.06   # ecart tolere, en metres, pour 99 points sur 100 ; a pied, la vague ne sert qu'a bercer le nageur
func _init() -> void:
	var mal := 0
	for cle in OS.get_cmdline_user_args():
		var b: Dictionary = Biomes.tous()[cle]; var R := Riviere.new(b); var d: Node = (load("res://mondes/%s.scn" % cle) as PackedScene).instantiate(); var houle := R.houle
		var ec := []; var pire := [0.0, 0.0, 0.0]; var h := RandomNumberGenerator.new(); h.seed = 7; var dw: float = Embarcation.REGL[Biomes.genre(cle)].dw if Embarcation.REGL.has(Biomes.genre(cle)) else 0.0
		for n in d.get_children():
			if not n.name.begins_with("Eau") or not n is MeshInstance3D: continue
			var a: Array = (n as MeshInstance3D).mesh.surface_get_arrays(0); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var C: PackedColorArray = a[Mesh.ARRAY_COLOR]; var nc := 12; var nl := V.size() / nc; var o: Vector3 = n.position
			for t: float in [0.0, 1.7, 3.9]:
				var Y := PackedFloat32Array(); Y.resize(V.size())
				for i in V.size():
					var p := V[i] + o; var c := C[i]; var am := 0.03 + houle * c.g * (1.0 - c.b); var on := sin(-p.z * 0.9 - t * 2.6 + p.x * 0.35) + 0.6 * sin(-p.z * 0.47 + p.x * 0.8 - t * 1.7)
					Y[i] = p.y + maxf(am * on * smoothstep(0.0, 0.25, c.r), -maxf(c.r * 2.2 - 0.10, 0.0)) + 0.15 * sin(p.x * 1.9 + 2.0 * sin(p.x * 0.7)) * c.b * (1.0 - c.g)
				for j in nl - 1:
					var s0 := -(V[j * nc].z + o.z); var s1 := -(V[(j + 1) * nc].z + o.z)
					if s1 < 4.0 or s0 > R.longueur - 12.0: continue
					var f := h.randf(); var s := lerpf(s0, s1, f); var w := R.demi_largeur(s); var k := sqrt(1.0 + pow(R.dcx(s), 2.0)); var u := h.randf_range(-1.0, 1.0) * (w - dw * 0.5 - 0.45) / w; var x := R.cx(s) + u * w * k
					var i := 0
					while i < nc - 2 and lerpf(V[j * nc + i + 1].x, V[(j + 1) * nc + i + 1].x, f) + o.x < x: i += 1
					var xa := lerpf(V[j * nc + i].x, V[(j + 1) * nc + i].x, f) + o.x; var xb := lerpf(V[j * nc + i + 1].x, V[(j + 1) * nc + i + 1].x, f) + o.x; var g := clampf((x - xa) / (xb - xa), 0.0, 1.0)
					var y := lerpf(lerpf(Y[j * nc + i], Y[(j + 1) * nc + i], f), lerpf(Y[j * nc + i + 1], Y[(j + 1) * nc + i + 1], f), g); var e := absf(R.surface(x, -s, t) - y); ec.append(e)
					if e > pire[0]: pire = [e, s, u]
		d.free(); ec.sort(); var c99: float = ec[int(ec.size() * 0.99)]; if c99 > (HAUT if dw > 0.0 else 0.12): mal += 1
		print("  %-12s %5d points, ecart median %.3f m, 99 sur 100 sous %.3f m, pire %.2f m a %.0f m (travers %.2f)" % [cle, ec.size(), ec[ec.size() / 2], c99, pire[0], pire[1], pire[2]])
	print("== eau : ", "TOUT BON" if mal == 0 else "%d MONDE(S) OU LE BATEAU NE SUIT PAS L'EAU" % mal); quit(0 if mal == 0 else 1)
