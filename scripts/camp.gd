extends RefCounted
## Campaña: estado entre misiones, ascensos, heridas, suministros y guardado automático.
const R = preload("res://scripts/rules.gd")
const Story = preload("res://scripts/story.gd")
const Look = preload("res://scripts/look.gd")
const XP := [2, 5, 9]
const RANKS := ["Recluta", "Dragoneante", "Cabo", "Sargento"]
const UPG := {"chalecos": ["Chalecos ligeros", "+1 de vida para toda la escuadra.", 35], "miras": ["Miras de punto rojo", "+5 de puntería para toda la escuadra.", 40],
	"detector": ["Detectores de metal", "Todos detectan minas a 3 casillas.", 25], "evacuacion": ["Evacuación médica", "Los caídos resisten 5 turnos y nadie pierde la siguiente misión por heridas.", 30]}
static var path := "user://campana.json"
static var d := {}
static var single := -1      # misión suelta desde el menú, sin tocar la campaña

static func fresh() -> void:
	d = {"mission": 0, "legit": 50, "sup": 20, "upg": [], "kits": [], "flags": {}, "saved": 0, "captured": 0, "lost": [], "choice": -1, "turns": 0, "done": false,
		"roster": [_new(0, "asalto", "Sgto. Valeria Rojas", "Jaguar", "asalto"), _new(1, "explosivos", "Slp. Efraín Cuero", "Trueno", "explosivos"), _new(2, "enfermera", "Cabo Luz Mosquera", "Colibrí", "enfermera"),
			_new(3, "tirador", "Cabo Tomás Ipia", "Cóndor", "tirador"), _new(4, "asalto", "Slp. Duván Palomino", "Rayo", "asalto2"), _new(5, "tirador", "Slp. Nayibe Epieyú", "Brisa", "tirador2")], "picks": [0, 1, 2, 3]}
	single = -1
static func _new(uid: int, cls: String, n: String, nick: String, skin: String) -> Dictionary: return {"uid": uid, "cls": cls, "name": n, "nick": nick, "skin": skin, "perks": [], "xp": 0, "hurt": 0, "kit": "", "look": Look.of(skin)}

static func exists() -> bool: return FileAccess.file_exists(path)
static func save() -> void:
	if single >= 0: return
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)      # se escribe aparte y se renombra: un corte no daña la partida
	if f == null: return
	f.store_string(JSON.stringify(d)); f.close(); DirAccess.rename_absolute(path + ".tmp", path)
static func load_game() -> bool:
	if not exists(): return false
	var j = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not j is Dictionary or not j.has_all(["mission", "legit", "sup", "upg", "flags", "roster", "picks", "choice", "lost", "saved", "captured", "turns", "done"]): return false
	for k in ["mission", "legit", "sup", "saved", "captured", "choice", "turns"]: j[k] = int(j[k])
	if not j.get("kits") is Array: j.kits = []       # partidas de la 0.5
	for u in j.roster:
		for k in ["uid", "xp", "hurt"]: u[k] = int(u[k])
		u.look = Look.fix(u.look) if u.get("look") is Dictionary else Look.of(u.skin); u.kit = u.get("kit", "") if j.kits.has(u.get("kit", "")) else ""
	j.picks = j.picks.map(func(x): return int(x)); j.mission = clampi(j.mission, 0, R.Missions.LIST.size() - 1); d = j; return true

static func by(uid: int) -> Dictionary:
	for u in d.roster: if u.uid == uid: return u
	return {}
static func face(u: Dictionary) -> String: return "u%d" % u.uid
static func tier(u: Dictionary) -> int: return XP.filter(func(x): return u.xp >= x).size()
static func pending(u: Dictionary) -> bool: return tier(u) > u.perks.size()
static func options(u: Dictionary) -> Array:
	var t: int = u.perks.size() + 1
	return R.PERKS.keys().filter(func(k): return R.PERKS[k][1] == t and R.PERKS[k][0] in [u.cls, ""])
static func ready() -> Array: return d.roster.filter(func(u): return u.hurt == 0)
static func cfg() -> Dictionary:
	if single >= 0: return {"legit": 50, "upg": ["chalecos"] if single > 2 else []}
	return {"squad": d.picks.map(func(x): return by(x).merged({"skin": "u%d" % x}, true)), "legit": d.legit, "upg": d.upg}
static func mission() -> int: return single if single >= 0 else (d.mission if d else 0)

## Completa huecos: siempre hay cuatro disponibles y una enfermera y un explosivista en lista.
static func fill() -> void:
	var names := ["Slp. Wilmer Chaux", "Slp. Dayana Ortiz", "Slp. Óscar Tique", "Slp. Marleny Cuesta", "Slp. Jairo Pushaina", "Slp. Leidy Arboleda"]; var nicks := ["Tábano", "Ceiba", "Guatín", "Marea", "Chirrinche", "Candil"]
	for c in ["asalto", "explosivos", "enfermera", "tirador"]:
		if not ready().any(func(u): return u.cls == c): _recruit(c, names, nicks)
	d.picks = d.picks.filter(func(x): return by(x) and by(x).hurt == 0)
	for c in ["asalto", "explosivos", "enfermera", "tirador", ""]:
		for u in ready():
			if d.picks.size() < 4 and not d.picks.has(u.uid) and (c == "" or u.cls == c and not d.picks.any(func(x): return by(x).cls == c)): d.picks.append(u.uid)
static func _recruit(c: String, names: Array, nicks: Array) -> void:
	var n := 0
	for u in d.roster: n = maxi(n, u.uid + 1)
	var i := (n - 6) % names.size(); var u := _new(n, c, names[i], nicks[i], c); u.xp = mini(d.mission, 4); var r := RandomNumberGenerator.new(); r.randomize(); u.look = Look.roll(r, "f" if i % 2 else "m")
	for k in ["specs", "paint", "camo", "vest", "gun"]: u.look[k] = 0
	if u.look.head == 4: u.look.head = 0
	d.roster.append(u)

## Aplica una victoria. Devuelve líneas para la pantalla de resultados: [frase, datos...].
static func finish(g) -> Array:
	var out := []
	if single >= 0: return out
	d.legit = g.legit; var cap: int = g.units.filter(func(u): return u.state == "captured").size(); var civ: int = g.units.filter(func(u): return u.side == "civ" and (u.state == "evac" or u.npc and u.state == "ok")).size()
	d.captured += cap; d.saved += civ; d.turns += g.turn; var gain: int = 30 + cap * 5 + civ * 5; d.sup += gain; out.append(["+%s suministros", gain])
	for u in d.roster: u.hurt = maxi(0, u.hurt - 1)
	for q in g.units:
		if q.side != "mil": continue
		var u := by(q.uid)
		if q.state == "dead": d.lost.append(q.name); d.roster.erase(u); out.append(["%s murió en combate", q.name]); continue
		var t := tier(u); u.xp += 2 + q.caps
		if tier(u) > t: out.append(["%s asciende a %s", q.nick, RANKS[tier(u)]])
		if (q.state == "down" or q.hp * 2 <= q.max) and not d.upg.has("evacuacion"): u.hurt = 1; out.append(["%s queda en la enfermería una misión", q.nick])
	if g.units.any(func(u): return u.cls == "comandante" and u.state == "captured"): d.flags["tizon"] = true
	if g.units.any(func(u): return u.cls == "contador" and not u.grave): d.flags["libros"] = true
	if g.units.any(func(u): return u.cls == "capataz" and u.state == "captured"): d.flags["capataz"] = true
	d.choice = d.mission if Story.CHOICES.has(d.mission) else -1
	if d.mission < R.Missions.LIST.size() - 1: d.mission += 1
	else: d.done = true
	fill(); save(); return out

static func choose(i: int) -> void:
	var o: Dictionary = Story.choice(d).opts[i]
	d.legit = clampi(d.legit + o.get("legit", 0), 0, 100); d.sup = maxi(0, d.sup + o.get("sup", 0)); if o.has("flag"): d.flags[o.flag] = true
	d.choice = -1; save()
