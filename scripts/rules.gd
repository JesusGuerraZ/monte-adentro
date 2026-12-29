extends RefCounted
## Motor de reglas puro: no conoce el render. Cada acción agrega eventos a `events`
## y la vista los reproduce. Así la misión completa se puede simular sin gráficos.

const LV := 0.7      # altura en unidades de cada nivel de terreno
const W := 28
const H := 24
const DETECT := 6.0
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const DIRS8 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

const Missions = preload("res://scripts/missions.gd")
# T árbol  P palma  B plátano  c cafeto  R roca  L tronco  S bultos de café  C cajas  Q frailejón
# W muro  w ventana  D puerta  f piso  F cerca  J/j jeep  K tanque  G canecas  X objetivo  ~ río  - vado  = puente
# H helicóptero en tierra  , camino  p plaza o patio  l zona de extracción  . pasto

# símbolo: [altura, destructible, transitable]
const OBST := {
	"T": [2.6, true], "P": [2.6, true], "B": [1.1, true], "c": [1.1, true], "R": [1.1, false],
	"L": [1.0, true], "S": [1.1, true], "C": [1.1, true], "W": [2.6, true], "w": [1.1, true],
	"F": [1.0, true], "J": [1.4, false], "j": [1.4, false], "K": [2.6, true], "Q": [1.2, true], "G": [1.1, true], "X": [1.1, false], "H": [2.6, false]}

const CLASSES := {
	"asalto": {"hp": 7, "aim": 72, "mob": 6, "dmg": [3, 5], "clip": 4, "gun": "rifle", "frag": 1},
	"explosivos": {"hp": 8, "aim": 66, "mob": 5, "dmg": [4, 6], "clip": 4, "gun": "mg", "frag": 1},
	"enfermera": {"hp": 6, "aim": 68, "mob": 6, "dmg": [3, 5], "clip": 4, "gun": "rifle", "medkit": 2, "smoke": 1},
	"tirador": {"hp": 5, "aim": 78, "mob": 6, "dmg": [4, 6], "clip": 3, "gun": "sniper"},
	"civil": {"hp": 4, "aim": 0, "mob": 6, "dmg": [0, 0], "clip": 0, "gun": ""},
	"combatiente": {"hp": 4, "aim": 60, "mob": 6, "dmg": [2, 4], "clip": 4, "gun": "ak"},
	"explorador": {"hp": 3, "aim": 65, "mob": 7, "dmg": [2, 3], "clip": 3, "gun": "ak"},
	"ametralladorista": {"hp": 6, "aim": 55, "mob": 5, "dmg": [3, 4], "clip": 3, "gun": "mg"},
	"comandante": {"hp": 8, "aim": 68, "mob": 6, "dmg": [3, 5], "clip": 4, "gun": "ak", "frag": 1},
	"patrullero": {"hp": 5, "aim": 62, "mob": 6, "dmg": [2, 4], "clip": 4, "gun": "ak"},
	"sicario": {"hp": 4, "aim": 68, "mob": 8, "dmg": [2, 4], "clip": 3, "gun": "ak"},
	"francotirador": {"hp": 4, "aim": 64, "mob": 5, "dmg": [3, 5], "clip": 2, "gun": "sniper"},
	"capataz": {"hp": 12, "aim": 68, "mob": 6, "dmg": [3, 4], "clip": 6, "gun": "ak", "frag": 1},
	"contador": {"hp": 4, "aim": 0, "mob": 5, "dmg": [0, 0], "clip": 0, "gun": ""}}
const NAMES := {"comandante": "Comandante «Tizón»", "capataz": "«El Capataz»", "contador": "Contador del Hondo"}

## Mejoras de ascenso: [clase, nivel, nombre, efecto]. Los datos se aplican en _unit, hit, surrender_chance y use.
const PERKS := {
	"lanza": ["asalto", 1, "Punta de lanza", "+1 de movilidad."], "presencia": ["asalto", 1, "Voz de mando", "+15 a intimar rendición."],
	"reflejos": ["asalto", 2, "Reflejos", "-30 al fuego de reacción en su contra."], "tregua": ["asalto", 2, "Sin tregua", "Al capturar a alguien recupera una acción."],
	"polvorin": ["explosivos", 1, "Polvorín", "+1 granada."], "zapador": ["explosivos", 1, "Ojo de zapador", "Detecta minas a 7 casillas."],
	"muro": ["explosivos", 2, "Muro de fuego", "La supresión resta 55 en vez de 40."], "blindaje": ["explosivos", 2, "Blindaje", "+2 de vida."],
	"morral": ["enfermera", 1, "Morral lleno", "+1 botiquín."], "manos": ["enfermera", 1, "Manos firmes", "El botiquín cura 7 en vez de 4."],
	"humanitaria": ["enfermera", 2, "Humanitaria", "+25 a intimar rendición."], "cortina": ["enfermera", 2, "Cortina", "+1 granada de humo."],
	"halcon": ["tirador", 1, "Halcón", "+10 de puntería a 8 casillas o más."], "sombra": ["tirador", 1, "Sombra", "Lo descubren a 3 casillas, no a 6."],
	"pulso": ["tirador", 2, "Pulso frío", "Tiro certero se recarga en 1 turno."], "vigia": ["tirador", 2, "Vigía", "Su fuego de reacción no pierde puntería."],
	"curtido": ["", 3, "Curtido", "+2 de vida."], "ojo": ["", 3, "Buen ojo", "+8 de puntería."]}

## Accesorios: uno por soldado. [nombre, efecto, precio en el taller]
const KITS := {"": ["Sin accesorio", "Espacio libre.", 0], "placas": ["Placas pesadas", "+2 de vida y -1 de movilidad.", 20], "cargador": ["Proveedor largo", "+2 disparos por cargador.", 15],
	"botiquin": ["Botiquín de bolsillo", "Permite curar 4 una vez. Lo puede llevar cualquiera.", 20], "fumigena": ["Granada de humo", "+1 granada de humo. La puede llevar cualquiera.", 15], "megafono": ["Megáfono", "+12 a intimar rendición.", 15], "botas": ["Botas ligeras", "+1 de movilidad y -1 de vida.", 20]}

const ABIL := {
	"shoot": {"name": "Disparar", "cost": 1, "target": "enemy", "desc": "Dispara al objetivo. Termina el turno del soldado."},
	"overwatch": {"name": "Vigilancia", "cost": 1, "target": "self", "desc": "Dispara al primer enemigo que se mueva a la vista. Termina el turno."},
	"hunker": {"name": "A cubierto", "cost": 1, "target": "self", "desc": "+30 de defensa e inmune a críticos. Requiere cobertura."},
	"reload": {"name": "Recargar", "cost": 1, "target": "self", "desc": "Llena el proveedor."},
	"surrender": {"name": "Intimar rendición", "cost": 1, "target": "enemy", "desc": "Exige al enemigo que se entregue (alcance 9). Mejor si está herido, flanqueado o solo. Suma legitimidad y experiencia."},
	"frag": {"name": "Granada", "cost": 1, "target": "tile", "desc": "3 a 4 de daño en área y destruye coberturas. Cuidado con los civiles."},
	"charge": {"name": "Carga", "cost": 0, "target": "self", "desc": "Gana una acción extra este turno. Enfriamiento: 4 turnos."},
	"suppress": {"name": "Supresión", "cost": 1, "target": "enemy", "desc": "El objetivo pierde 40 de puntería y recibe fuego si se mueve. Gasta 2 de munición."},
	"heal": {"name": "Botiquín", "cost": 1, "target": "ally", "desc": "Cura 4 o estabiliza a un caído adyacente."},
	"smoke": {"name": "Humo", "cost": 1, "target": "tile", "desc": "Nube de humo: -25 a impactar a quien esté dentro."},
	"deadeye": {"name": "Tiro certero", "cost": 2, "target": "enemy", "desc": "+15 de puntería y +3 de daño. Exige las dos acciones. Enfriamiento: 3."},
	"free": {"name": "Liberar rehén", "cost": 1, "target": "self", "desc": "Suelta al rehén adyacente. Podrás controlarlo."},
	"disarm": {"name": "Desactivar mina", "cost": 1, "target": "self", "desc": "Desactiva una mina adyacente detectada."},
	"sabotage": {"name": "Inutilizar", "cost": 1, "target": "self", "desc": "Inutiliza la estación adyacente."},
	"evac": {"name": "Evacuar", "cost": 0, "target": "self", "desc": "Sube al helicóptero. Si todos están en la zona, suben juntos."}}

var rng := RandomNumberGenerator.new()
var units: Array[Dictionary] = []
var events: Array[Dictionary] = []
var tiles: Array = []        # símbolos actuales por casilla
var mines := {}              # Vector2i -> detectada
var smokes := {}             # Vector2i -> turnos restantes
var concealed := true
var turn := 1
var side := "mil"
var legit := 50
var intel := 0
var heli := false
var reinf_at := -1
var waves := 0
var over := ""
var ambush := false
var _los := {}
var _vis := {}

var m: Dictionary            # misión actual
var idx := 0
var points: Array = []       # objetivos físicos: [casilla, tipo, hecho]
var queue: Array = []        # refuerzos pendientes: [turno, [[clase, casilla], ...]]
var sight := 15.0
var bleed0 := 3
var mine_r := 1.5
var alarmed := false

const SQUAD := [{"cls": "asalto", "name": "Sgto. Valeria Rojas", "nick": "Jaguar"}, {"cls": "explosivos", "name": "Slp. Efraín Cuero", "nick": "Trueno"},
	{"cls": "enfermera", "name": "Cabo Luz Mosquera", "nick": "Colibrí"}, {"cls": "tirador", "name": "Cabo Tomás Ipia", "nick": "Cóndor"}]

## cfg (opcional): {"squad": [...], "legit": 50, "upg": [...]}
func _init(seed_value := 0, diff := 1, mission := 0, cfg := {}) -> void:
	if seed_value: rng.seed = seed_value
	else: rng.randomize()
	idx = mission; m = Missions.LIST[mission]; sight = m.get("sight", 15.0); legit = cfg.get("legit", 50); concealed = not m.has("open")
	var upg: Array = cfg.get("upg", [])
	if upg.has("evacuacion"): bleed0 = 5
	if upg.has("detector"): mine_r = 3.5
	for row in m.map: tiles.append(row.split(""))
	var sq: Array = cfg.get("squad", SQUAD)
	for i in mini(sq.size(), m.start.size()):
		var q: Dictionary = sq[i]; var u := _unit("mil", q.cls, q.name, q.nick, m.start[i], {"perks": q.get("perks", []), "skin": q.get("skin", q.cls), "uid": q.get("uid", i), "look": q.get("look", {}), "kit": q.get("kit", "")})
		if upg.has("chalecos"): u.max += 1; u.hp += 1
		if upg.has("miras"): u.aim += 5
		if diff == 0: u.aim += 10; u.max += 1; u.hp += 1
	for c in m.civ: _unit("civ", "civil", c[0], c[1], c[2], {"state": "tied" if c[3] == "tied" else "ok", "npc": c[3] == "npc", "skin": "civil%d" % c[4]})
	for f in m.foes: _foe(f[0], f[1], {"pod": f[2], "way": f[3] if f.size() > 3 else [], "active": m.has("open")}, diff)
	if legit < 30: _foe("explorador" if m.foe != "Autodefensas del Hondo" else "patrullero", _free(m.foes[-1][1]), {"pod": m.foes[-1][2], "active": m.has("open")}, diff)
	for q in m.get("points", []):
		points.append([q[0], q[1], false])
		if q[1] == "mina": mines[q[0]] = true
		else: tiles[q[0].y][q[0].x] = "X"
	for i in m.mines.size(): mines[m.mines[i]] = legit >= 70 and i % 2 == 0     # la comunidad avisa
	for w in m.get("waves", []): queue.append(w.duplicate())
	if m.has("heli0"): _land_heli()
	level_diff = diff
	_next_wave(); _detect_mines()

var level_diff := 1
func _foe(cls: String, p: Vector2i, extra: Dictionary, diff: int) -> Dictionary:
	var u := _unit("gue", cls, NAMES.get(cls, cls.capitalize()), "", p, extra)
	if diff == 2: u.aim += 5; u.hp += 1; u.max += 1
	if diff == 0: u.aim -= 5
	return u

func has(u: Dictionary, perk: String) -> bool: return u.perks.has(perk)
func _free(p: Vector2i) -> Vector2i:
	for r in 4:
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var q := p + Vector2i(x, y)
				if walkable(q) and unit_at(q).is_empty() and not mines.has(q): return q
	return Vector2i(-1, -1)
func _next_wave() -> void: reinf_at = queue[0][0] if queue.size() else -1
func _alarm() -> void:
	if alarmed: return
	alarmed = true
	for w in m.get("alarm", []): queue.append([turn + w[0], w[1]])
	queue.sort_custom(func(a, b): return a[0] < b[0]); _next_wave()

## Objetivos para la interfaz: [[texto, hecho, total], ...]
func goals() -> Array:
	var civ := units.filter(func(u): return u.side == "civ"); var out := civ.filter(func(u): return u.state == "evac").size(); var done := points.filter(func(q): return q[2]).size()
	match m.tipo:
		"rescate": return [["Liberar rehenes", civ.filter(func(u): return u.state != "tied").size(), civ.size()], ["Evacuarlos en la H", out, civ.size()]]
		"escolta": return [["Llevarlos a la H", out, civ.size()]]
		"desminado": return [["Desactivar minas", done, points.size()], ["Turnos restantes: %d" % maxi(0, m.limit - turn + 1), 0, 0]]
		"defensa": return [["Resistir", mini(turn - 1, m.hold), m.hold], ["Civiles a salvo: %d" % alive("civ").size(), 0, 0]]
		"sabotaje": return [["Inutilizar estaciones", done, points.size()], ["Salir por la H", units.filter(func(u): return u.side == "mil" and u.state == "evac").size(), units.filter(func(u): return u.side == "mil" and u.state in ["ok", "evac"]).size()]]
	return [["Capturar al contador", int(units.any(func(u): return u.cls == "contador" and u.state == "captured")), 1], ["Salir por la H", units.filter(func(u): return u.side == "mil" and u.state == "evac").size(), units.filter(func(u): return u.side == "mil" and u.state in ["ok", "evac"]).size()]]

func _unit(s: String, cls: String, n: String, nick: String, p: Vector2i, extra := {}) -> Dictionary:
	var c: Dictionary = CLASSES[cls]
	var u := {"id": units.size(), "side": s, "cls": cls, "name": n, "nick": nick, "pos": p, "hp": c.hp, "max": c.hp,
		"aim": c.aim, "mob": c.mob, "dmg": c.dmg, "clip": c.clip, "ammo": c.clip, "gun": c.gun, "ap": 2,
		"frag": c.get("frag", 0), "medkit": c.get("medkit", 0), "smoke": c.get("smoke", 0),
		"state": "ok", "ow": false, "hunk": false, "supp": -1, "supp_by": -1, "bleed": 0, "cd": {},
		"pod": 0, "active": s != "gue", "way": [], "wi": 0, "asked": false, "kills": 0, "perks": [], "skin": cls, "uid": -1, "npc": false, "grave": false, "idle": 0, "caps": 0, "look": {}, "kit": ""}
	u.merge(extra, true)
	if has(u, "lanza"): u.mob += 1
	if has(u, "polvorin"): u.frag += 1
	if has(u, "morral"): u.medkit += 1
	if has(u, "cortina"): u.smoke += 1
	if has(u, "ojo"): u.aim += 8
	for k in ["blindaje", "curtido"]: if has(u, k): u.hp += 2; u.max += 2
	match u.kit:
		"placas": u.hp += 2; u.max += 2; u.mob -= 1
		"cargador": u.clip += 2; u.ammo += 2
		"botiquin": u.medkit += 1
		"fumigena": u.smoke += 1
		"botas": u.mob += 1; u.hp -= 1; u.max -= 1
	units.append(u)
	return u

# ---------- consultas ----------
func emit(t: String, d := {}) -> void:
	d["t"] = t
	var snap := []
	for u in units: snap.append(u.duplicate())
	d["s"] = snap
	d["seen"] = seen_enemies()
	d["fog"] = fog()
	d["meta"] = {"legit": legit, "intel": intel, "turn": turn, "side": side, "hid": concealed, "heli": heli, "reinf": reinf_at}
	events.append(d)

func inside(p: Vector2i) -> bool: return p.x >= 0 and p.y >= 0 and p.x < W and p.y < H
func sym(p: Vector2i) -> String: return tiles[p.y][p.x]
var _lv := PackedByteArray()
func level(p: Vector2i) -> int:
	if _lv.is_empty():
		_lv.resize(W * H)
		for r in m.levels: for y in range(r[1], r[3] + 1): for x in range(r[0], r[2] + 1): _lv[x + y * W] = r[4]
	return _lv[p.x + p.y * W] if inside(p) else 0
func obst(p: Vector2i) -> float: return OBST[sym(p)][0] if OBST.has(sym(p)) else 0.0
func walkable(p: Vector2i) -> bool: return inside(p) and not OBST.has(sym(p)) and sym(p) != "~"
func unit_at(p: Vector2i) -> Dictionary:
	for u in units:
		if u.pos == p and u.state in ["ok", "tied", "down"]: return u
	return {}
func alive(s: String) -> Array: return units.filter(func(u): return u.side == s and u.state == "ok")
func foes(u: Dictionary) -> Array:
	if u.side == "gue": return units.filter(func(o): return o.side != "gue" and o.state == "ok")
	return alive("gue")
func dist(a: Vector2i, b: Vector2i) -> float: return Vector2(a - b).length()

func _top(from: Vector2i, p: Vector2i) -> float:
	if not inside(p): return 0.0
	return (level(p) - level(from)) * LV + obst(p)

func peeks(p: Vector2i) -> Array:
	var out := [p]
	for d in DIRS:
		if _top(p, p + d) >= 1.7:
			for q in [p + Vector2i(d.y, d.x), p - Vector2i(d.y, d.x)]:
				if walkable(q) and absi(level(q) - level(p)) <= 1 and not out.has(q): out.append(q)
	return out

func _ray(a: Vector2i, b: Vector2i) -> bool:
	var n := ceili(dist(a, b) * 4.0)
	var ya := level(a) * LV + 1.5
	var yb := level(b) * LV + 1.5
	for i in range(1, n):
		var k := float(i) / n
		var p := Vector2i(roundi(lerpf(a.x, b.x, k)), roundi(lerpf(a.y, b.y, k)))
		if p != a and p != b and level(p) * LV + obst(p) > lerpf(ya, yb, k): return false
	return true

func los(a: Vector2i, b: Vector2i) -> bool:
	if dist(a, b) > sight: return false
	var key := (a.x + a.y * W) * 1000 + b.x + b.y * W
	if _los.has(key): return _los[key]
	var ok := false
	for p in peeks(a):
		for q in peeks(b):
			if _ray(p, q): ok = true; break
		if ok: break
	_los[key] = ok
	_los[(b.x + b.y * W) * 1000 + a.x + a.y * W] = ok
	return ok

func fog() -> PackedByteArray:
	var out := PackedByteArray(); out.resize(W * H)
	for u in alive("mil"):
		if not _vis.has(u.pos):
			var v := PackedByteArray(); v.resize(W * H)
			var ps := peeks(u.pos)
			for y in H:
				for x in W:
					var q := Vector2i(x, y)
					if dist(u.pos, q) > sight: continue
					for p in ps:
						if _ray(p, q): v[x + y * W] = 255; break
			_vis[u.pos] = v
		var w: PackedByteArray = _vis[u.pos]
		for i in W * H:
			if w[i]: out[i] = 255
	return out

func seen_enemies() -> Array:
	var out := []
	for e in units:
		if e.side != "gue": continue
		if e.state in ["dead", "captured"]: out.append(e.id); continue
		for u in alive("mil"):
			if los(u.pos, e.pos): out.append(e.id); break
	return out

func visible_targets(u: Dictionary, from := Vector2i(-1, -1)) -> Array:
	var p: Vector2i = u.pos if from.x < 0 else from
	return foes(u).filter(func(o): return los(p, o.pos))

## Cobertura del defensor en `t` frente a un atacante en `a`: 0, 20 (media) o 40 (completa).
func cover(a: Vector2i, t: Vector2i) -> int:
	var v := Vector2(a - t).normalized()
	var best := 0
	for d in DIRS:
		if v.dot(Vector2(d)) > 0.35 and t + d != a: best = maxi(best, cover_side(t, d))
	return best

func cover_side(t: Vector2i, d: Vector2i) -> int:
	var h := _top(t, t + d)
	return 40 if h >= 1.7 else (20 if h >= 0.65 else 0)

func has_cover(p: Vector2i) -> bool:
	return DIRS.any(func(d): return cover_side(p, d) > 0)

func hit(a: Dictionary, t: Dictionary, mode := "", from := Vector2i(-1, -1)) -> Dictionary:
	var p: Vector2i = a.pos if from.x < 0 else from
	var parts := [["Puntería", a.aim]]
	var crit := 10
	var c := cover(p, t.pos)
	if c: parts.append(["Cobertura completa" if c == 40 else "Media cobertura", -c])
	if t.hunk and c: parts.append(["A cubierto", -30])
	if smokes.has(t.pos): parts.append(["Humo", -25])
	if level(p) - level(t.pos) >= 2: parts.append(["Altura", 15])
	var d := dist(p, t.pos)
	var r := 0
	if a.gun == "sniper": r = 0 if d >= 5 else roundi((d - 5) * 6)
	else: r = clampi(roundi((8 - d) * 3), -20, 18)
	if r: parts.append(["Distancia", r])
	if a.supp_by >= 0: parts.append(["Bajo supresión", -55 if has(units[a.supp_by], "muro") else -40])
	if mode == "deadeye": parts.append(["Tiro certero", 15])
	if a.side == "mil" and (concealed or ambush): parts.append(["Emboscada", 15]); crit += 30
	elif mode == "react" and not has(a, "vigia"): parts.append(["Fuego de reacción", -15])
	if mode == "react" and has(t, "reflejos"): parts.append(["Reflejos", -30])
	if has(a, "halcon") and d >= 8: parts.append(["Halcón", 10])
	var flank: bool = c == 0
	if flank: crit += 40
	if t.hunk or idx == 0 and a.side == "gue" and level_diff < 2: crit = 0     # la primera misión perdona
	var sum := 0
	for q in parts: sum += q[1]
	return {"pct": clampi(sum, 1, 100), "crit": clampi(crit, 0, 100), "parts": parts, "flank": flank, "cover": c}

func surrender_chance(a: Dictionary, t: Dictionary) -> Dictionary:
	var parts := [["Base", 20]]
	if t.cls == "contador": parts.append(["Desarmado", 20])
	if has(a, "presencia"): parts.append(["Voz de mando", 15])
	if a.kit == "megafono": parts.append(["Megáfono", 12])
	if has(a, "humanitaria"): parts.append(["Humanitaria", 25])
	if dist(a.pos, t.pos) < 2.3: parts.append(["A quemarropa", 15])
	var hurt := roundi(50.0 * (t.max - t.hp) / t.max)
	if hurt: parts.append(["Herido", hurt])
	if cover(a.pos, t.pos) == 0: parts.append(["Flanqueado", 20])
	var gone := units.filter(func(u): return u.side == "gue" and u.pod == t.pod and u.state in ["dead", "captured"]).size()
	if gone: parts.append(["Compañeros caídos", mini(gone * 12, 30)])
	if not alive("gue").any(func(o): return o.id != t.id and dist(o.pos, t.pos) < 7): parts.append(["Aislado", 15])
	if t.supp_by >= 0: parts.append(["Bajo supresión", 15])
	if t.cls in ["comandante", "capataz"]: parts.append(["Comandante", -25])
	var sum := 0
	for q in parts: sum += q[1]
	return {"pct": clampi(sum, 1, 90), "crit": 0, "parts": parts}

## Dijkstra. Devuelve {casilla: [costo, anterior]}.
func reach(u: Dictionary, limit: float) -> Dictionary:
	var res := {u.pos: [0.0, u.pos]}
	var block := {}
	for o in units:
		if o.id != u.id and o.state in ["ok", "tied", "down"]: block[o.pos] = true
	var gue: bool = u.side == "gue"; var at := 0; var last := 0
	var bucket := {0: [u.pos]}                        # cola por décimas de costo: evita buscar el mínimo cada vez
	while at <= last:
		if not bucket.has(at): at += 1; continue
		var now: Array = bucket[at]; bucket.erase(at)
		for p: Vector2i in now:
			var base: float = res[p][0]
			if roundi(base * 10) < at: continue         # ya se procesó con menor costo
			var lp := level(p)
			for d: Vector2i in DIRS8:
				var q := p + d
				if not walkable(q) or block.has(q): continue
				var lq := level(q)
				if absi(lq - lp) > 1 or mines.has(q) and (mines[q] or gue): continue
				if d.x and d.y and not (walkable(p + Vector2i(d.x, 0)) and walkable(p + Vector2i(0, d.y))): continue
				var c := base + (1.4 if d.x and d.y else 1.0) + (0.5 if lq > lp else 0.0) + (1.0 if tiles[q.y][q.x] == "-" else 0.0)
				if c <= limit + 0.01 and (not res.has(q) or c < res[q][0] - 0.001):
					res[q] = [c, p]
					var k := roundi(c * 10); last = maxi(last, k)
					if bucket.has(k): bucket[k].append(q)
					else: bucket[k] = [q]
	return res

func path_to(r: Dictionary, p: Vector2i) -> Array:
	var out := []
	while r[p][0] > 0: out.push_front(p); p = r[p][1]
	return out

func adjacent_tied(u: Dictionary) -> Dictionary:
	for c in units:
		if c.state == "tied" and dist(c.pos, u.pos) < 1.5: return c
	return {}

func adjacent_mine(u: Dictionary) -> Vector2i:
	for q in mines:
		if mines[q] and dist(q, u.pos) < 1.5: return q
	return Vector2i(-1, -1)

func adjacent_point(u: Dictionary) -> int:
	for i in points.size(): if not points[i][2] and points[i][1] != "mina" and dist(points[i][0], u.pos) < 1.5: return i
	return -1
func cost(u: Dictionary, a: String) -> int: return 2 if a == "disarm" and u.cls != "explosivos" else ABIL[a].cost

func abilities(u: Dictionary) -> Array:
	if u.side == "civ": return ["evac"]
	var out := ["shoot", "overwatch", "hunker", "reload", "surrender"]
	if u.cls == "asalto": out.append("charge")
	if u.cls == "explosivos": out.append_array(["suppress", "disarm"])
	if u.cls == "enfermera": out.append_array(["heal", "smoke"])
	elif u.kit == "botiquin": out.append("heal")
	elif u.kit == "fumigena": out.append("smoke")
	if u.cls == "tirador": out.append("deadeye")
	if CLASSES[u.cls].has("frag"): out.append("frag")
	if m.tipo == "desminado" and u.cls != "explosivos": out.append("disarm")
	if adjacent_tied(u): out.append("free")
	if adjacent_point(u) >= 0: out.append("sabotage")
	if heli: out.append("evac")
	return out

func targets(u: Dictionary, a: String) -> Array:
	match a:
		"shoot", "suppress", "deadeye": return visible_targets(u)
		"surrender": return visible_targets(u).filter(func(o): return dist(o.pos, u.pos) <= 9 and not o.asked)
		"heal": return units.filter(func(o): return o.side != "gue" and dist(o.pos, u.pos) < 1.5 and ((o.state == "ok" and o.hp < o.max) or (o.state == "down" and o.bleed > 0)))
	return []

## Razón por la que no se puede usar ("" si se puede).
func why_not(u: Dictionary, a: String) -> String:
	if u.state != "ok": return "Fuera de combate"
	if a != "evac" and u.ap < maxi(1, cost(u, a)): return "Sin acciones"
	if u.cd.get(a, 0) > 0: return "Enfriamiento: %d" % u.cd[a]
	match a:
		"shoot", "deadeye", "overwatch":
			if u.ammo < 1: return "Sin munición"
		"suppress":
			if u.ammo < 2: return "Requiere 2 de munición"
		"reload":
			if u.ammo == u.clip: return "Proveedor lleno"
		"hunker":
			if not has_cover(u.pos): return "Sin cobertura"
		"frag": if u.frag < 1: return "Sin granadas"
		"smoke": if u.smoke < 1: return "Sin humo"
		"heal": if u.medkit < 1: return "Sin botiquines"
		"free": if not adjacent_tied(u): return "Sin rehén cerca"
		"disarm": if adjacent_mine(u).x < 0: return "Sin mina adyacente"
		"sabotage": if adjacent_point(u) < 0: return "Sin estación adyacente"
		"evac":
			if not heli: return "El helicóptero no ha llegado"
			if sym(u.pos) != "l": return "Fuera de la zona de extracción"
	if ABIL[a].target in ["enemy", "ally"] and targets(u, a).is_empty(): return "Sin objetivos"
	return ""

# ---------- acciones ----------
func move(u: Dictionary, to: Vector2i) -> bool:
	if over or u.state != "ok" or u.ap < 1: return false
	var r := reach(u, u.mob * u.ap)
	if to == u.pos or not r.has(to): return false
	u.ap -= ceili((r[to][0] - 0.01) / u.mob)
	_walk(u, path_to(r, to))
	return true

func _walk(u: Dictionary, path: Array) -> void:
	_drop_supp(u)
	u.hunk = false
	if u.supp_by >= 0:
		var s: Dictionary = units[u.supp_by]
		_end_supp(s)
		if s.ammo > 0 and los(s.pos, u.pos): _fire(s, u, "react")
	for p in path:
		if u.state != "ok": return
		var from: Vector2i = u.pos
		u.pos = p
		_detect_mines()
		emit("step", {"id": u.id, "from": from, "to": p})
		if mines.has(p) and u.side != "gue":
			mines.erase(p)
			emit("boom", {"at": p, "mine": true})
			_hurt(u, 3, -1)
			if u.state != "ok": return
		_reactions(u)
		if u.state != "ok": return
		_awareness(u)

func _detect_mines() -> void:
	for u in alive("mil"):
		var r := maxf(mine_r, 7.0 if has(u, "zapador") else (4.5 if u.cls == "explosivos" else 1.5))
		for q in mines:
			if not mines[q] and dist(q, u.pos) <= r:
				mines[q] = true
				if events.size(): emit("mine_found", {"at": q, "id": u.id})

func _reactions(u: Dictionary) -> void:
	for o in units:
		if o.ow and o.state == "ok" and o.active and (o.side == "gue") != (u.side == "gue") and o.ammo > 0 \
				and u.side != "civ" and dist(o.pos, u.pos) <= 13 and los(o.pos, u.pos):
			o.ow = false
			_fire(o, u, "react")
			if u.state != "ok": return

func _awareness(u: Dictionary) -> void:
	if u.side == "gue":
		if not u.active: _check_pod(u)
		return
	for e in alive("gue"):
		if not e.active: _check_pod(e)

func _check_pod(e: Dictionary) -> void:
	for m0 in foes(e):
		if dist(m0.pos, e.pos) <= ((3.0 if has(m0, "sombra") else DETECT) if concealed else 13.0) and los(e.pos, m0.pos):
			_activate(e.pod); return

func _activate(pod: int) -> void:
	if concealed: concealed = false; emit("revealed")
	var members := alive("gue").filter(func(o): return o.pod == pod and not o.active)
	if members.is_empty(): return
	for e in members: e.active = true
	emit("activate", {"ids": members.map(func(o): return o.id)})
	for e in members:
		if e.state != "ok": continue
		var r := reach(e, e.mob)
		var best := _best_tile(e, r)
		if best != e.pos: _walk(e, path_to(r, best))

func _fire(a: Dictionary, t: Dictionary, mode := "") -> void:
	var h := hit(a, t, mode)
	var was_hid: bool = concealed and a.side == "mil"
	var ok: bool = rng.randi_range(1, 100) <= h.pct
	var crit: bool = ok and rng.randi_range(1, 100) <= h.crit
	var dmg: int = rng.randi_range(a.dmg[0], a.dmg[1]) + (2 if crit else 0) + (3 if mode == "deadeye" else 0) if ok else 0
	a.ammo -= 1
	emit("shot", {"a": a.id, "b": t.id, "hit": ok, "crit": crit, "dmg": dmg, "mode": mode, "pct": h.pct})
	if ok: _hurt(t, dmg, a.id)
	if was_hid:
		ambush = true
		_activate(t.pod)
		ambush = false
		if concealed: concealed = false; emit("revealed")
	elif a.side == "mil" and not t.active: _activate(t.pod)

func _hurt(t: Dictionary, d: int, src: int) -> void:
	if t.state != "ok" and t.state != "tied": return
	t.hp = maxi(0, t.hp - d)
	emit("hurt", {"id": t.id, "dmg": d})
	if t.hp > 0: return
	_drop_supp(t)
	if t.supp_by >= 0: _end_supp(units[t.supp_by])
	t.ow = false
	if t.side == "mil":
		t.state = "down"; t.bleed = bleed0
		emit("down", {"id": t.id})
	elif t.cls == "contador":                         # herido grave: se captura, pero no habla
		t.state = "captured"; t.grave = true; emit("surrender", {"a": src, "b": t.id, "ok": true, "grave": true}); _alarm(); _land_heli()
	else:
		t.state = "dead"
		if t.side == "civ": legit -= 25
		if src >= 0: units[src].kills += 1
		emit("die", {"id": t.id})
	_check_end()

func _drop_supp(u: Dictionary) -> void:
	if u.supp >= 0: _end_supp(u)
func _end_supp(s: Dictionary) -> void:
	if s.supp >= 0: units[s.supp].supp_by = -1
	s.supp = -1

func use(u: Dictionary, a: String, tgt = null) -> bool:
	if over or why_not(u, a) != "": return false
	if ABIL[a].target in ["enemy", "ally"] and not targets(u, a).has(tgt): return false
	if a in ["frag", "smoke"] and (not inside(tgt) or dist(u.pos, tgt) > 9 or not los(u.pos, tgt)): return false
	_drop_supp(u)
	if a != "evac": u.ap -= cost(u, a)
	match a:
		"shoot": u.ap = maxi(0, u.ap - 1) if u.cls == "capataz" else 0; _fire(u, tgt)
		"deadeye": u.ap = 0; u.cd[a] = 1 if has(u, "pulso") else 3; _fire(u, tgt, "deadeye")
		"overwatch": u.ap = 0; u.ow = true; emit("status", {"id": u.id, "txt": "Vigilancia"})
		"hunker": u.ap = 0; u.hunk = true; emit("status", {"id": u.id, "txt": "A cubierto"})
		"reload": u.ammo = u.clip; emit("reload", {"id": u.id})
		"charge": u.ap += 1; u.cd[a] = 4; emit("status", {"id": u.id, "txt": "¡Carga!"})
		"suppress":
			u.ap = 0; u.ammo -= 2
			if tgt.supp_by >= 0: _end_supp(units[tgt.supp_by])
			u.supp = tgt.id; tgt.supp_by = u.id; tgt.ow = false
			emit("suppress", {"a": u.id, "b": tgt.id})
			if not tgt.active: _activate(tgt.pod)
			elif concealed: concealed = false; emit("revealed")
		"surrender":
			tgt.asked = true
			var ok: bool = rng.randi_range(1, 100) <= surrender_chance(u, tgt).pct
			if ok:
				_drop_supp(tgt)
				if tgt.supp_by >= 0: _end_supp(units[tgt.supp_by])
				tgt.state = "captured"; tgt.ow = false; u.caps += 1
				legit += 5; intel += 20 if tgt.cls in ["comandante", "contador", "capataz"] else 5
				if has(u, "tregua"): u.ap += 1
			emit("surrender", {"a": u.id, "b": tgt.id, "ok": ok})
			if ok and tgt.cls == "contador": _alarm(); _land_heli()
			if not tgt.active or concealed: _activate(tgt.pod)
			_check_end()
		"frag": u.ap = 0; u.frag -= 1; _grenade(u, tgt)
		"smoke":
			u.smoke -= 1
			for y in range(-2, 3):
				for x in range(-2, 3):
					var p: Vector2i = tgt + Vector2i(x, y)
					if inside(p) and Vector2(x, y).length() < 2.3: smokes[p] = 2
			emit("smoke", {"id": u.id, "at": tgt})
		"heal":
			u.medkit -= 1
			if tgt.state == "down": tgt.bleed = 0
			else: tgt.hp = mini(tgt.max, tgt.hp + (7 if has(u, "manos") else 4))
			emit("heal", {"id": tgt.id, "by": u.id})
		"free":
			var c := adjacent_tied(u)
			c.state = "ok"; c.ap = 2
			_alarm(); _land_heli()
			emit("free", {"id": c.id, "by": u.id})
		"disarm":
			var q := adjacent_mine(u)
			mines.erase(q); legit += 1; _point_done(q)
			emit("disarm", {"id": u.id, "at": q})
			_check_end()
		"sabotage":
			var q: Array = points[adjacent_point(u)]; _point_done(q[0]); intel += 5
			emit("sabotage", {"id": u.id, "at": q[0]})
			if concealed: concealed = false; emit("revealed")
			_alarm()
			if points.all(func(o): return o[2]): _land_heli(); emit("heli")
		"evac":
			var all := [u]; var free := units.filter(func(o): return o.side != "gue" and o.state == "ok")
			if free.all(func(o): return sym(o.pos) == "l"): all = free
			for o in all:
				o.state = "evac"
				if o.side == "civ": legit += 10
				emit("evac", {"id": o.id})
			_check_end()
	return true

func _point_done(p: Vector2i) -> void:
	for q in points: if q[0] == p: q[2] = true

func _land_heli() -> void:
	if heli or not m.has("heli"): return
	heli = true
	for x in 4:
		var p: Vector2i = m.heli + Vector2i(x, 0)
		if inside(p) and walkable(p) and sym(p) != "l" and unit_at(p).is_empty(): tiles[p.y][p.x] = "H"
	_los.clear(); _vis.clear()

func blast_tiles(at: Vector2i) -> Array:
	var out := []
	for y in range(-2, 3):
		for x in range(-2, 3):
			var p := at + Vector2i(x, y)
			if inside(p) and Vector2(x, y).length() < 2.1: out.append(p)
	return out

func _grenade(u: Dictionary, at: Vector2i) -> void:
	var area := blast_tiles(at)
	var broken := []
	for p in area:
		var s := sym(p)
		if OBST.has(s) and OBST[s][1]:
			if s in ["W", "w"]: legit -= 2
			tiles[p.y][p.x] = "f" if s in ["W", "w"] else "."
			broken.append(p)
		if mines.has(p): mines.erase(p); _point_done(p)
	_los.clear(); _vis.clear()
	emit("boom", {"at": at, "by": u.id, "broken": broken})
	var pods := {}
	for t in units.duplicate():
		if t.pos in area and t.state in ["ok", "tied"]:
			_hurt(t, rng.randi_range(3, 4), u.id)
			if t.side == "gue": pods[t.pod] = true
	if u.side == "mil":
		if concealed: concealed = false; emit("revealed")
		for e in alive("gue"):                       # la explosión se oye
			if not e.active and dist(e.pos, at) <= 8: pods[e.pod] = true
		for p in pods: _activate(p)

func _check_end() -> void:
	if over: return
	var civs := units.filter(func(u): return u.side == "civ")
	var saved := civs.filter(func(u): return u.state == "evac").size()
	var pending := civs.filter(func(u): return u.state in ["ok", "tied"]).size()
	var squad := alive("mil").size(); var out := units.filter(func(u): return u.side == "mil" and u.state == "evac").size()
	match m.tipo:
		"rescate", "escolta":
			if saved + pending < m.need: over = "lose"; why = "No quedan civiles suficientes por salvar."
			elif saved + civs.filter(func(u): return u.state == "ok").size() < m.need and squad == 0: over = "lose"; why = "La escuadra quedó fuera de combate."
			elif squad == 0 and alive("civ").is_empty(): over = "win" if saved >= m.need else "lose"; why = "Los rehenes se quedaron atrás."
		"desminado":
			if points.all(func(q): return q[2]): over = "win"
			elif squad == 0: over = "lose"; why = "La escuadra quedó fuera de combate."
			elif turn > m.limit: over = "lose"; why = "Se acabó el tiempo: los niños ya vienen por el camino."
		"defensa":
			if pending == 0: over = "lose"; why = "No quedaron civiles que proteger."
			elif squad == 0: over = "lose"; why = "La escuadra quedó fuera de combate."
			elif turn > m.hold or (queue.is_empty() and alive("gue").is_empty()): over = "win"
		_:
			var done := points.size() > 0 and points.all(func(q): return q[2]) or units.any(func(u): return u.cls == "contador" and u.state == "captured")
			if squad == 0: over = "win" if done and out > 0 else "lose"; why = "Nadie logró salir con la misión cumplida."
	if over:
		for u in units:
			if u.side == "mil" and u.state == "down" and (over == "lose" or (u.bleed > 0 and m.has("heli"))): u.state = "dead"
			if u.side == "mil" and u.state == "dead": legit -= 2
			if u.side == "civ" and u.npc and u.state == "ok" and over == "win": legit += 5
		if over == "win" and m.tipo == "desminado": legit += 10
		legit = clampi(legit, 0, 100)
		emit("end", {"win": over == "win", "saved": saved})
var why := ""

# ---------- turnos ----------
func _start_side(s: String) -> void:
	side = s
	for u in units:
		if (u.side == "gue") != (s == "gue"): continue
		u.ap = 0 if u.state != "ok" or u.npc else (3 if u.cls == "capataz" else 2)
		u.ow = false; u.hunk = false
		if u.supp >= 0: _end_supp(u)
		for k in u.cd: u.cd[k] = maxi(0, u.cd[k] - 1)
		if u.side == "gue": u.asked = false
	emit("turn", {"side": s})

func end_turn() -> void:
	if over: return
	_start_side("gue")
	while queue.size() and turn >= queue[0][0]: _reinforce()
	for e in alive("gue"):
		if over: return
		if e.state != "ok": continue
		if e.active: ai(e)
		else: _patrol(e)
	if over: return
	for k in smokes.keys():
		smokes[k] -= 1
		if smokes[k] <= 0: smokes.erase(k)
	turn += 1
	for u in units:
		if u.state == "down" and u.bleed > 0:
			u.bleed -= 1
			if u.bleed == 0:
				u.state = "dead"; emit("die", {"id": u.id})
	_check_end()
	if not over: _start_side("mil")

func _reinforce() -> void:
	waves += 1
	var w: Array = queue.pop_front(); _next_wave()
	if concealed: return                              # sin contacto no llega nadie
	var ids := []
	for q in w[1]:
		var p := _free(q[1])
		if p.x >= 0: ids.append(_foe(q[0], p, {"pod": 10 + waves, "active": true}, level_diff).id)
	emit("reinf", {"ids": ids})

func _patrol(e: Dictionary) -> void:
	if e.way.is_empty(): return
	var goal: Vector2i = e.way[e.wi]
	if dist(goal, e.pos) < 1.5: e.wi = 1 - e.wi; goal = e.way[e.wi]
	_advance(e, goal, 3)

func _advance(u: Dictionary, goal: Vector2i, steps: float) -> void:
	var r := reach(u, steps)
	var full := reach({"id": u.id, "pos": goal, "side": u.side}, 60)
	var best: Vector2i = u.pos
	var bd: float = full[best][0] if full.has(best) else 1e9
	for p in r:
		var d: float = (full[p][0] if full.has(p) else 500 + dist(p, goal)) - (0.8 if has_cover(p) else 0.0)
		if d < bd - 0.5: bd = d; best = p
	if best != u.pos: _walk(u, path_to(r, best))

func _known(u: Dictionary) -> Array:
	return foes(u).filter(func(o): return o.side == "mil" or u.side == "gue")

func _best_tile(u: Dictionary, r: Dictionary) -> Vector2i:
	var ts := _known(u)
	var best: Vector2i = u.pos
	var bs := -1e9
	for p in r:
		var s: float = -0.08 * r[p][0]
		var shot := 0.0
		var near := 99.0
		for t in ts:
			var d := dist(p, t.pos)
			near = minf(near, d)
			if not los(p, t.pos): continue
			if t.side != "civ": s += (cover(p + (t.pos - p), p) - 22) * 0.09
			shot = maxf(shot, hit(u, t, "", p).pct - (30 if t.side == "civ" else 0) + (18 if t.side != "civ" and cover(p, t.pos) == 0 else 0))
		s += shot * 0.09
		if near < 3: s -= 2.0
		s -= maxf(0, near - 9) * 0.35
		if smokes.has(p): s += 1.0
		if s > bs: bs = s; best = p
	return best

## IA simétrica: la usan los guerrilleros y también el bot de pruebas.
func ai(u: Dictionary) -> void:
	if u.gun == "":                                  # desarmado: busca refugio lejos de los soldados
		var r := reach(u, u.mob); var best: Vector2i = u.pos; var bs := -1e9
		for p in r:
			var sc := 0.0
			for o in foes(u): sc += minf(dist(p, o.pos), 12.0) * 0.4 + cover(o.pos, p) * 0.05
			if sc > bs: bs = sc; best = p
		if best != u.pos: move(u, best)
		return
	var moved := false
	var guard := 0
	while u.ap > 0 and u.state == "ok" and not over and guard < 8:
		guard += 1
		var vis := visible_targets(u)
		if u.ammo == 0: use(u, "reload"); continue
		if vis.is_empty() and moved: use(u, "overwatch"); return
		if u.frag > 0 and vis.size() > 1:
			for t in vis:
				var n := vis.filter(func(o): return o.side != "civ" and dist(o.pos, t.pos) < 2.1).size()
				if n >= 2 and dist(u.pos, t.pos) > 3 and use(u, "frag", t.pos): return
		if not moved and u.ap >= 2 and u.supp_by < 0:
			moved = true
			var r := reach(u, u.mob)
			if vis.is_empty():
				var near := _known(u)
				if near.is_empty(): return
				near.sort_custom(func(a, b): return dist(a.pos, u.pos) < dist(b.pos, u.pos))
				u.ap -= 1
				_advance(u, near[0].pos, u.mob)
			else:
				var b := _best_tile(u, r)
				if b != u.pos: move(u, b)
			continue
		var best := {}
		var bs := 0.0
		for t in vis:
			var h := hit(u, t)
			var s: float = h.pct + (20 if t.hp <= u.dmg[0] else 0) - (30 if t.side == "civ" else 0)
			if s > bs: bs = s; best = t
		if best and hit(u, best).pct >= 20: u.idle = 0; use(u, "shoot", best)
		elif u.idle >= 1 and u.ap > 0 and best:           # atascado: avanza en vez de esconderse para siempre
			u.idle = 0; u.ap -= 1; _advance(u, best.pos, u.mob)
		else:
			u.idle += 1
			if not use(u, "hunker"): use(u, "overwatch")
		if u.cls != "capataz": return
