extends CanvasLayer
## Interfaz: menú principal, pausa, opciones, HUD táctico y guía.
const R = preload("res://scripts/rules.gd")
const W = preload("res://scripts/widgets.gd")
const Opts = preload("res://scripts/opts.gd")
const INK := W.INK
const PAPER := W.PAPER
const GOLD := W.GOLD
const RED := W.RED
const GREEN := W.GREEN
const BLUE := W.BLUE
const CLASS_NAMES := {"asalto": "Asalto", "explosivos": "Explosivos", "enfermera": "Enfermera de combate", "tirador": "Tirador", "civil": "Civil"}
const Camp = preload("res://scripts/camp.gd")
const Story = preload("res://scripts/story.gd")
const CampUI = preload("res://scripts/campui.gd")
const GUIDES := {0: [["move", "Mueve a Jaguar", "Pasa el cursor sobre el suelo. Azul cuesta 1 acción; amarillo gasta todo. Haz clic junto a un tronco o una roca."],
	["cover", "Busca los escudos", "El escudo lleno es cobertura completa (-40 al enemigo) y el medio es media (-20). Contorno rojo: estás expuesto."],
	["watch", "Prepara la emboscada", "Aún no te ven. Deja a dos soldados en Vigilancia (el ojo): dispararán a quien se mueva."],
	["shoot", "Dispara", "Haz clic en un enemigo. Verás el porcentaje y qué lo sube o lo baja. Confirma con Espacio."],
	["turn", "Termina el turno", "Cuando no quieras hacer más, pulsa Terminar turno. Luego se mueve el enemigo."],
	["free", "Llega a los rehenes", "Están en el cuarto del fondo. Ponte al lado y pulsa Liberar. Después llévalos a la H."]],
	1: [["disarm", "Limpia el camino", "Ponte al lado de una mina marcada y pulsa Desactivar. Trueno gasta 1 acción; los demás, 2. Mira los turnos que te quedan."]],
	2: [["watch", "Cierra las calles", "Tú defiendes. Ponte tras una cobertura y usa Vigilancia: dispararás cuando entren. Arriba ves en cuántos turnos llega el siguiente grupo."]],
	3: [["sabotage", "Entra sin ruido", "Mientras no te vean, eliges por dónde entrar. Ponte junto a una estación y pulsa Inutilizar. La primera dará la alarma."]],
	4: [["surrender", "Captúralo vivo", "Acércate al contador y usa Intimar rendición. De cerca, flanqueado o solo, cede casi siempre."]],
	5: [["free", "Escolta", "Limpia el camino con la escuadra y mueve después a los civiles, de cobertura en cobertura, hasta la H."]]}
signal ability(name)
signal end_turn
signal pick(id)
signal start
signal confirm
signal cancel
signal cycle(d)

var main
var font := SystemFont.new()
var bold := SystemFont.new()
var root := Control.new()
var game := Control.new()
var over := Control.new()
var cards := VBoxContainer.new()
var bar := HBoxContainer.new()
var enemies := HBoxContainer.new()
var goal: RichTextLabel
var info: RichTextLabel
var tip := Label.new()
var aim_box := PanelContainer.new()
var aim_txt: RichTextLabel
var aim_title: RichTextLabel
var dial: Control
var aim_btn := Button.new()
var arrows := HBoxContainer.new()
var end_btn := Button.new()
var strip := Control.new()
var strip_t := -1.0
var strip_txt := ""
var strip_c := GOLD
var card_tip := PanelContainer.new()
var card_tip_txt: RichTextLabel
var ctx: Array[Button] = []
var radio := PanelContainer.new()
var radio_txt: RichTextLabel
var radio_pic := TextureRect.new()
var guide_box := PanelContainer.new()
var guide_txt: RichTextLabel
var guide_i := 0
var gsteps: Array = []
var ui: Control
var bar_t := ColorRect.new()
var bar_b := ColorRect.new()
var vig := ColorRect.new()
var vig_a := 0.0
var fader := ColorRect.new()
var card := Control.new()
var card_v := {}
var loading: Control
var screen: Control
var pause: Control
var panel: Control
var portraits := {}
var floats: Array = []
var card_nodes := {}
var radio_q: Array = []
var radio_t := 0.0
var bar_sig := ""
var clock := 0.0
var danger := 0.0

# ---------- piezas ----------
func style(c: Color, border := Color.TRANSPARENT, left := 0, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.border_color = border; s.border_width_left = left; s.set_content_margin_all(pad); s.corner_radius_bottom_right = 14; s.corner_radius_top_right = 2; s.shadow_color = Color(0, 0, 0, 0.3); s.shadow_size = 7
	return s
func rich(size := 17, w := 0) -> RichTextLabel:
	var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.scroll_active = false; r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; r.custom_minimum_size.x = w
	r.add_theme_font_size_override("normal_font_size", size); r.add_theme_font_size_override("bold_font_size", size); r.add_theme_font_override("bold_font", bold); r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
func btn(b: Button, txt: String, size := 18, primary := false) -> Button:
	b.text = txt; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", size); b.add_theme_font_override("font", bold); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base := GOLD if primary else Color(INK, 0.92)
	for q in [["normal", base], ["hover", base.lightened(0.22) if primary else Color("2c3426")], ["pressed", base.darkened(0.25)], ["disabled", Color(INK, 0.5)], ["hover_pressed", base]]: b.add_theme_stylebox_override(q[0], style(q[1], GOLD, 0 if primary else 3, 10))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, INK if primary else PAPER)
	b.add_theme_color_override("font_disabled_color", Color(PAPER, 0.3))
	b.mouse_entered.connect(func(): if main and not b.disabled: main.sfx.hit("ui", -18, 1.5))
	return b
func place(c: Control, preset: int, o: Rect2, parent: Control = null) -> Control:
	c.set_anchors_preset(preset); c.offset_left = o.position.x; c.offset_top = o.position.y; c.offset_right = o.end.x; c.offset_bottom = o.end.y; (parent if parent else game).add_child(c); return c
func boxed(inner: Control, preset: int, o: Rect2, border := GOLD) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", style(Color(INK, 0.84), border, 4)); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(inner); place(p, preset, o); return p

func _ready() -> void:
	for f in [font, bold]: f.font_names = PackedStringArray(["Avenir Next Condensed", "Bahnschrift", "Roboto Condensed", "Arial Narrow", "Arial"])
	font.font_weight = 500; bold.font_weight = 800
	var th := Theme.new(); th.default_font = font; th.default_font_size = 17; th.set_color("default_color", "RichTextLabel", PAPER); th.set_color("font_color", "Label", PAPER); root.theme = th
	for c in [root, game, over, strip]: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root); root.add_child(over); root.add_child(game); over.draw.connect(_draw_over); game.visible = false
	goal = rich(17, 290); boxed(goal, Control.PRESET_TOP_LEFT, Rect2(24, 22, 322, 10))
	info = rich(17, 200); boxed(info, Control.PRESET_TOP_RIGHT, Rect2(-252, 22, 228, 10))
	cards.add_theme_constant_override("separation", 7); cards.alignment = BoxContainer.ALIGNMENT_END; place(cards, Control.PRESET_BOTTOM_LEFT, Rect2(24, -460, 220, 436))
	bar.add_theme_constant_override("separation", 7); bar.alignment = BoxContainer.ALIGNMENT_CENTER; place(bar, Control.PRESET_CENTER_BOTTOM, Rect2(-420, -100, 840, 78))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; tip.visible = false; game.add_child(tip)
	card_tip.add_theme_stylebox_override("panel", style(Color(INK, 0.95), GOLD, 4, 12)); card_tip_txt = rich(16, 300); card_tip.add_child(card_tip_txt); card_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE; card_tip.visible = false; game.add_child(card_tip)
	btn(end_btn, "Terminar turno", 19); end_btn.pressed.connect(func(): end_turn.emit()); place(end_btn, Control.PRESET_BOTTOM_RIGHT, Rect2(-250, -86, 226, 62))
	enemies.alignment = BoxContainer.ALIGNMENT_END; enemies.add_theme_constant_override("separation", 7); place(enemies, Control.PRESET_BOTTOM_RIGHT, Rect2(-640, -172, 616, 74))
	# panel de puntería
	aim_box.add_theme_stylebox_override("panel", style(Color(INK, 0.93), GOLD, 4, 18)); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); aim_title = rich(20, 264); dial = W.Dial.new(bold); dial.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; aim_txt = rich(16, 264)
	for d in [-1, 1]: var a := btn(Button.new(), "◀  Anterior" if d < 0 else "Siguiente  ▶", 14); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; a.pressed.connect(func(): cycle.emit(d)); arrows.add_child(a)
	btn(aim_btn, "Confirmar   ·   Espacio", 19, true); aim_btn.custom_minimum_size.y = 50; aim_btn.pressed.connect(func(): confirm.emit()); var cb := btn(Button.new(), "Cancelar   ·   Esc", 15); cb.pressed.connect(func(): cancel.emit())
	for c in [aim_title, dial, aim_txt, arrows, aim_btn, cb]: v.add_child(c)
	aim_box.add_child(v); place(aim_box, Control.PRESET_CENTER_RIGHT, Rect2(-326, -260, 302, 10)); aim_box.visible = false
	# radio
	radio.add_theme_stylebox_override("panel", style(Color(INK, 0.9), GOLD, 4, 10)); radio.mouse_filter = Control.MOUSE_FILTER_IGNORE; var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); radio_pic.custom_minimum_size = Vector2(76, 76); radio_pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; radio_pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	radio_txt = rich(18, 430); h.add_child(radio_pic); h.add_child(radio_txt); radio.add_child(h); place(radio, Control.PRESET_CENTER_TOP, Rect2(-280, 22, 560, 96)); radio.visible = false
	guide_txt = rich(16, 290); guide_box.add_theme_stylebox_override("panel", style(Color("23402f", 0.94), GREEN, 4)); var gv := VBoxContainer.new(); gv.add_child(guide_txt); var sk := btn(Button.new(), "Omitir guía", 13); sk.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; sk.pressed.connect(func(): Opts.save("guia", false); guide_i = 99); gv.add_child(sk); guide_box.add_child(gv); place(guide_box, Control.PRESET_TOP_LEFT, Rect2(24, 190, 322, 10))
	for i in 3: var c := btn(Button.new(), "", 16, true); c.visible = false; game.add_child(c); ctx.append(c)
	for c in [cards, bar, enemies, h, v, gv]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# capas de cine: viñeta de daño, franjas y fundido
	var vm := ShaderMaterial.new(); vm.shader = Shader.new(); vm.shader.code = "shader_type canvas_item; uniform float a = 0.0; uniform vec3 c = vec3(0.55, 0.03, 0.0); void fragment() { vec2 p = (UV - 0.5) * vec2(1.0, 0.92); float d = smoothstep(0.28, 0.66, length(p)); COLOR = vec4(c, d * a); }"; vig.material = vm
	for c in [vig, bar_t, bar_b, fader, card]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(c)
	for c in [vig, fader, card]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in [bar_t, bar_b, fader]: c.color = Color.BLACK
	bar_t.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); bar_b.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); fader.modulate.a = 0; card.draw.connect(_draw_card)
	root.move_child(vig, 0); ui = CampUI.new(self); root.add_child(ui)
	game.add_child(strip); strip.draw.connect(_draw_strip)
	loading = ColorRect.new(); loading.color = INK; loading.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(loading); var l := Label.new(); var fact: Array = Story.MEMORIA[1 + randi() % (Story.unlocked(Camp.d) - 1)]; l.text = "%s\n\n%s\n" % [tr(fact[0]), tr(fact[1])]; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", 25); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.set_anchors_preset(Control.PRESET_CENTER); l.offset_left = -430; l.offset_right = 430; l.offset_top = -110; loading.add_child(l)

# ---------- menús ----------
func _backdrop(solid := false) -> Control:
	var s := Control.new(); s.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(s)
	var g := Gradient.new(); g.colors = PackedColorArray([Color(INK, 0.96), Color(INK, 0.55 if solid else 0.0)]); g.offsets = PackedFloat32Array([0.12, 0.7]); var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 512; gt.height = 4
	var bg := TextureRect.new(); bg.texture = gt; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; s.add_child(bg); return s
func _menu(parent: Control, items: Array) -> VBoxContainer:
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 6); parent.add_child(v)
	for i in items.size(): var it := W.Item.new(bold, items[i][0], 0.15 + i * 0.07, i == 0); it.fired.connect(func(): main.sfx.hit("ui"); items[i][1].call()); it.focus_entered.connect(func(): main.sfx.hit("ui", -16, 1.4)); v.add_child(it)
	return v
func unload() -> void:
	if loading: var tw0 := create_tween(); var l := loading; loading = null; tw0.tween_property(l, "modulate:a", 0.0, 0.7); tw0.tween_callback(l.queue_free)

## Las licencias MIT y CC BY piden que el aviso viaje con el juego. Detalle y enlaces: CREDITOS.md.
const CREDITS := """[b]Animación[/b]
Captura de movimiento de Microsoft Rocketbox (MIT). Clips de la Universal Animation Library de Quaternius (CC0).

[b]Armas[/b]
"Assault Rifle" y "Sniper Rifle" de vinish.dev (vinish.dev/free-3d-models), CC BY 4.0 (creativecommons.org/licenses/by/4.0), modificados. Fusil de cerrojo de Poly Haven (CC0).

[b]Personas y escenario[/b]
MakeHuman, Grab3D y Poly Haven (CC0).

[b]Sonido y música[/b]
The Free Firearm Sound Library, Fantozzi, Owlish Media, Juhani Junkala, kyles, Clément_Baudet, felix.blume y otros autores de OpenGameArt y Freesound (CC0).

[b]Motor[/b]
Godot Engine (MIT), godotengine.org/license.

[b]Aviso de Microsoft Rocketbox[/b]
MIT License

Copyright (c) 2020 Microsoft

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the “Software”), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE."""

func title_screen() -> void:
	unload()
	screen = _backdrop(); root.move_child(screen, 2)
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 90; v.offset_right = 640; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 14); screen.add_child(v)
	var t := Label.new(); t.text = "MONTE\nADENTRO"; t.add_theme_font_override("font", bold); t.add_theme_font_size_override("font_size", 112); t.add_theme_constant_override("line_spacing", -36); v.add_child(t)
	var flag := HBoxContainer.new(); flag.add_theme_constant_override("separation", 0); v.add_child(flag)
	for q in [["e8b923", 210], ["1f3f8f", 105], ["b3261e", 105]]: var r := ColorRect.new(); r.color = Color(q[0]); r.custom_minimum_size = Vector2(0, 6); flag.add_child(r); create_tween().tween_property(r, "custom_minimum_size:x", q[1], 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var d := rich(19, 500); d.text = "Acto I. Seis misiones en una provincia que todos se disputan. Beta 0.8"; v.add_child(d)
	var it := []
	if Camp.exists(): it.append(["Continuar campaña", func(): main.go("hub")])
	it.append(["Nueva campaña", func(): if Camp.exists(): confirm_new() else: main.new_campaign()])
	it.append_array([["Misiones sueltas", func(): show_panel("sueltas")], ["Cómo se juega", func(): show_panel("ayuda")], ["Opciones", func(): show_panel("opciones")], ["Créditos", func(): show_panel("creditos")], ["Salir", func(): get_tree().quit()]])
	_menu(v, it)
	var f := rich(14, 460); f.text = "[color=#a9a288]Obra de ficción. Las facciones y personas no representan a grupos ni individuos reales.[/color]"; v.add_child(f)

func toggle_pause() -> void:
	if panel: close_panel(); return
	if pause: var p := pause; pause = null; get_tree().paused = false; game.visible = true; p.queue_free(); return
	get_tree().paused = true; game.visible = false; pause = _backdrop(true); pause.process_mode = Node.PROCESS_MODE_ALWAYS
	var v := VBoxContainer.new(); v.set_anchors_preset(Control.PRESET_LEFT_WIDE); v.offset_left = 90; v.offset_right = 600; v.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_theme_constant_override("separation", 20); pause.add_child(v)
	var t := Label.new(); t.text = "Pausa"; t.add_theme_font_override("font", bold); t.add_theme_font_size_override("font_size", 72); v.add_child(t)
	_menu(v, [["Continuar", toggle_pause], ["Cómo se juega", func(): show_panel("ayuda")], ["Opciones", func(): show_panel("opciones")], ["Reiniciar misión", func(): main.go("deploy")], ["Menú principal", func(): main.go("title")]])

func confirm_new() -> void:
	show_panel("nueva")

func close_panel() -> void:
	if panel: var p := panel; panel = null; var tw := create_tween(); tw.tween_property(p, "position:x", p.position.x + 60, 0.14); tw.parallel().tween_property(p, "modulate:a", 0.0, 0.14); tw.tween_callback(p.queue_free)

func show_panel(kind: String) -> void:
	close_panel()
	var p := PanelContainer.new(); panel = p; p.process_mode = Node.PROCESS_MODE_ALWAYS; p.add_theme_stylebox_override("panel", style(Color(INK, 0.95), GOLD, 4, 30)); p.set_anchors_preset(Control.PRESET_CENTER_RIGHT); p.offset_left = -760; p.offset_right = -90; p.offset_top = -372; p.offset_bottom = 372; p.grow_vertical = Control.GROW_DIRECTION_BOTH; root.add_child(p)
	p.modulate.a = 0; var tw := create_tween(); tw.tween_property(p, "modulate:a", 1.0, 0.2); tw.parallel().tween_property(p, "position:x", p.position.x, 0.25).from(p.position.x + 70).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 9); p.add_child(v); var t := Label.new(); t.add_theme_font_override("font", bold); t.add_theme_font_size_override("font_size", 38); t.text = {"opciones": "Opciones", "ayuda": "Cómo se juega", "sueltas": "Misiones sueltas", "nueva": "¿Empezar de nuevo?", "creditos": "Créditos"}[kind]; v.add_child(t)
	if kind == "nueva":
		var r := rich(20, 560); r.text = "Tu campaña guardada se reemplazará por una nueva."; v.add_child(r); var y := btn(Button.new(), "Empezar una campaña nueva", 20); y.custom_minimum_size.y = 56; y.pressed.connect(func(): main.new_campaign()); v.add_child(y)
	elif kind == "creditos":
		var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(sc); var r := rich(16, 590); sc.add_child(r); r.text = "\n\n".join(Array(CREDITS.split("\n\n")).map(func(q): return tr(q)))
	elif kind == "sueltas":
		var r := rich(17, 560); r.text = "Juega cualquier misión sin afectar tu campaña."; v.add_child(r)
		for i in R.Missions.LIST.size(): var m: Dictionary = R.Missions.LIST[i]; var y := btn(Button.new(), "%d.  %s\n%s" % [i + 1, tr(m.name), tr(m.goal)], 16); y.alignment = HORIZONTAL_ALIGNMENT_LEFT; y.custom_minimum_size.y = 62; y.pressed.connect(func(): Camp.single = i; main.go("deploy")); v.add_child(y)
	elif kind == "opciones":
		_choice(v, "Idioma", "idioma", ["Español", "English", "Português"], func(_i): Opts.language(); if main.started: main._sync())
		_choice(v, "Calidad gráfica", "calidad", ["Baja", "Media", "Alta"], func(i): Opts.save("auto", false); main.world.quality(i))
		_choice(v, "Dificultad (próxima misión)", "dificultad", ["Recluta", "Soldado", "Veterano"], func(_i): pass)
		_choice(v, "Velocidad de las animaciones", "velocidad", ["Cine", "Normal", "Rápida"], func(_i): pass)
		_choice(v, "Cámara de cine", "cine", ["Nunca", "Momentos clave", "Siempre"], func(_i): pass)
		_choice(v, "Pantalla", "completa", ["Ventana", "Completa"], func(i): main.fullscreen(i == 1))
		_choice(v, "Guía para nuevos jugadores", "guia", ["No", "Sí"], func(i): if i: guide_i = 0)
		var l := Label.new(); l.text = "Volumen"; v.add_child(l); var s := HSlider.new(); s.max_value = 1; s.step = 0.05; s.value = Opts.v.volumen; s.custom_minimum_size.y = 26; s.value_changed.connect(func(x): Opts.save("volumen", x); main.volume(x); main.sfx.hit("ui")); v.add_child(s)
	else:
		for q in [["move", "Moverse", "Clic en el suelo. Azul: 1 acción. Amarillo: todas."], ["hunker", "Cubrirse", "Un escudo lleno resta 40 a la puntería enemiga; medio, 20. Si te rodean, no sirve."], ["shoot", "Disparar", "Clic en el enemigo. Dispararle por un lado sin cobertura casi siempre da crítico."], ["overwatch", "Vigilancia", "El soldado espera y dispara al primero que se mueva."], ["surrender", "Intimar rendición", "Funciona mejor si está herido, rodeado o solo. Vale más que abatirlo."], ["disarm", "Minas", "Trueno las ve a 4 casillas. Los demás, solo cuando ya están al lado."], ["evac", "Salir", "Lleva a los rehenes a la H y pulsa Evacuar."]]:
			var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 18); var ic := Control.new(); ic.custom_minimum_size = Vector2(40, 40); ic.draw.connect(func(): W.Icons.glyph(ic, q[0], Rect2(3, 3, 34, 34), GOLD, 2.4)); h.add_child(ic); var r := rich(17, 530); r.text = "[b]%s[/b]\n[color=#cfc7ae]%s[/color]" % [tr(q[1]), tr(q[2])]; h.add_child(r); v.add_child(h)
		var c := rich(15, 580); c.text = "[color=#a9a288]Cámara: WASD, Q/E para girar, rueda para acercar.   Tab: otro soldado.   1-9: habilidades.[/color]"; v.add_child(c)
	var b := btn(Button.new(), "Listo", 19, true); b.custom_minimum_size = Vector2(150, 46); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.pressed.connect(func(): close_panel()); v.add_child(b)

func _choice(v: Control, label: String, key: String, names: Array, f: Callable) -> void:
	var l := Label.new(); l.text = label; v.add_child(l); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h); var bs := []
	for i in names.size():
		var b := btn(Button.new(), names[i], 17); b.custom_minimum_size = Vector2(126, 42); h.add_child(b); bs.append(b)
		b.pressed.connect(func(): Opts.save(key, i if key in ["calidad", "dificultad", "velocidad", "cine", "idioma"] else i == 1); f.call(i); main.sfx.hit("ui"); for k in bs.size(): _lit(bs[k], k == i))
	for k in bs.size(): _lit(bs[k], k == int(Opts.v[key]))
func _lit(b: Button, on: bool) -> void: btn_style(b, on)
func btn_style(b: Button, on: bool) -> void:
	b.add_theme_stylebox_override("normal", style(GOLD if on else Color("262d21"), GOLD, 0, 8)); b.add_theme_color_override("font_color", INK if on else PAPER); b.add_theme_stylebox_override("hover", style(GOLD.lightened(0.2) if on else Color("3a4431"), GOLD, 0, 8)); b.add_theme_color_override("font_hover_color", INK if on else PAPER)

func playing(on: bool) -> void:
	game.visible = on
	if on: game.modulate.a = 0; create_tween().tween_property(game, "modulate:a", 1.0, 0.6)

func end_screen(win: bool, g) -> void:
	playing(false); screen = ui; ui.results(win, g, Camp.finish(g) if win else [])

# ---------- cine ----------
func bars(on: bool) -> void:
	var tw := create_tween().set_parallel().set_ignore_time_scale(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); var h := 82.0 if on else 0.0
	tw.tween_property(bar_t, "offset_bottom", h, 0.3); tw.tween_property(bar_b, "offset_top", -h, 0.3)
	if game.visible: tw.tween_property(game, "modulate:a", 0.0 if on else 1.0, 0.2)
func fade(a: float, t := 0.35) -> void: var tw := create_tween().set_ignore_time_scale(true); tw.tween_property(fader, "modulate:a", a, t); await tw.finished
func pain(k: float) -> void: vig_a = maxf(vig_a, minf(k, 0.8))
func clear_card() -> void: card_v = {}; card.queue_redraw()
func title_card(a: String, b: String, c := "") -> void: card_v = {"a": tr(a), "b": tr(b), "c": tr(c), "t": 0.0}
func _draw_card() -> void:
	if card_v.is_empty(): return
	var t: float = card_v.t; var k := 1 - pow(1 - clampf(t * 2.2, 0, 1), 3); var o := k * clampf((4.6 - t) * 2.0, 0, 1); var p := Vector2(96 + (1 - k) * -50, card.size.y - 236)
	card.draw_rect(Rect2(p + Vector2(-20, -62), Vector2(6, 124 * k)), Color(GOLD, o))
	for q in [[font, Vector2(0, -44), card_v.a, 20, GOLD], [bold, Vector2(0, 14), card_v.b, 58, PAPER], [font, Vector2(0, 50), card_v.c, 23, PAPER]]: card.draw_string_outline(q[0], p + q[1], q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, q[3], 8, Color(INK, o * 0.8)); card.draw_string(q[0], p + q[1], q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, q[3], Color(q[4], o))

# ---------- avisos ----------
## Las reglas entregan "Frase: 3" con el número puesto; en el CSV la frase lleva %d.
static func trn(s: String) -> String: var p := s.split(": "); return TranslationServer.translate(p[0] + ": %d") % int(p[1]) if p.size() == 2 and p[1].is_valid_int() else String(TranslationServer.translate(s))
func say(id, who: String, txt: String) -> void: radio_q.append([id, tr(who), tr(txt)])
func flash(txt: String, c := PAPER) -> void: strip_txt = tr(txt); strip_c = c; strip_t = 0.0
func floater(pos: Vector3, txt: String, c := PAPER) -> void: floats.append({"p": pos + Vector3(randf_range(-0.15, 0.15), 0, 0), "x": trn(txt), "c": c, "t": 0.0})
func guide(ev: String) -> void:
	if guide_i < gsteps.size() and Opts.v.guia:
		var k: int = -1
		for i in range(guide_i, gsteps.size()): if gsteps[i][0] == ev: k = i; break
		if k == guide_i or (k > guide_i and ev in ["shoot", "turn", "free"]): guide_i = k + 1; main.sfx.hit("good", -14); guide_box.modulate = Color(1.6, 1.6, 1.6); create_tween().tween_property(guide_box, "modulate", Color.WHITE, 0.5)

func cursor(lines: Array) -> void:                  # [[texto, color], ...] junto al puntero
	tip.set_meta("l", lines.map(func(l): return [tr(l[0]), l[1]]))

func _process(dt: float) -> void:
	clock += dt; vig_a = move_toward(vig_a, danger * (0.28 + 0.1 * sin(clock * 5)), dt * 0.9); vig.material.set_shader_parameter("a", vig_a)
	if card_v.size(): card_v.t += dt / maxf(0.1, Engine.time_scale); card.queue_redraw(); if card_v.t > 4.7: clear_card()
	if main == null or main.sfx == null: return
	for f in floats: f.t += dt
	floats = floats.filter(func(f): return f.t < 1.6); over.queue_redraw()
	if strip_t >= 0: strip_t += dt; strip.queue_redraw(); if strip_t > 1.7: strip_t = -1.0
	if radio_t > 0: radio_t -= dt; radio_txt.visible_ratio = minf(1, radio_txt.visible_ratio + dt * 1.6)
	elif radio.visible: radio.visible = false
	if radio_t <= 0 and radio_q.size() and screen == null:
		var q = radio_q.pop_front(); radio_pic.texture = portraits.get(q[0]); radio_txt.text = "[color=#f0b32e][b]%s[/b][/color]\n%s" % [q[1], q[2]]; radio_txt.visible_ratio = 0; radio.visible = true; radio_t = 2.4 + q[2].length() * 0.04; radio.modulate.a = 0; create_tween().tween_property(radio, "modulate:a", 1.0, 0.2); main.sfx.hit("ui", -8, 0.6)
	guide_box.visible = Opts.v.guia and guide_i < gsteps.size()
	if guide_box.visible: guide_txt.text = "[color=#9cc75c]%s[/color]\n[b]%s[/b]\n%s" % [tr("Guía %d de %d") % [guide_i + 1, gsteps.size()], tr(gsteps[guide_i][1]), tr(gsteps[guide_i][2])]
	end_btn.modulate = Color.WHITE.lerp(Color(1.5, 1.3, 0.8), 0.5 + 0.5 * sin(clock * 5)) if end_btn.has_meta("hot") and end_btn.get_meta("hot") else Color.WHITE
	# explicación de la habilidad señalada
	var hot = null
	for b in bar.get_children(): if b.over and not b.is_queued_for_deletion(): hot = b
	card_tip.visible = hot != null and main.act == ""
	if card_tip.visible:
		var d: Dictionary = R.ABIL[hot.id]; var why: String = hot.get_meta("why"); var n: int = main.g.cost(main.g.units[main.sel], hot.id) if main.sel >= 0 else d.cost; var c: String = ["Gratis", "1 acción", "2 acciones"][n]
		card_tip_txt.text = "[b]%s[/b]   [color=#f0b32e]%s[/color]\n%s%s" % [tr(d.name), tr(c), tr(d.desc), "\n[color=#e2573a]%s[/color]" % trn(why) if why else ""]; card_tip.reset_size(); card_tip.position = Vector2(hot.global_position.x + 33 - card_tip.size.x / 2, bar.global_position.y - card_tip.size.y - 14)
	_context()

func _context() -> void:                            # botones flotantes sobre el objeto
	var acts := []
	if main and main.started and not main.busy and main.sel >= 0 and main.act == "" and screen == null:
		var u: Dictionary = main.g.units[main.sel]
		if u.state == "ok":
			if u.side == "mil" and main.g.why_not(u, "sabotage") == "": acts.append(["sabotage", "Inutilizar", main.world.at(main.g.points[main.g.adjacent_point(u)][0], 1.9)])
			if u.side == "mil" and main.g.why_not(u, "free") == "": acts.append(["free", "Liberar", main.world.at(main.g.adjacent_tied(u).pos, 2.3)])
			if u.side == "mil" and main.g.abilities(u).has("disarm") and main.g.why_not(u, "disarm") == "": acts.append(["disarm", "Desactivar", main.world.at(main.g.adjacent_mine(u), 1.3)])
			if main.g.why_not(u, "evac") == "": acts.append(["evac", "Evacuar", main.world.at(u.pos, 2.9)])
	for i in 3:
		var b := ctx[i]; b.visible = i < acts.size() and not main.cam.is_position_behind(acts[i][2])
		if not b.visible: continue
		b.text = acts[i][1]; b.reset_size(); b.position = main.cam.unproject_position(acts[i][2]) - b.size / 2 + Vector2(0, sin(clock * 4) * 4)
		if b.get_meta("a", "") != acts[i][0]: 
			b.set_meta("a", acts[i][0])
			for c in b.pressed.get_connections(): b.pressed.disconnect(c.callable)
			var a: String = acts[i][0]; b.pressed.connect(func(): main.press(a); main.confirm())

func _draw_strip() -> void:
	if strip_t < 0: return
	var k := 1 - pow(1 - clampf(strip_t * 4, 0, 1), 3); var o := clampf((1.7 - strip_t) * 3.5, 0, 1); var w := strip.size.x; var y := 176.0; var hh := 74.0 * k
	strip.draw_rect(Rect2(0, y - hh / 2, w, hh), Color(INK, 0.86 * o)); strip.draw_rect(Rect2(w / 2 - w / 2 * k, y - hh / 2, w * k, 3), Color(strip_c, o)); strip.draw_rect(Rect2(w / 2 - w / 2 * k, y + hh / 2 - 3, w * k, 3), Color(strip_c, o))
	var tw := bold.get_string_size(strip_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x; strip.draw_string(bold, Vector2(w / 2 - tw / 2 + (1 - k) * 90 - strip_t * 8, y + 16), strip_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(strip_c, o * k))

func _draw_over() -> void:
	if main == null or main.snap.is_empty() or screen != null or not main.started: return
	var cam: Camera3D = main.cam; var close: bool = main.shoulder.size() > 0
	for u in main.snap:
		if not main.shown(u) or u.state in ["dead", "evac", "captured"] or not main.rigs.has(u.id): continue
		if close and u.id != main.tgt: continue
		var w: Vector3 = main.rigs[u.id].global_position + Vector3.UP * (1.5 if u.state != "ok" else (1.75 if main.rigs[u.id].low > 0.6 else 2.12)); if cam.is_position_behind(w): continue
		var p := cam.unproject_position(w); if not Rect2(Vector2.ZERO, over.size).grow(80).has_point(p): continue
		var c := RED if u.side == "gue" else (GREEN if u.side == "mil" else BLUE); if u.state == "down": c = GOLD
		var n: int = u.max; var pw := 8.0; var x := p.x - n * pw / 2; var hot: bool = u.id == main.sel or u.id == main.tgt or u.id == main.hot
		over.draw_rect(Rect2(x - 3, p.y - 3, n * pw + 5, 11), Color(INK, 0.9)); if hot: over.draw_rect(Rect2(x - 4, p.y - 4, n * pw + 7, 13), c, false, 1.5)
		for i in n:
			var cc := c if i < u.hp else Color(c, 0.14)
			if u.id == main.tgt and main.preview > 0 and i < u.hp and i >= u.hp - main.preview: cc = c.lerp(Color.WHITE, 0.5 + 0.5 * sin(clock * 9))
			over.draw_rect(Rect2(x + i * pw, p.y, pw - 1.5, 5), cc)
		if u.id == main.sel: var by := p.y - 13 + sin(clock * 5) * 3; over.draw_colored_polygon(PackedVector2Array([Vector2(p.x - 9, by - 11), Vector2(p.x + 9, by - 11), Vector2(p.x, by)]), GOLD)
		var tag := ""
		if u.state == "tied": tag = "Rehén"
		elif u.state == "down": tag = tr("%d turnos") % u.bleed if u.bleed > 0 else "Estable"
		elif u.supp_by >= 0: tag = "Suprimido"
		elif u.ow: tag = "Vigila"
		elif u.side == "gue" and not u.active: tag = "Sin alertar"
		if tag: _text(Vector2(p.x, p.y + 23), tr(tag), 13, Color(PAPER, 0.9))
		if u.side != "civ" and u.state == "ok" and (hot or not meta_hid()): _shield(Vector2(x - 14, p.y + 1), main.cover_icon(u), c)
	for f in floats:
		var w: Vector3 = f.p + Vector3.UP * (0.9 * (1 - pow(1 - minf(1, f.t), 3))); if cam.is_position_behind(w): continue
		var pop := 1.0 + 0.7 * maxf(0, 1 - f.t * 7); _text(cam.unproject_position(w), f.x, int(27 * pop), Color(f.c, clampf((1.6 - f.t) * 2.5, 0, 1)), true)
	if tip.has_meta("l") and not main.busy and main.act == "":       # tarjeta junto al cursor
		var ls: Array = tip.get_meta("l")
		if ls.size():
			var m := over.get_local_mouse_position() + Vector2(22, 18); var wd := 0.0; for l in ls: wd = maxf(wd, font.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
			m = m.min(over.size - Vector2(wd + 40, ls.size() * 22 + 24)); over.draw_rect(Rect2(m, Vector2(wd + 24, ls.size() * 22 + 12)), Color(INK, 0.9)); over.draw_rect(Rect2(m, Vector2(3, ls.size() * 22 + 12)), ls[0][1])
			for i in ls.size(): over.draw_string(font, m + Vector2(13, 23 + i * 22), ls[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ls[i][1])
func meta_hid() -> bool: return main.meta.get("hid", false)

func _shield(p: Vector2, cv: int, c: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(-7, -8), p + Vector2(7, -8), p + Vector2(7, 2), p + Vector2(0, 10), p + Vector2(-7, 2)]); var ring := pts + PackedVector2Array([pts[0]])
	if cv == 0: over.draw_polyline(ring, Color(RED, 0.95), 1.8, true); return
	over.draw_colored_polygon(pts, INK); over.draw_colored_polygon(pts if cv == 40 else PackedVector2Array([p + Vector2(-7, 0), p + Vector2(7, 0), p + Vector2(7, 2), p + Vector2(0, 10), p + Vector2(-7, 2)]), c); over.draw_polyline(ring, PAPER, 1.2, true)
func _text(p: Vector2, s: String, size: int, c: Color, b := false) -> void:
	var f := bold if b else font; var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	over.draw_string_outline(f, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(INK, c.a)); over.draw_string(f, p - Vector2(w / 2, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)

# ---------- estado táctico ----------
func build_cards(units: Array) -> void:
	for c in cards.get_children(): cards.remove_child(c); c.queue_free()
	card_nodes = {}; bar_sig = ""
	for u in units:
		if u.side == "gue": continue
		var c := W.Card.new(bold); c.tex = portraits.get(u.skin); if u.side == "civ": c.custom_minimum_size.y = 40
		c.fired.connect(func(): pick.emit(u.id)); cards.add_child(c); card_nodes[u.id] = c

func refresh(g, snap: Array, meta: Dictionary, sel: int, idle: bool) -> void:
	for id in card_nodes: var c: Control = card_nodes[id]; var u: Dictionary = snap[id]; c.u = u; c.on = id == sel; c.mine = meta.side == "mil"; c.visible = u.state != "tied" and (u.side == "mil" or u.state in ["ok", "evac"])
	goal.text = "[b]%s[/b]" % tr(g.m.name)
	for q in g.goals(): var ok: bool = q[2] > 0 and q[1] >= q[2]; goal.text += "\n[color=%s]%s  %s%s[/color]" % ["#9cc75c" if ok else "#f1e9d2", "✓" if ok else "›", trn(q[0]), "  %d/%d" % [q[1], q[2]] if q[2] else ""]
	if meta.hid: goal.text += "\n[color=#7fcbe8]%s[/color]" % tr("Ocultos: tu primer disparo será emboscada")
	if meta.reinf > 0: goal.text += "\n[color=#e2573a][b]%s[/b][/color]" % (tr("Refuerzos enemigos en %d turno(s)") % maxi(1, meta.reinf - meta.turn + 1))
	info.text = "%s  [b]%d[/b]\n%s  [b][color=%s]%d[/color][/b]" % [tr("Turno"), meta.turn, tr("Legitimidad"), "#9cc75c" if meta.legit >= 50 else "#e2573a", meta.legit]
	var left := snap.filter(func(u): return u.side == "mil" and u.state == "ok" and u.ap > 0).size()
	end_btn.disabled = not idle; end_btn.text = tr("Terminar turno") + ("\n" + tr("%d con acciones") % left if left and idle else ""); end_btn.add_theme_font_size_override("font_size", 17); end_btn.set_meta("hot", idle and left == 0)
	bar.modulate.a = 1.0 if idle else 0.35; enemies.visible = idle
	if sel < 0 or not idle: return
	var u: Dictionary = g.units[sel]; var ab: Array = g.abilities(u); var sig := str(sel) + str(ab)
	if sig != bar_sig:
		bar_sig = sig; for c in bar.get_children(): bar.remove_child(c); c.queue_free()
		for i in ab.size(): var b := W.Tile.new(bold); b.id = ab[i]; b.key = str(i + 1); b.appear = -i * 0.12; b.accent = GREEN if ab[i] in ["surrender", "heal", "free", "evac", "disarm", "sabotage"] else GOLD; b.fired.connect(func(): ability.emit(ab[i])); bar.add_child(b)
	for b in bar.get_children():
		var why: String = g.why_not(u, b.id); b.set_meta("why", why); b.off = why != ""; b.on = main.act == b.id; b.cd = u.cd.get(b.id, 0)
		b.badge = {"shoot": "%d" % u.ammo, "reload": "%d/%d" % [u.ammo, u.clip], "frag": "×%d" % u.frag, "smoke": "×%d" % u.smoke, "heal": "×%d" % u.medkit}.get(b.id, "")
	for c in enemies.get_children(): enemies.remove_child(c); c.queue_free()
	if u.side == "civ" or u.state != "ok": return
	for t in g.visible_targets(u):
		var pct: int = g.hit(u, t).pct; var fl: bool = g.cover(u.pos, t.pos) == 0; var b := btn(Button.new(), "", 15); b.custom_minimum_size = Vector2(62, 72); var tx: Texture2D = portraits.get(t.skin)
		b.draw.connect(func(): if tx: b.draw_texture_rect_region(tx, Rect2(4, 3, 55, 46), Rect2(70, 30, 180, 150)); b.draw_string(bold, Vector2(0, 66), "%d%%" % pct, HORIZONTAL_ALIGNMENT_CENTER, 62, 17, GOLD if fl else PAPER); if t.id == main.tgt: b.draw_rect(Rect2(0, 0, 62, 72), GOLD, false, 2))
		b.mouse_entered.connect(func(): main.hot = t.id); b.mouse_exited.connect(func(): if main.hot == t.id: main.hot = -1); b.pressed.connect(func(): main.aim_at(t.id)); enemies.add_child(b)

func show_aim(title: String, h: Dictionary, dmg: String, many := false) -> void:
	var was := aim_box.visible; aim_box.visible = true; aim_title.text = "[b]%s[/b]" % tr(title); dial.visible = h.size() > 0; arrows.visible = many
	if h: dial.goal = h.pct; dial.cgoal = h.crit; if not was: dial.val = 0; dial.crit = 0
	var s := ("[b]%s[/b]" % tr(dmg)) + ("     [color=#f0b32e]%s[/color]" % (tr("Crítico %d%%") % h.crit) if h and h.crit > 0 else "") + "\n"
	if h: for p in h.parts: s += "\n[color=%s][b]%+d[/b][/color]   %s" % ["#9cc75c" if p[1] >= 0 else "#e2573a", p[1], tr(p[0])]
	aim_txt.text = s; aim_box.reset_size()
	if not was: aim_box.offset_left = -326; aim_box.offset_right = -24; aim_box.modulate.a = 0; create_tween().tween_property(aim_box, "modulate:a", 1.0, 0.15)
