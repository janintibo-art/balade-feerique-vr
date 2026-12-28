class_name Riviere extends RefCounted
## Description mathematique d'une riviere : la meme fonction sert au decor cuit et a la physique.
## s = distance vers l'aval ; le monde avance vers -Z, donc z = -s.
var cfg: Dictionary
var longueur := 1000.0
var na := FastNoiseLite.new()
var nb := FastNoiseLite.new()
var nf := FastNoiseLite.new()
var phases: Array = [0.0, 0.0]
var chutes: Array = []    # [s, hauteur, longueur]
var rapides: Array = []   # [s0, s1, force]
var gorges: Array = []    # [s0, s1, force]
var lacs: Array = []      # [s, rayon, ajout de largeur]
var pente := 0.004
var rochers: Array = []   # Vector3(x, s, rayon)
var tunnels: Array = []   # [s0, s1, hauteur]
var houle := 0.34         # hauteur des vagues dans les rapides
var pente_rapide := 0.030
var navigable := true     # les bateaux descendent les chutes

func _init(c: Dictionary) -> void:
	cfg = c
	longueur = c.longueur
	phases = c.phases
	chutes = c.get("chutes", [])
	rapides = c.get("rapides", [])
	gorges = c.get("gorges", [])
	lacs = c.get("lacs", [])
	pente = c.get("pente", 0.004); houle = c.get("houle", 0.34); pente_rapide = c.get("pente_rapide", 0.030); tunnels = c.get("tunnels", []); navigable = not c.has("gue")
	na.seed = c.graine; na.frequency = 0.0085; na.fractal_octaves = 4
	nb.seed = c.graine + 5; nb.frequency = 0.075; nb.fractal_octaves = 3
	nf.seed = c.graine + 9; nf.frequency = 0.05; nf.fractal_octaves = 2
	for r in c.get("rochers", []):
		rochers.append(Vector3(cx(r[0]) + r[1], r[0], r[2]))

func cx(s: float) -> float:
	var k := smoothstep(20.0, 160.0, s)
	var m: float = cfg.get("meandre", 1.0)
	return k * m * (44.0 * sin(s / 98.0 + phases[0]) + 13.0 * sin(s / 43.0 + phases[1])) - k * m * (44.0 * sin(20.0 / 98.0 + phases[0]) + 13.0 * sin(20.0 / 43.0 + phases[1]))

func dcx(s: float) -> float:
	return (cx(s + 0.5) - cx(s - 0.5))

func tangente(s: float) -> Vector3:
	return Vector3(dcx(s), 0, -1).normalized()

func bosse(s: float, a: float, b: float, bord := 22.0) -> float:
	return smoothstep(a - bord, a + bord, s) * (1.0 - smoothstep(b - bord, b + bord, s))

func gorge(s: float) -> float:
	var g := 0.0
	for q in gorges: g = maxf(g, bosse(s, q[0], q[1]) * q[2])
	return g

func remous(s: float) -> float:
	var g := 0.0
	for q in rapides: g = maxf(g, bosse(s, q[0], q[1], 7.0) * q[2])
	if navigable and not chutes.is_empty(): g = maxf(g, bouillon(s) * 0.95)
	return g

## Eau blanche au pied des chutes.
func bouillon(s: float) -> float:
	var g := 0.0
	for c in chutes: g = maxf(g, smoothstep(c[0] - 2.0, c[0] + c[2], s) * (1.0 - smoothstep(c[0] + c[2] + 1.0, c[0] + c[2] + 9.0, s)))
	return g

func tunnel(s: float) -> float:
	var g := 0.0
	for q in tunnels: g = maxf(g, bosse(s, q[0] + 5.0, q[1] - 5.0, 6.0))
	return g

func demi_largeur(s: float) -> float:
	var w: float = cfg.largeur * (1.0 + 0.22 * sin(s / 31.0 + phases[1] * 2.0))
	w *= 1.0 - 0.28 * gorge(s)
	for l in lacs:
		w += l[2] * exp(-pow((s - l[0]) / l[1], 2.0))
	return w

## Profondeur du lit : bassins profonds et passages ou l'on marche (canyoning).
func prof(s: float) -> float:
	var p: float = cfg.profondeur
	if not cfg.has("gue"): return p
	var q := 0.0
	for l in lacs: q = maxf(q, exp(-pow((s - l[0]) / (l[1] * 1.15), 2.0)))
	# on a pied juste avant chaque chute : on arrive au bord debout
	for c in chutes: q *= 1.0 - smoothstep(c[0] - 15.0, c[0] - 8.0, s) * (1.0 - smoothstep(c[0] - 0.4, c[0] + 0.6, s))
	return lerpf(cfg.gue, p, smoothstep(0.25, 0.75, q))

func eau_y(s: float) -> float:
	var y := -pente * s
	for c in chutes:
		y -= c[1] * smoothstep(c[0], c[0] + c[2], s)
	for r in rapides:
		y -= r[2] * pente_rapide * clampf(s - r[0], 0.0, r[1] - r[0])
	return y

func eau_moy(s: float) -> float:
	return (eau_y(s - 40.0) + eau_y(s - 15.0) + eau_y(s) + eau_y(s + 15.0) + eau_y(s + 40.0)) / 5.0

func vitesse(s: float) -> float:
	var l: float = cfg.largeur
	var v: float = cfg.courant * clampf(l / demi_largeur(s), 0.55, 1.5) * (1.0 + 1.1 * remous(s))
	if navigable:
		for c in chutes: if c[2] >= 6.0: v += 4.0 * bosse(s, c[0] + 5.0, c[0] + c[2], 5.0)
	return minf(v, cfg.get("vitesse_max", 10.0))

func courant(x: float, s: float) -> Vector3:
	var d := absf(x - cx(s)) / demi_largeur(s)
	return tangente(s) * vitesse(s) * maxf(0.30, 1.0 - 0.6 * d * d)

func ecart(x: float, s: float) -> float:
	var t := dcx(s)
	return (x - cx(s)) / sqrt(1.0 + t * t)

func sol(x: float, s: float) -> float:
	var d := absf(ecart(x, s))
	var w := demi_largeur(s)
	var e := eau_y(s)
	if d < w:
		var q := d / w
		return e - prof(s) * (1.0 - q * q) - 0.02
	var t := d - w
	var base := lerpf(e, eau_moy(s), smoothstep(6.0, 40.0, t))
	var a := na.get_noise_2d(x, s)
	var b := nb.get_noise_2d(x, s)
	var g := gorge(s)
	var h := base + 0.30 * minf(t, 3.0) + 0.085 * maxf(t - 3.0, 0.0) + a * 3.0 * smoothstep(5.0, 30.0, t) + b * 0.7 * smoothstep(0.5, 7.0, t)
	var cr := 1.0 - absf(na.get_noise_2d(x * 0.8 + 400.0, s * 0.8))
	h += cfg.relief * pow(smoothstep(22.0, 210.0, t), 1.35) * (0.45 + 0.75 * cr * cr)
	if g > 0.001:
		var j := t + nf.get_noise_2d(x, s) * 3.6 - (4.6 * tunnel(s) if not tunnels.is_empty() else 0.0)
		var gh: float = cfg.falaise * (0.85 + 0.45 * na.get_noise_2d(s * 1.7, 77.0 + signf(x - cx(s)) * 50.0))
		h += g * gh * (0.42 * smoothstep(1.2, 5.5, j) + 0.28 * smoothstep(9.0, 13.0, j + a * 6.0) + 0.30 * smoothstep(19.0, 26.0, j + a * 9.0))
	return h

var _rives := {}
## Hauteur du sol au bord exact de la riviere, au-dessus de l'eau, d'un cote (1 = droite) : relevee tous les metres, une seule fois.
func rive(s: float, cote: float) -> float:
	var i := floori(s); var h := [0.0, 0.0]; cote = 1.0 if cote > 0.0 else -1.0   # pile sur l'axe, le cote vaut zero
	for k in 2:
		var cle := (i + k) * 2 + int(cote > 0.0)
		if not _rives.has(cle):
			var q := float(i + k); _rives[cle] = sol(cx(q) + cote * demi_largeur(q) * 1.0001 * sqrt(1.0 + pow(dcx(q), 2.0)), q) - eau_y(q)
		h[k] = _rives[cle]
	return lerpf(h[0], h[1], s - i)

## A quelle distance de l'axe le sol dessine passe « haut » metres au-dessus de l'eau. Il monte tout droit du lit, aux trois quarts de la largeur, jusqu'a la rive :
## au pied d'une falaise, la roche s'avance ainsi de un ou deux metres dans la riviere.
func pied(s: float, cote: float, haut: float) -> float:
	var w := demi_largeur(s); var p := 0.4375 * prof(s) + 0.02; var h := rive(s, cote)
	return w * (0.75 + 0.25 * (p + haut) / (p + h)) if h > haut else w + 3.0

## Colonnes de la nappe d'eau dessinee, d'une rive a l'autre ; entre deux colonnes, elle est tendue tout droit.
const COLONNES := [-1.12, -0.98, -0.85, -0.65, -0.4, -0.13, 0.13, 0.4, 0.65, 0.85, 0.98, 1.12]

## La vague telle que la dessinent eau.gdshader et eau_q.gdshader avec les teintes posees par Fabrique.eau : le bateau flotte sur l'eau que l'on voit.
## Toute retouche de l'une se reporte sur les autres ; tools/essai_eau.gd compare.
func vague(x: float, z: float, t: float) -> float:
	var s := -z; var c := cx(s); var w := demi_largeur(s) * sqrt(1.0 + pow(dcx(s), 2.0)); var u := (x - c) / w; var i := 0
	while i < COLONNES.size() - 2 and COLONNES[i + 1] < u: i += 1
	var ch := 0.0; var bord := 0.0; var re := remous(s); var p := prof(s)
	for q in chutes:
		if s < q[0] - 6.5 or s > q[0] + q[2] + 0.3: continue
		ch = (1.0 if q[2] < 6.0 else 0.35) * clampf((s - q[0]) / 0.4 + 1.5, 0.0, 1.0) * clampf((q[0] + q[2] - s) / 0.4 + 0.75, 0.0, 1.0)
		bord = 0.80 * smoothstep(q[0] - 6.5, q[0] - 0.8, s) * (1.0 - smoothstep(q[0], q[0] + 0.5, s))
	if not navigable: re = maxf(re, bouillon(s) * 0.95)
	var a := 0.03 + houle * re * (1.0 - ch); var h := 0.0; var f := clampf((u - COLONNES[i]) / (COLONNES[i + 1] - COLONNES[i]), 0.0, 1.0)
	for k in 2:
		var v: float = COLONNES[i + k]; var va := minf(absf(v), 1.0); var xk := c + v * w
		var r := maxf((p * (1.0 - va * va) + 0.02) / 2.2 if va < 1.0 else 0.0, bord * (1.0 - pow(va, 5.0)))
		if ch > 0.0: r = maxf(r, 0.6 * (1.0 - smoothstep(0.7, 1.05, absf(v))))
		var o := sin(s * 0.9 - t * 2.6 + xk * 0.35) + 0.6 * sin(s * 0.47 + xk * 0.8 - t * 1.7); r = minf(r, 1.0)
		h += (f if k else 1.0 - f) * (maxf(a * o * smoothstep(0.0, 0.25, r), -maxf(r * 2.2 - 0.10, 0.0)) + 0.15 * sin(xk * 1.9 + 2.0 * sin(xk * 0.7)) * ch * (1.0 - re))
	return h

func surface(x: float, z: float, t: float) -> float:
	return eau_y(-z) + vague(x, z, t)
