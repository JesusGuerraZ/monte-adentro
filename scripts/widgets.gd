extends RefCounted
## Controles animados e iconos vectoriales.
const INK := Color("0d120d")
const PAPER := Color("f1e9d2")
const GOLD := Color("f0b32e")
const RED := Color("e2573a")
const GREEN := Color("9cc75c")
const BLUE := Color("7fcbe8")

const Icons = preload("res://scripts/icons.gd")

class Tile extends Control:
	## Botón de habilidad: icono grande, número, cargas y motivo cuando no está disponible.
	signal fired
	var id := ""; var key := ""; var badge := ""; var off := false; var on := false; var cd := 0; var accent := GOLD; var font: Font; var h := 0.0; var press := 0.0; var appear := 0.0; var over := false
	func _init(f: Font) -> void:
		font = f; custom_minimum_size = Vector2(66, 74); mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): over = true); mouse_exited.connect(func(): over = false)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: press = 1.0; accept_event(); fired.emit()
	func _process(dt: float) -> void:
		h = lerpf(h, 1.0 if (over and not off) or on else 0.0, 1 - exp(-dt * 16)); press = move_toward(press, 0, dt * 5); appear = minf(1, appear + dt * 5); queue_redraw()
	func _draw() -> void:
		var up := -7.0 * h + press * 4 + (1 - appear) * 22; var r := Rect2(1, 7 + up, size.x - 2, 64); var bg := INK.lerp(accent, 0.92 if on else 0.16 * h); bg.a = 0.92 * appear * (0.6 if off else 1.0)
		var cut := 11.0; var pts := PackedVector2Array([r.position, r.position + Vector2(r.size.x - cut, 0), r.position + Vector2(r.size.x, cut), r.end, r.position + Vector2(cut, r.size.y), r.position + Vector2(0, r.size.y - cut)])
		draw_colored_polygon(pts, bg); pts.append(pts[0]); draw_polyline(pts, Color(accent, (0.25 + 0.75 * h) * appear * (0.4 if off else 1.0)), 1.5, true)
		var c := INK if on else PAPER; c.a = appear * (0.3 if off else 1.0); var s := 34.0 + 4 * h; Icons.glyph(self, id, Rect2(r.get_center() - Vector2(s, s) / 2 + Vector2(0, 2), Vector2(s, s)), c, 2.4)
		draw_string(font, r.position + Vector2(6, 15), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(c, c.a * 0.75))
		if badge: draw_string(font, r.end - Vector2(27, 6), badge, HORIZONTAL_ALIGNMENT_RIGHT, 22, 14, Color(INK if on else accent, c.a))
		if cd > 0: draw_string(font, r.get_center() + Vector2(-20, 12), str(cd), HORIZONTAL_ALIGNMENT_CENTER, 40, 32, PAPER)

class Item extends Control:
	## Entrada de menú que se desliza y se ilumina.
	signal fired
	var text := ""; var font: Font; var fs := 30; var h := 0.0; var t := 0.0; var delay := 0.0; var over := false; var main := false
	func _init(f: Font, s: String, d := 0.0, big := false) -> void:
		font = f; text = s; delay = d; main = big; fs = 34 if big else 27; custom_minimum_size = Vector2(430, 62 if big else 50); mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; focus_mode = Control.FOCUS_ALL
		mouse_entered.connect(grab_focus); focus_entered.connect(func(): over = true); focus_exited.connect(func(): over = false)
	func _gui_input(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed) or e.is_action_pressed("ui_accept"): accept_event(); fired.emit()
	func _process(dt: float) -> void: t += dt / maxf(0.01, Engine.time_scale); h = lerpf(h, 1.0 if over else 0.0, 1 - exp(-dt * 14)); queue_redraw()
	func _draw() -> void:
		if size.x < 60: return                       # primer cuadro, aún sin tamaño
		var a := clampf((t - delay) * 3.5, 0, 1); a = 1 - pow(1 - a, 3); var x := (1 - a) * -60
		draw_colored_polygon(PackedVector2Array([Vector2(x, 3), Vector2(x + 14 + h * (size.x - 34), 3), Vector2(x + 4 + h * (size.x - 44), size.y - 3), Vector2(x, size.y - 3)]) if h > 0.01 else PackedVector2Array([Vector2(x, 3), Vector2(x + 5, 3), Vector2(x + 5, size.y - 3), Vector2(x, size.y - 3)]), Color(GOLD, a * (0.35 + 0.65 * h) if not main else a))
		draw_string(font, Vector2(x + 22 + h * 14, size.y / 2 + fs * 0.35), tr(text), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(PAPER.lerp(INK, h), a))

class Dial extends Control:
	## Medidor circular del porcentaje de acierto.
	var font: Font; var val := 0.0; var goal := 0.0; var crit := 0.0; var cgoal := 0.0
	func _init(f: Font) -> void: font = f; custom_minimum_size = Vector2(150, 150)
	func _process(dt: float) -> void: val = lerpf(val, goal, 1 - exp(-dt * 11)); crit = lerpf(crit, cgoal, 1 - exp(-dt * 9)); queue_redraw()
	func _draw() -> void:
		var c := size / 2; var col := RED.lerp(GOLD, clampf(val / 55, 0, 1)).lerp(GREEN, clampf((val - 55) / 35, 0, 1))
		draw_arc(c, 64, 0, TAU, 72, Color(PAPER, 0.12), 10, true); draw_arc(c, 64, -PI / 2, -PI / 2 + TAU * maxf(0.002, val / 100), 72, col, 10, true)
		draw_arc(c, 53, 0, TAU, 60, Color(PAPER, 0.08), 3, true)
		if crit > 0.5: draw_arc(c, 53, -PI / 2, -PI / 2 + TAU * crit / 100, 60, GOLD, 3, true)
		draw_string(font, c + Vector2(-60, 15), "%d%%" % roundi(val), HORIZONTAL_ALIGNMENT_CENTER, 120, 42, PAPER); draw_string(font, c + Vector2(-60, 33), tr("acierto"), HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(PAPER, 0.6))

class Card extends Control:
	## Ficha de soldado: retrato, vida, acciones y estado.
	signal fired
	var font: Font; var u := {}; var tex: Texture2D; var on := false; var hp := -1.0; var h := 0.0; var over := false; var hurt := 0.0; var mine := true
	func _init(f: Font) -> void:
		font = f; custom_minimum_size = Vector2(214, 62); mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; mouse_entered.connect(func(): over = true); mouse_exited.connect(func(): over = false)
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: accept_event(); fired.emit()
	func _process(dt: float) -> void:
		h = lerpf(h, 1.0 if on else (0.45 if over else 0.0), 1 - exp(-dt * 13)); hurt = move_toward(hurt, 0, dt * 1.5)
		if u: 
			if hp < 0: hp = u.hp
			if hp > u.hp + 0.05 and hurt <= 0: hurt = 1.0
			hp = move_toward(hp, u.hp, dt * 4)
		queue_redraw()
	func _draw() -> void:
		if u.is_empty(): return
		if u.side == "civ":                              # ficha compacta para civiles
			var cx := 14 * h; var good: bool = u.state in ["ok", "evac"]; draw_rect(Rect2(cx, 0, 188, 38), Color(INK.lerp(RED, hurt * 0.7), 0.88)); draw_rect(Rect2(cx, 0, 4 + 2 * h, 38), GOLD if on else BLUE)
			if tex: draw_texture_rect_region(tex, Rect2(cx + 6, 0, 40, 38), Rect2(70, 25, 180, 171), Color.WHITE if good else Color(0.4, 0.4, 0.4))
			draw_string(font, Vector2(cx + 54, 18), u.name.get_slice(" ", 1 if u.name.get_slice(" ", 0) in ["Prof.", "Padre", "Doña"] else 0), HORIZONTAL_ALIGNMENT_LEFT, 80, 16, Color(PAPER, 1.0 if good else 0.5))
			if u.state != "ok": draw_string(font, Vector2(cx + 54, 34), tr({"evac": "A salvo", "tied": "Retenido", "dead": "Muerto", "down": "Caído"}.get(u.state, "")), HORIZONTAL_ALIGNMENT_LEFT, 120, 13, GREEN if u.state == "evac" else RED); return
			for i in u.max: draw_rect(Rect2(cx + 54 + i * 15, 25, 13, 6), GREEN if i < hp else Color(PAPER, 0.13))
			if not u.npc: for i in 2: draw_rect(Rect2(cx + 142 + i * 18, 8, 13, 7), GOLD if i < u.ap else Color(PAPER, 0.15))
			return
		var x := 14 * h; var ok: bool = u.state == "ok"; var spent: bool = ok and u.ap < 1 and mine and not u.npc; var a := 1.0 if ok and not spent else 0.55; var w := 200.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w - 12, 60), Vector2(x, 60)]), Color(INK.lerp(RED, hurt * 0.7), 0.88)); draw_rect(Rect2(x, 0, 4 + 2 * h, 60), GOLD if on else (GREEN if u.side == "mil" else BLUE))
		if tex: draw_texture_rect_region(tex, Rect2(x + 6, 0, 58, 60), Rect2(60, 20, 200, 207), Color(1, 1, 1, a) if ok else Color(0.4, 0.4, 0.4))
		draw_string(font, Vector2(x + 72, 21), u.nick if u.side == "mil" else u.name.get_slice(" ", 1 if u.name.get_slice(" ", 0) in ["Prof.", "Padre", "Doña"] else 0), HORIZONTAL_ALIGNMENT_LEFT, 112, 18, Color(PAPER, a))
		if not ok: draw_string(font, Vector2(x + 72, 45), {"down": tr("Caído: %d turnos") % u.bleed if u.bleed else tr("Estable"), "dead": tr("Muerto"), "evac": tr("A salvo")}.get(u.state, ""), HORIZONTAL_ALIGNMENT_LEFT, 112, 14, RED if u.state != "evac" else GREEN); return
		var bw: float = 108.0 / u.max
		for i in u.max: draw_rect(Rect2(x + 72 + i * bw, 28, bw - 2, 8), Color(PAPER, 0.13)); draw_rect(Rect2(x + 72 + i * bw, 28, (bw - 2) * clampf(hp - i, 0, 1), 8), GREEN if u.hp > u.max * 0.4 else RED)
		for i in (0 if u.npc else maxi(2, u.ap)): draw_colored_polygon(PackedVector2Array([Vector2(x + 72 + i * 20, 43), Vector2(x + 86 + i * 20, 43), Vector2(x + 82 + i * 20, 51), Vector2(x + 72 + i * 20, 51)]), GOLD if i < u.ap else Color(PAPER, 0.15))
		var st := "Vigila" if u.ow else ("Cubierto" if u.hunk else ("Suprimido" if u.supp_by >= 0 else ""))
		if st: draw_string(font, Vector2(x + 118, 52), tr(st), HORIZONTAL_ALIGNMENT_LEFT, 70, 13, GOLD)

