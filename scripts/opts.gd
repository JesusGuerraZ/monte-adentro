extends RefCounted
## Preferencias guardadas en user://opciones.cfg
static var v := {"calidad": 1, "volumen": 0.8, "completa": false, "velocidad": 1, "dificultad": 1, "guia": true, "auto": true, "cine": 1, "idioma": -1}
static var path := "user://opciones.cfg"
const LANGS := ["es", "en", "pt_BR"]
static func load_all() -> void:
	var c := ConfigFile.new()
	if c.load(path) == OK:
		for k in v: v[k] = c.get_value("o", k, v[k])
	if not v.idioma in [0, 1, 2]: v.idioma = {"es": 0, "pt": 2}.get(OS.get_locale_language(), 1)      # la primera vez, el del sistema
	language()
static func language() -> void: TranslationServer.set_locale(LANGS[v.idioma])
static func save(k: String, x) -> void:
	v[k] = x
	var c := ConfigFile.new()
	for q in v: c.set_value("o", q, v[q])
	c.save(path)
