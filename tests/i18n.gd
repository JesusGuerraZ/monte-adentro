extends SceneTree
## Revisa assets/i18n/text.csv: godot --headless -s tests/i18n.gd
## Si se cambia el CSV hay que importarlo: godot --headless --import
const R = preload("res://scripts/rules.gd")
const Camp = preload("res://scripts/camp.gd")
const Story = preload("res://scripts/story.gd")
const Look = preload("res://scripts/look.gd")
const Hud = preload("res://scripts/hud.gd")
const Opts = preload("res://scripts/opts.gd")
const NICKS := ["Jaguar", "Trueno", "Colibrí", "Cóndor"]
var bad := 0
var rows := {}
func ok(c: bool, t: String) -> void: if not c: bad += 1; print("SCRIPT ERROR: prueba: ", t)
func found(p: String, s: String) -> Array: return RegEx.create_from_string(p).search_all(s).map(func(m): return m.get_string(m.get_group_count()))
func need(x) -> void:                                 # todo texto de x, por anidado que esté, tiene fila
	if x is Dictionary: need(x.values())
	elif x is Array: for y in x: need(y)
	elif x is String and x != "": ok(rows.has(x), "sin fila: " + x)
func _init() -> void:
	var f := FileAccess.open("res://assets/i18n/text.csv", FileAccess.READ); var head := f.get_csv_line()
	ok(Array(head).slice(1) == Opts.LANGS, "encabezado %s" % head)
	while not f.eof_reached():
		var q := f.get_csv_line(); if q.size() == 1 and q[0] == "": continue
		ok(q.size() == 4 and not rows.has(q[0]), "fila mala o repetida: " + q[0]); rows[q[0]] = q
	for k in rows:
		ok(rows[k][1] == k, "el español no es la clave: " + k)
		for i in range(1, 4):
			var t: String = rows[k][i]; var marks := "%[+\\d]*[ds%]|\\[/?\\w[^\\]]*\\]|\\n"
			ok(t.strip_edges() != "", "vacía en %s: %s" % [Opts.LANGS[i - 1], k]); ok(found(marks, t) == found(marks, k), "marcadores en %s: %s" % [Opts.LANGS[i - 1], k])
			ok(t == k or not rows.has(t) or rows[t][i] == t, "se traduciría dos veces en %s: %s" % [Opts.LANGS[i - 1], t])
			TranslationServer.set_locale(Opts.LANGS[i - 1]); ok(TranslationServer.translate(k) == t, "falta importar el CSV (%s): %s" % [Opts.LANGS[i - 1], k])
	# guion, misiones, habilidades y campamento
	for g in [Story.BRIEF, Story.OUTRO, Story.RADIO]: for id in g: for l in g[id]: need(l[1])
	need(Story.INTRO); for c in Story.CHOICES.values(): need([c.who, c.txt]); for o in c.opts: need([o.t, o.note])
	for m in R.Missions.LIST: need([m.name, m.place, m.when, m.foe, m.goal, m.learn])
	for a in R.ABIL.values(): need([a.name, a.desc])
	for p in R.PERKS.values(): need(p.slice(2))
	for p in R.KITS.values() + Camp.UPG.values(): need(p.slice(0, 2))
	for c in R.CLASSES: if c not in ["asalto", "explosivos", "enfermera", "tirador", "contador"]: need(R.NAMES.get(c, c.capitalize()))
	need([Camp.RANKS, Hud.CLASS_NAMES, Look.NAMES, Look.HAIR_N, Look.FIELDS.map(func(x): return x[1])]); for g in Hud.GUIDES.values(): for s in g: need(s.slice(1))
	# archivo histórico: las mismas cifras en los tres idiomas
	for q in Story.MEMORIA:
		need(q.slice(0, 2)); if not rows.has(q[1]): continue
		var nums := func(s: String) -> Array: return found("\\d+", RegEx.create_from_string("(?<=\\d)[.,](?=\\d)").sub(s, "", true))
		for i in [2, 3]: ok(nums.call(rows[q[1]][i]) == nums.call(q[1]), "cifras en %s: %s" % [Opts.LANGS[i - 1], q[0]])
	# lo que el código pide con tr() y las frases que devuelven las reglas
	for n in DirAccess.get_files_at("res://scripts"): if n.ends_with(".gd"): need(found("\\btr\\(\"((?:[^\"\\\\]|\\\\.)+)\"\\)", FileAccess.get_file_as_string("res://scripts/" + n)).map(func(s): return s.c_unescape()))
	need(found("\"([A-ZÁ¡][^\"]*[a-zé][^\"]*)\"", FileAccess.get_file_as_string("res://scripts/rules.gd")).filter(func(s): return not s in NICKS))
	TranslationServer.set_locale("en"); ok(Hud.trn("Enfriamiento: 3") == "Cooldown: 3" and Hud.trn("-5") == "-5" and Hud.trn("Sin humo") == "No smoke", "trn")
	print(rows.size(), " textos  fallos ", bad, "  IDIOMAS ", "OK" if bad == 0 else "MAL"); quit(mini(bad, 1))
