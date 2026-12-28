class_name Geo extends RefCounted
## Petit assembleur de maillages.
var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array()
var c := PackedColorArray(); var i := PackedInt32Array()
var perso := PackedFloat32Array()   # quatre valeurs libres par sommet (CUSTOM0)

func p(pos: Vector3, nor: Vector3, uv: Vector2, col: Color) -> int:
	v.append(pos); n.append(nor); u.append(uv); c.append(col)
	return v.size() - 1

func tri(a: int, b: int, d: int) -> void:
	i.append(a); i.append(b); i.append(d)

func quad(a: int, b: int, d: int, e: int) -> void:
	tri(a, b, d); tri(a, d, e)

func maillage(mat: Material = null) -> ArrayMesh:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = i
	var m := ArrayMesh.new()
	if perso.size() == v.size() * 4:
		arr[Mesh.ARRAY_CUSTOM0] = perso
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	else: m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if mat: m.surface_set_material(0, mat)
	return m

func normales() -> void:
	for k in n.size(): n[k] = Vector3.ZERO
	for t in range(0, i.size(), 3):
		var f := (v[i[t + 2]] - v[i[t]]).cross(v[i[t + 1]] - v[i[t]])
		for q in 3: n[i[t + q]] += f
	for k in n.size(): n[k] = n[k].normalized()

## Tube ; repere : une direction que le trace ne suit jamais (l'axe d'un cercle, la normale d'une courbe plane).
func tube(pts: Array, rayons: Array, cotes: int, col: Color, repere := Vector3(0.31, 0.1, 0.94)) -> void:
	var prev: Array = []
	for k in pts.size():
		var dir: Vector3 = (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var a := dir.cross(repere).normalized(); var b := dir.cross(a)
		var i0 := maxi(k - 1, 0); var i1 := mini(k + 1, pts.size() - 1); var pente: float = (rayons[i1] - rayons[i0]) / maxf(pts[i1].distance_to(pts[i0]), 0.00001)
		var ring: Array = []
		for q in cotes + 1:
			var an := TAU * q / cotes
			var r := a * cos(an) + b * sin(an)
			ring.append(p(pts[k] + r * rayons[k], (r - dir * pente).normalized(), Vector2(float(q) / cotes, k), col))
		if k > 0:
			for q in cotes: quad(prev[q], ring[q], ring[q + 1], prev[q + 1])
		prev = ring

## Carte (quadrilatere) dans une case de l'atlas 2x2.
func carte(centre: Vector3, droite: Vector3, haut: Vector3, nor: Vector3, case_: Vector2, c_haut: Color, c_bas: Color) -> void:
	var o := case_ * 0.5 + Vector2(0.004, 0.004); var w := 0.492
	var a := p(centre - droite + haut, nor, o, c_haut)
	var b := p(centre + droite + haut, nor, o + Vector2(w, 0), c_haut)
	var d := p(centre + droite - haut, nor, o + Vector2(w, w), c_bas)
	var e := p(centre - droite - haut, nor, o + Vector2(0, w), c_bas)
	quad(a, b, d, e)

## Palme : une case de l'atlas couchee le long d'un trace, du pied vers la pointe.
func palme(pts: Array, cote: Vector3, nor: Vector3, case_: Vector2, pied: Color, pointe: Color) -> void:
	var o := case_ * 0.5 + Vector2(0.004, 0.004); var prev := []
	for k in pts.size():
		var u := float(k) / (pts.size() - 1); var cl := pied.lerp(pointe, u); var y := o.y + 0.492 * (1.0 - u)
		var r := [p(pts[k] - cote, nor, Vector2(o.x, y), cl), p(pts[k] + cote, nor, Vector2(o.x + 0.492, y), cl)]
		if k > 0: quad(prev[0], prev[1], r[1], r[0])
		prev = r

static func icosphere(sub: int) -> Geo:
	var g := Geo.new()
	var t := (1.0 + sqrt(5.0)) / 2.0
	for q in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		g.p(q.normalized(), q.normalized(), Vector2.ZERO, Color(0, 0, 0, 1))
	var f := [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	for _k in sub:
		var nf := []; var cache := {}
		for q in range(0, f.size(), 3):
			var m := []
			for e in 3:
				var a: int = f[q + e]; var b: int = f[q + (e + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not cache.has(key):
					var mp := (g.v[a] + g.v[b]).normalized()
					cache[key] = g.p(mp, mp, Vector2.ZERO, Color(0, 0, 0, 1))
				m.append(cache[key])
			nf.append_array([f[q], m[0], m[2], f[q + 1], m[1], m[0], f[q + 2], m[2], m[1], m[0], m[1], m[2]])
		f = nf
	for q in range(0, f.size(), 3): g.tri(f[q], f[q + 2], f[q + 1])
	return g
