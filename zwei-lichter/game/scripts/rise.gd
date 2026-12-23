class_name Rise
# character growth: named heroes, ascension stages, ability levels, constellations, and the light that shows them
# hero: name, title, style, cut, element, favourite weapon, look, passive stats, text
const HEROES := {
	"ilvy": ["Ilvy", "Das Morgenlicht", "stern", 0, "frost", "schwert", {"hair": 0, "hc": "#f0dcc0", "ec": "#d8a040", "eyes": 0, "body": 0, "sc": "#fff1e8", "scan": "ilvy"}, {"hp": .08, "crit": .04}, "+8 % Leben und +4 % Krit-Chance"],
	"liora": ["Liora", "Die Gärtnerin der Lüfte", "bluete", 0, "wurzel", "bogen", {"hair": 0, "hc": "#f2b0c0", "ec": "#4fae7a", "eyes": 0, "body": 0, "sc": "#fff1e8"}, {"leech": .012}, "Waffentreffer heilen sie ein wenig"],
	"tamo": ["Tamo", "Der Rankenläufer", "bluete", 1, "wurzel", "speer", {"hair": 1, "hc": "#a8683a", "ec": "#6ac07a", "eyes": 1, "body": 1, "sc": "#f6dcc6"}, {"hp": .15}, "+15 % Leben"],
	"eirwen": ["Eirwen", "Königin des ersten Schnees", "frost", 0, "frost", "stab", {"hair": 10, "hc": "#dfeaff", "ec": "#5aa7ff", "eyes": 1, "body": 0, "sc": "#fff1e8"}, {"skill": .15}, "+15 % Schaden mit Fähigkeiten"],
	"lenn": ["Lenn", "Hauptmann der Nordwacht", "frost", 1, "frost", "schwert", {"hair": 9, "hc": "#f2d27a", "ec": "#5aa7ff", "eyes": 2, "body": 1, "sc": "#fff1e8"}, {"def": .10}, "10 % weniger Schaden"],
	"kaya": ["Kaya", "Die Funkentänzerin", "glut", 0, "glut", "doppelklingen", {"hair": 3, "hc": "#e2543c", "ec": "#ffb040", "eyes": 2, "body": 0, "sc": "#f6dcc6"}, {"aspd": .08}, "+8 % Angriffstempo"],
	"arvid": ["Arvid", "Schmied des Berges", "glut", 1, "glut", "grossschwert", {"hair": 7, "hc": "#6a2c34", "ec": "#ff6a3a", "eyes": 2, "body": 1, "sc": "#f6dcc6"}, {"third": .25}, "+25 % Schaden mit dem letzten Hieb"],
	"mirelle": ["Mirelle", "Die Pilzhexe", "pilz", 0, "wurzel", "stab", {"hair": 5, "hc": "#8d6bd0", "ec": "#8ad06a", "eyes": 0, "body": 0, "sc": "#fff1e8"}, {"cd": .10}, "Fähigkeiten laden 10 % schneller"],
	"fenno": ["Fenno", "Der Moorwanderer", "pilz", 1, "wurzel", "hammer", {"hair": 12, "hc": "#5a8a6a", "ec": "#c07ae0", "eyes": 0, "body": 1, "sc": "#f6dcc6"}, {"thorns": .5}, "Angreifer verletzen sich an ihm"],
	"nerea": ["Nerea", "Stimme der Gezeiten", "koralle", 0, "frost", "chakram", {"hair": 8, "hc": "#7fd8d8", "ec": "#ff8a76", "eyes": 0, "body": 0, "sc": "#fff1e8"}, {"band": .30}, "+30 % Bandschaden"],
	"corvin": ["Corvin", "Kapitän der Wolkensee", "koralle", 1, "frost", "bogen", {"hair": 11, "hc": "#e8d2a0", "ec": "#38b8c0", "eyes": 1, "body": 1, "sc": "#f6dcc6"}, {"first": .30}, "+30 % gegen unverletzte Gegner"],
	"sahira": ["Sahira", "Tochter der Sonne", "duene", 0, "glut", "chakram", {"hair": 13, "hc": "#4a2f2a", "ec": "#e0a040", "eyes": 1, "body": 0, "sc": "#c9987a"}, {"ult": .20}, "Ulti lädt 20 % schneller"],
	"idris": ["Idris", "Wächter der Dünen", "duene", 1, "glut", "speer", {"hair": 14, "hc": "#3a2f3a", "ec": "#3fc0b0", "eyes": 2, "body": 1, "sc": "#a47a66"}, {"execute": .30}, "+30 % gegen fast besiegte Gegner"],
	"tessa": ["Tessa", "Der kleine Donner", "sturm", 0, "sturm", "faeuste", {"hair": 2, "hc": "#f6d95a", "ec": "#5aa7ff", "eyes": 0, "body": 0, "sc": "#fff1e8"}, {"spd": .08}, "+8 % Tempo"],
	"raik": ["Raik", "Klinge des Gewitters", "sturm", 1, "sturm", "schwert", {"hair": 7, "hc": "#3a4a80", "ec": "#ffd23f", "eyes": 2, "body": 1, "sc": "#fff1e8"}, {"crit": .06}, "+6 % Krit-Chance"],
	"ottilie": ["Ottilie", "Die Erfinderin", "uhrwerk", 0, "glut", "hammer", {"hair": 6, "hc": "#c98a4a", "ec": "#3f9a80", "eyes": 0, "body": 0, "sc": "#fff1e8"}, {"burst": .10}, "Treffer explodieren manchmal"],
	"jaro": ["Jaro", "Pilot der Zahnradflotte", "uhrwerk", 1, "sturm", "faeuste", {"hair": 9, "hc": "#c0522f", "ec": "#5ac0a0", "eyes": 1, "body": 1, "sc": "#f6dcc6"}, {"gold": .25}, "+25 % Lichtstaub"],
	"selene": ["Selene", "Die Sternenleserin", "stern", 0, "sturm", "stab", {"hair": 8, "hc": "#c8b4f4", "ec": "#a87af0", "eyes": 1, "body": 0, "sc": "#fff1e8"}, {"skill": .10, "ult": .10}, "+10 % Fähigkeiten und Ulti-Ladung"],
	"astor": ["Astor", "Hüter der Himmelskarte", "stern", 1, "frost", "sense", {"hair": 14, "hc": "#f0ecf8", "ec": "#c08aff", "eyes": 1, "body": 1, "sc": "#ecc6ac"}, {"critd": .25}, "+25 % Krit-Schaden"],
	"vesper": ["Vesper", "Die letzte Laterne", "nebel", 0, "sturm", "sense", {"hair": 15, "hc": "#4a3a70", "ec": "#ff5f7f", "eyes": 2, "body": 0, "sc": "#fff1e8"}, {"giant": .20}, "+20 % gegen Elite und Bosse"],
	"nox": ["Nox", "Der Nebelgänger", "nebel", 1, "wurzel", "doppelklingen", {"hair": 12, "hc": "#3a3560", "ec": "#ff4a6a", "eyes": 2, "body": 1, "sc": "#f6dcc6"}, {"echo": .10}, "Hiebe treffen manchmal doppelt"]}
const FREE := ["liora", "lenn", "kaya", "raik", "ilvy"]
# ascension: level needed, materials, title, what the player sees
const STAGE := [
	[4, {"kern": 1, "e0": 6, "staub": 150}, "Erwachen", "Ein Lichtsplitter begleitet dich"],
	[9, {"kern": 4, "e2": 10, "staub": 450}, "Funke", "Zwei Splitter und ein feiner Lichtreif"],
	[15, {"kern": 8, "e4": 14, "staub": 1200}, "Flamme", "Drei Splitter, dein Reif leuchtet auf"],
	[22, {"kern": 12, "e6": 18, "staub": 2800}, "Strahlen", "Erste kleine Lichtschwingen"],
	[30, {"kern": 18, "e8": 22, "staub": 6000}, "Morgenrot", "Deine Schwingen wachsen"],
	[38, {"kern": 26, "e9": 28, "staub": 12000}, "Himmelslicht", "Große Schwingen und eine Lichtkrone"]]
const STARP := [1, 1, 2, 2, 3, 3]      # price of each star
const CONST := {
	"glut": ["Der Phönix", [[.50, .92], [.50, .62], [.16, .30], [.84, .30], [.36, .10], [.64, .10]], [[0, 1], [1, 2], [1, 3], [2, 4], [3, 5]],
		[["Glutfunke", "+20 % Krit-Schaden", {"critd": .20}], ["Zweite Flamme", "Fähigkeiten laden 10 % schneller", {"cd": .10}], ["Feuerherz", "Fähigkeit +2 Stufen", {}], ["Aschewind", "+12 % Schaden", {"dmg": .12}], ["Sonnenkern", "Ulti +2 Stufen", {}], ["Wiedergeburt", "Alle 90 s stehst du sofort wieder auf", {}]]],
	"frost": ["Die Schneeeule", [[.50, .10], [.22, .30], [.78, .30], [.30, .66], [.70, .66], [.50, .92]], [[0, 1], [0, 2], [1, 3], [2, 4], [3, 5], [4, 5]],
		[["Raureif", "+15 % Leben", {"hp": .15}], ["Stiller Flug", "Fähigkeiten laden 10 % schneller", {"cd": .10}], ["Eisfeder", "Fähigkeit +2 Stufen", {}], ["Dickes Eis", "10 % weniger Schaden", {"def": .10}], ["Polarnacht", "Ulti +2 Stufen", {}], ["Ewiger Winter", "Jede Fähigkeit gibt dir einen Schild", {}]]],
	"wurzel": ["Der Hirsch", [[.50, .92], [.50, .56], [.28, .34], [.72, .34], [.12, .10], [.88, .10]], [[0, 1], [1, 2], [1, 3], [2, 4], [3, 5]],
		[["Morgentau", "+12 % Leben", {"hp": .12}], ["Zarte Triebe", "Waffentreffer heilen dich", {"leech": .012}], ["Rankenherz", "Fähigkeit +2 Stufen", {}], ["Waldgeflüster", "+30 % Bandschaden", {"band": .30}], ["Alte Eiche", "Ulti +2 Stufen", {}], ["Weltenherz", "Jede Fähigkeit heilt dich", {}]]],
	"sturm": ["Der Drache", [[.10, .22], [.32, .12], [.46, .40], [.66, .54], [.60, .82], [.90, .90]], [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5]],
		[["Knistern", "+6 % Krit-Chance", {"crit": .06}], ["Aufwind", "+8 % Angriffstempo", {"aspd": .08}], ["Blitzherz", "Fähigkeit +2 Stufen", {}], ["Donnerhall", "Fähigkeiten laden 10 % schneller", {"cd": .10}], ["Wolkenbruch", "Ulti +2 Stufen", {}], ["Auge des Drachen", "Zehn Sekunden +40 % Schaden nach der Ulti", {}]]]}
const MAXL := 10

static func skey(el: String, k: String) -> String: return "band" if k == "band" else el + "_" + k
static func stars(sv: Dictionary, el := "") -> int: return int(sv.star.get(el if el != "" else sv.el, 0))
static func base(sv: Dictionary, k: String) -> int: return int(sv.sl.get(skey(sv.el, k), 1))
static func level(sv: Dictionary, k: String) -> int: return base(sv, k) + (2 if k == "skill" and stars(sv) >= 3 or k == "ult" and stars(sv) >= 5 else 0)
static func power(sv: Dictionary, k: String) -> float: return 1.0 + .08 * (level(sv, k) - 1)
static func cap(sv: Dictionary) -> int: return mini(MAXL, 4 + int(sv.asc))
static func price(n: int) -> Dictionary: return {"staub": int(50 * pow(n, 1.7)), "e%d" % (n - 1): 3 + n}.merged({"kern": n - 4} if n >= 5 else {})
static func owned(sv: Dictionary, k: String) -> bool: return k in FREE or (HEROES[k][2] + str(HEROES[k][3])) in sv.outfits and (HEROES[k][2] != "bluete" or k == "tamo")
static func wear(sv: Dictionary, k: String) -> void:       # become this hero
	var h: Array = HEROES[k]; sv.hero = k; sv.el = h[4]; sv.look.erase("scan"); sv.look.merge(h[6], true); if h[6].has("scan"): return
	sv.look.theme = h[2]; sv.look.cut = h[3]; sv.look.erase("hc2"); var o: String = h[2] + str(h[3]); if o not in sv.outfits: sv.outfits.append(o)
static func add(S: Dictionary, d: Dictionary) -> void:
	for k in d:
		if k == "dmg": S.dmg *= 1 + d[k]
		elif k == "hp": S.hpk = S.get("hpk", 1.0) * (1 + d[k])
		elif k == "def": S.def *= 1 - d[k]
		elif k == "cd": S.cd = minf(.6, S.cd + d[k])
		else: S[k] = S.get(k, 0.0) + d[k]
static func stats(sv: Dictionary, S: Dictionary) -> void:
	add(S, {"dmg": .06 * sv.asc, "hp": .06 * sv.asc}); S.band *= power(sv, "band")
	for i in stars(sv): add(S, CONST[sv.el][3][i][2])
	S.six = stars(sv) >= 6
	if HEROES.has(sv.hero): add(S, HEROES[sv.hero][7]); if sv.weapons[sv.w].type == HEROES[sv.hero][5]: S.dmg *= 1.1
static func ready(sv: Dictionary, pay: Callable) -> bool: return int(sv.asc) < 6 and sv.lvl >= STAGE[sv.asc][0] and pay.call(STAGE[sv.asc][1])

# ---------------------------------------------------------------- the light itself: splinters, halo, wings, crown
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
	for q in [[a, ca], [b, cb], [c, cb], [a, ca], [c, cb], [d, ca]]: st.set_color(q[1]); st.add_vertex(q[0])
static func gem(st: SurfaceTool, p: Vector3, r: float, h: float) -> void:
	for i in 4:
		var a := i * PI / 2; var b := a + PI / 2; var P := p + Vector3(cos(a) * r, 0, sin(a) * r); var Q := p + Vector3(cos(b) * r, 0, sin(b) * r)
		for t in [[Vector3(0, h, 0), .95], [Vector3(0, -h * 1.5, 0), .55]]: for v in [[P, .5], [Q, .7], [p + t[0], t[1]]]: st.set_color(Color(1, 1, 1, v[1])); st.add_vertex(v[0])
static func feather(st: SurfaceTool, o: Vector3, ang: float, L: float, w: float, z: float) -> void:     # blade with a bright vane
	var d := Vector3(cos(ang), sin(ang), 0); var n := Vector3(-d.y, d.x, 0); var P := []
	for i in 9: var t := i / 8.0; P.append([o + d * L * t + n * (-.16 * L * t * t) + Vector3(0, 0, z - .10 * t * t), w * pow(sin(PI * clampf(t * .86 + .10, 0, 1)), .8)])
	for i in 8:
		var a: Array = P[i]; var b: Array = P[i + 1]; var k := 1.0 - i / 10.0
		for s in [-1, 1]: quad(st, a[0], a[0] + n * a[1] * s, b[0] + n * b[1] * s, b[0], Color(1, 1, 1, .80 * k), Color(1, 1, 1, .46 * k))
		quad(st, a[0] - n * .0025, a[0] + n * .0025, b[0] + n * .0025, b[0] - n * .0025, Color(1, 1, 1, .95), Color(1, 1, 1, .95))
static func ring(st: SurfaceTool, r: float, w: float, a: float, ticks: int) -> void:
	for i in 64: var p := i * TAU / 64; var q := p + TAU / 64; var e := Vector3(cos(p), sin(p), 0); var f := Vector3(cos(q), sin(q), 0); quad(st, e * (r - w), e * (r + w), f * (r + w), f * (r - w), Color(1, 1, 1, a), Color(1, 1, 1, a))
	for i in ticks: var p := i * TAU / ticks + PI / 2; var e := Vector3(cos(p), sin(p), 0); var n := Vector3(-e.y, e.x, 0); var L := .055 if i % 2 == 0 else .03; quad(st, e * (r - w) - n * .010, e * (r + L), e * (r + L), e * (r - w) + n * .010, Color(1, 1, 1, a * 1.3), Color(1, 1, 1, a * .5))
static func node(st: SurfaceTool, col: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var k := ShaderMaterial.new(); k.shader = load("res://shaders/light.gdshader"); k.set_shader_parameter("col", col); m.material_override = k; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
static func light(asc: int, col: Color) -> Node3D:
	var root := Node3D.new(); if asc <= 0: return root
	var tool := func() -> SurfaceTool: var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); return s
	var sp := Node3D.new(); sp.name = "splinter"; root.add_child(sp)
	for i in mini(asc, 6): var st: SurfaceTool = tool.call(); gem(st, Vector3.ZERO, .022, .050); var m := node(st, col); sp.add_child(m)
	if asc >= 2:
		var st: SurfaceTool = tool.call(); ring(st, .30, .0045, .55 if asc == 2 else .8, 0 if asc == 2 else 12); if asc >= 3: ring(st, .255, .0025, .5, 0)
		var m := node(st, col); m.name = "halo"; m.position = Vector3(0, .20, -.24); root.add_child(m)
	if asc >= 4:
		var n: int = [3, 5, 7][asc - 4]; var L: float = [.50, .74, .98][asc - 4]
		for s in [-1, 1]:
			var st: SurfaceTool = tool.call()
			for i in n: var t := i / float(n - 1); feather(st, Vector3(.02 + .05 * t, .02 - .10 * t, 0), lerpf(1.02, -.62, t), L * (1.0 - .46 * t), (.030 + .010 * asc) * (1.0 - .2 * t), -.012 * i)
			if asc == 6: for i in 5: var t := i / 4.0; feather(st, Vector3(.02, .02 - .06 * t, .02), lerpf(.82, -.30, t), L * .46 * (1.0 - .3 * t), .042, .012)
			var w := node(st, col); w.name = "wingL" if s > 0 else "wingR"; w.position = Vector3(.05 * s, .06, -.17); w.scale.x = s; root.add_child(w)
	if asc >= 6:
		var st: SurfaceTool = tool.call(); for i in 7: var a := (i - 3) * .42; var h := .095 - .020 * absf(i - 3); gem(st, Vector3(sin(a) * .135, .03 + h * .3, cos(a) * .135), .011, h * .55)
		var m := node(st, col); m.name = "crown"; root.add_child(m)
	return root
static func move(root: Node3D, t: float, dt: float, chest: Vector3, headp: Vector3, spd: float) -> void:
	root.position = chest; var sp := root.get_node_or_null("splinter"); if not sp: return
	var n := sp.get_child_count(); for i in n: var a := PI * (.5 + (i + .5) / n) + PI * .0; var m: Node3D = sp.get_child(i); m.position = Vector3(cos(a + PI / 2) * -.46, .16 + .22 * absf(sin(a)) * .6 + .025 * sin(t * 1.7 + i * 1.3), -.20 + .10 * sin(a)) if n > 1 else Vector3(-.36, .20 + .03 * sin(t * 1.7), -.12); m.rotation.y = t * .9 + i
	var h := root.get_node_or_null("halo"); if h: h.rotation.z = t * .12
	for s in [1, -1]: var w := root.get_node_or_null("wingL" if s > 0 else "wingR"); if w: var f := .16 * sin(t * (1.5 + spd * .5)) + .10; w.rotation = Vector3(.10 + .04 * spd, s * (.42 + f - .05 * minf(spd, 6)), s * f * .45)
	var c := root.get_node_or_null("crown"); if c: c.position = headp - chest + Vector3(0, .015 * sin(t * 1.3), 0)
