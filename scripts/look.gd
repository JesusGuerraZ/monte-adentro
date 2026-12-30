extends RefCounted
## Apariencia de cada persona: opciones, valores por clase y generación al azar.
const TONES := [0.08, 0.24, 0.40, 0.56, 0.75, 1.0]
const HAIR := {"m": ["", "short01", "short02", "short04", "afro01"], "f": ["", "ponytail0", "rehmanpol", "braid01", "bob01", "short03", "afro01"]}
const HAIR_N := {"": "Rapado", "short01": "Corto", "short02": "Ondulado", "short04": "Peinado atrás", "afro01": "Afro", "ponytail0": "Cola de caballo", "rehmanpol": "Moño", "braid01": "Trenza", "bob01": "Melena", "short03": "Corto"}
const HCOL := ["0d0a09", "24160e", "3d2415", "6a4423", "8d8880"]
const BEARD := ["", "sombra", "bigote", "barba"]
const HEAD := ["casco", "gorra", "pava", "boina", ""]
const CAMO := {"selva": [], "paramo": ["12130f", "3a3b2a", "6f6a4c", "a89f7c"], "noche": ["0a0b0d", "17191d", "272b31", "3b4048"], "liso": ["39402c", "39402c", "3d4430", "3d4430"]}
const VEST := ["4a4f36", "2b2d28", "6b5d3f", "3a4650"]
const GUN := ["", "4b5135", "8a7650", "33383d"]
## Rasgos editables: clave, título y nombres visibles.
const FIELDS := [["face", "Rostro"], ["tone", "Piel"], ["hair", "Peinado"], ["hcol", "Color de pelo"], ["beard", "Barba"], ["head", "Cabeza"], ["specs", "Gafas"], ["paint", "Pintura facial"], ["camo", "Uniforme"], ["vest", "Chaleco"], ["gun", "Arma"]]
const NAMES := {"hcol": ["Negro", "Castaño oscuro", "Castaño", "Claro", "Canoso"], "beard": ["Sin barba", "De varios días", "Bigote", "Barba"], "head": ["Casco", "Gorra", "Pava", "Boina", "Descubierta"], "specs": ["No", "Tácticas", "Formuladas"], "paint": ["No", "Sí"],
	"camo": ["Selva pixelado", "Páramo", "Nocturno", "Verde liso"], "vest": ["Verde", "Negro", "Arena", "Azul gris"], "gun": ["Estándar", "Verde", "Arena", "Gris"]}

static func count(l: Dictionary, k: String) -> int: return {"face": 6, "tone": TONES.size(), "hair": HAIR[l.sex].size()}.get(k, NAMES.get(k, []).size())
static func shown(l: Dictionary, k: String) -> String:
	if k in ["face", "tone"]: return TranslationServer.translate("%d de %d") % [l[k] + 1, count(l, k)]
	return HAIR_N[HAIR[l.sex][l.hair]] if k == "hair" else NAMES[k][l[k]]
static func shown_at(l: Dictionary, k: String, i: int) -> String: var c := l.duplicate(); c[k] = i; return shown(c, k)
static func usable(l: Dictionary, k: String) -> bool: return not (k == "beard" and l.sex == "f")

static func make(sex: String, over := {}) -> Dictionary:
	var l := {"sex": sex, "face": 0, "tone": 2, "hair": 1, "hcol": 0, "beard": 0, "head": 0, "specs": 0, "paint": 0, "camo": 0, "vest": 0, "gun": 0}; l.merge(over, true); return l
static func roll(rng: RandomNumberGenerator, sex := "") -> Dictionary:
	var l := make(sex if sex else ("f" if rng.randf() < 0.4 else "m"))
	for f in FIELDS: l[f[0]] = rng.randi() % count(l, f[0])
	if l.sex == "f": l.beard = 0
	if l.hcol == 4 and rng.randf() < 0.7: l.hcol = 0
	return l
## Repara apariencias de partidas viejas o dañadas.
static func fix(l, sex := "m") -> Dictionary:
	var o := make(sex)
	if l is Dictionary:
		if l.get("sex") in ["m", "f"]: o.sex = l.sex
		for f in FIELDS: if l.get(f[0]) is float or l.get(f[0]) is int: o[f[0]] = clampi(int(l[f[0]]), 0, count(o, f[0]) - 1)
	return o

const CLASS := {"asalto": ["f", {"face": 0, "tone": 2, "hair": 2}], "explosivos": ["m", {"face": 2, "tone": 5, "hair": 1, "beard": 2}], "enfermera": ["f", {"face": 1, "tone": 4, "hair": 1}], "tirador": ["m", {"face": 3, "tone": 1, "hair": 2, "head": 2}],
	"asalto2": ["m", {"face": 5, "tone": 4, "hair": 1}], "tirador2": ["f", {"face": 2, "tone": 3, "hair": 3, "head": 2}]}
static func of(cls: String, id := 0) -> Dictionary:
	if CLASS.has(cls): return make(CLASS[cls][0], CLASS[cls][1])
	var r := RandomNumberGenerator.new(); r.seed = hash(cls) + id * 97
	if cls == "civil0": return make("f", {"face": id % 6, "tone": 3, "hair": 3, "head": 4})
	if cls == "civil1": return make("m", {"face": 4, "tone": 1, "hair": 3, "hcol": 4, "beard": 2, "head": 4, "specs": 2})
	if cls == "contador": return make("m", {"face": 5, "tone": 0, "hair": 3, "beard": 1, "head": 4, "specs": 2})
	var l := roll(r, "m" if cls in ["comandante", "capataz", "sicario"] or r.randf() < 0.7 else "f"); l.specs = 0; l.paint = 0; l.gun = 0
	if cls == "comandante": l.beard = 3; l.face = 4
	if cls == "capataz": l.beard = 2
	return l
