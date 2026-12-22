extends RefCounted
## Vektör simgeler: gösterge paneli, envanter ve başarımlar aynı çizimleri kullanır.

static func _p(ci: CanvasItem, m: Vector2, r: float, renk: Color, pts: Array) -> void:
	var a := PackedVector2Array()
	for q in pts:
		a.append(m + Vector2(q[0], q[1]) * r)
	ci.draw_colored_polygon(a, renk)


static func _l(ci: CanvasItem, m: Vector2, r: float, renk: Color, pts: Array, kal: float = 0.16) -> void:
	var a := PackedVector2Array()
	for q in pts:
		a.append(m + Vector2(q[0], q[1]) * r)
	ci.draw_polyline(a, renk, maxf(kal * r, 1.5), true)


static func ciz(ci: CanvasItem, ad: String, m: Vector2, r: float, c: Color) -> void:
	match ad:
		"enerji":
			_p(ci, m, r, c, [[0.15, -0.9], [-0.55, 0.15], [-0.05, 0.15], [-0.15, 0.9], [0.55, -0.2], [0.05, -0.2]])
		"beyin":
			for q in [[-0.33, -0.3, 0.4], [0.33, -0.3, 0.4], [-0.42, 0.2, 0.36], [0.42, 0.2, 0.36], [0.0, 0.1, 0.4]]:
				ci.draw_circle(m + Vector2(q[0], q[1]) * r, q[2] * r, c, true, -1.0, true)
			_l(ci, m, r, Color(0, 0, 0, 0.55), [[0, -0.62], [0, 0.5]], 0.1)
			_l(ci, m, r, Color(0, 0, 0, 0.45), [[-0.55, -0.1], [-0.25, 0.02], [-0.3, 0.3]], 0.08)
			_l(ci, m, r, Color(0, 0, 0, 0.45), [[0.55, -0.1], [0.25, 0.02], [0.3, 0.3]], 0.08)
		"damla":
			ci.draw_circle(m + Vector2(0, 0.25) * r, 0.52 * r, c, true, -1.0, true)
			_p(ci, m, r, c, [[0, -0.85], [-0.46, 0.05], [0.46, 0.05]])
		"bulut":
			for q in [[-0.42, 0.15, 0.36], [0.4, 0.15, 0.38], [0.0, -0.18, 0.46]]:
				ci.draw_circle(m + Vector2(q[0], q[1]) * r, q[2] * r, c, true, -1.0, true)
			ci.draw_rect(Rect2(m + Vector2(-0.42, 0.1) * r, Vector2(0.84, 0.42) * r), c)
		"pil":
			ci.draw_rect(Rect2(m + Vector2(-0.38, -0.55) * r, Vector2(0.76, 1.3) * r), c)
			ci.draw_rect(Rect2(m + Vector2(-0.17, -0.8) * r, Vector2(0.34, 0.2) * r), c)
			_l(ci, m, r, Color(0, 0, 0, 0.6), [[-0.18, 0.1], [0.18, 0.1]], 0.12)
			_l(ci, m, r, Color(0, 0, 0, 0.6), [[0, -0.08], [0, 0.28]], 0.12)
		"kalp":
			ci.draw_circle(m + Vector2(-0.33, -0.22) * r, 0.4 * r, c, true, -1.0, true)
			ci.draw_circle(m + Vector2(0.33, -0.22) * r, 0.4 * r, c, true, -1.0, true)
			_p(ci, m, r, c, [[-0.68, -0.02], [0.68, -0.02], [0, 0.82]])
		"anahtar":
			ci.draw_arc(m + Vector2(-0.4, 0) * r, 0.32 * r, 0, TAU, 24, c, 0.17 * r, true)
			_l(ci, m, r, c, [[-0.1, 0], [0.85, 0]], 0.18)
			_l(ci, m, r, c, [[0.55, 0], [0.55, 0.32]], 0.16)
			_l(ci, m, r, c, [[0.8, 0], [0.8, 0.28]], 0.16)
		"kilit":
			ci.draw_rect(Rect2(m + Vector2(-0.5, -0.05) * r, Vector2(1.0, 0.8) * r), c)
			ci.draw_arc(m + Vector2(0, -0.08) * r, 0.34 * r, PI, TAU, 16, c, 0.16 * r, true)
			ci.draw_circle(m + Vector2(0, 0.3) * r, 0.12 * r, Color(0, 0, 0, 0.6))
		"hap":
			_l(ci, m, r, c, [[-0.4, 0.4], [0.4, -0.4]], 0.62)
			ci.draw_circle(m + Vector2(-0.4, 0.4) * r, 0.31 * r, c, true, -1.0, true)
			ci.draw_circle(m + Vector2(0.4, -0.4) * r, 0.31 * r, c, true, -1.0, true)
			_l(ci, m, r, Color(0, 0, 0, 0.55), [[-0.22, -0.22], [0.22, 0.22]], 0.09)
		"sise":
			_p(ci, m, r, c, [[-0.12, -0.9], [0.12, -0.9], [0.12, -0.42], [0.36, -0.12], [0.36, 0.85], [-0.36, 0.85], [-0.36, -0.12], [-0.12, -0.42]])
			ci.draw_rect(Rect2(m + Vector2(-0.36, 0.12) * r, Vector2(0.72, 0.36) * r), Color(0, 0, 0, 0.4))
		"goz":
			_p(ci, m, r, c, [[-0.9, 0], [-0.45, -0.42], [0, -0.55], [0.45, -0.42], [0.9, 0], [0.45, 0.42], [0, 0.55], [-0.45, 0.42]])
			ci.draw_circle(m, 0.3 * r, Color(0, 0, 0, 0.75), true, -1.0, true)
			ci.draw_circle(m + Vector2(0.09, -0.09) * r, 0.09 * r, c, true, -1.0, true)
		"sayfa":
			_p(ci, m, r, c, [[-0.55, -0.8], [0.25, -0.8], [0.55, -0.5], [0.55, 0.8], [-0.55, 0.8]])
			for y in [-0.3, 0.0, 0.3]:
				_l(ci, m, r, Color(0, 0, 0, 0.5), [[-0.32, y], [0.32, y]], 0.09)
		"kapi":
			ci.draw_rect(Rect2(m + Vector2(-0.45, -0.85) * r, Vector2(0.9, 1.65) * r), c)
			ci.draw_circle(m + Vector2(0.25, 0.05) * r, 0.09 * r, Color(0, 0, 0, 0.7))
			ci.draw_rect(Rect2(m + Vector2(-0.25, -0.62) * r, Vector2(0.5, 0.4) * r), Color(0, 0, 0, 0.35))
		"merdiven":
			_p(ci, m, r, c, [[-0.8, 0.75], [-0.8, 0.35], [-0.4, 0.35], [-0.4, -0.05], [0, -0.05], [0, -0.45], [0.4, -0.45], [0.4, -0.8], [0.8, -0.8], [0.8, 0.75]])
		"kafatasi":
			ci.draw_circle(m + Vector2(0, -0.15) * r, 0.62 * r, c, true, -1.0, true)
			ci.draw_rect(Rect2(m + Vector2(-0.34, 0.3) * r, Vector2(0.68, 0.5) * r), c)
			for x in [-0.25, 0.25]:
				ci.draw_circle(m + Vector2(x, -0.1) * r, 0.17 * r, Color(0, 0, 0, 0.8), true, -1.0, true)
			for x in [-0.12, 0.12]:
				_l(ci, m, r, Color(0, 0, 0, 0.7), [[x, 0.5], [x, 0.8]], 0.08)
		"yildiz":
			var a: Array = []
			for i in 10:
				var q := 0.92 if i % 2 == 0 else 0.4
				a.append([sin(i * TAU / 10.0) * q, -cos(i * TAU / 10.0) * q])
			_p(ci, m, r, c, a)
		"radyo":
			ci.draw_rect(Rect2(m + Vector2(-0.8, -0.3) * r, Vector2(1.6, 0.95) * r), c)
			_l(ci, m, r, c, [[-0.5, -0.3], [0.5, -0.85]], 0.1)
			ci.draw_circle(m + Vector2(-0.35, 0.17) * r, 0.27 * r, Color(0, 0, 0, 0.6), true, -1.0, true)
			ci.draw_rect(Rect2(m + Vector2(0.1, -0.05) * r, Vector2(0.5, 0.2) * r), Color(0, 0, 0, 0.5))
		"telefon":
			ci.draw_arc(m + Vector2(0, 0.35) * r, 0.75 * r, PI * 1.12, PI * 1.88, 20, c, 0.3 * r, true)
			for x in [-0.68, 0.68]:
				ci.draw_rect(Rect2(m + Vector2(x - 0.2, 0.0) * r, Vector2(0.4, 0.42) * r), c)
		"cekmece":
			ci.draw_rect(Rect2(m + Vector2(-0.6, -0.8) * r, Vector2(1.2, 1.6) * r), c)
			for y in [-0.45, 0.05, 0.55]:
				_l(ci, m, r, Color(0, 0, 0, 0.6), [[-0.2, y], [0.2, y]], 0.12)
				_l(ci, m, r, Color(0, 0, 0, 0.35), [[-0.6, y + 0.25], [0.6, y + 0.25]], 0.05)
		"kalkan":
			_p(ci, m, r, c, [[0, -0.9], [0.7, -0.6], [0.65, 0.15], [0, 0.9], [-0.65, 0.15], [-0.7, -0.6]])
			_l(ci, m, r, Color(0, 0, 0, 0.6), [[-0.3, 0], [-0.05, 0.27], [0.33, -0.27]], 0.14)
		"zil":
			_p(ci, m, r, c, [[0, -0.8], [0.35, -0.6], [0.48, 0.1], [0.7, 0.45], [-0.7, 0.45], [-0.48, 0.1], [-0.35, -0.6]])
			ci.draw_circle(m + Vector2(0, 0.62) * r, 0.17 * r, c, true, -1.0, true)
		"kalem":
			_p(ci, m, r, c, [[-0.8, 0.8], [-0.68, 0.3], [0.45, -0.83], [0.83, -0.45], [-0.3, 0.68]])
		"kos":
			ci.draw_circle(m + Vector2(0.28, -0.7) * r, 0.2 * r, c, true, -1.0, true)
			_l(ci, m, r, c, [[0.15, -0.42], [-0.1, 0.15], [0.3, 0.42], [0.15, 0.9]], 0.2)
			_l(ci, m, r, c, [[-0.1, 0.15], [-0.4, 0.45], [-0.85, 0.42]], 0.2)
			_l(ci, m, r, c, [[-0.5, -0.05], [-0.25, -0.4], [0.15, -0.38], [0.45, -0.08], [0.8, -0.15]], 0.16)
		"el":
			ci.draw_circle(m + Vector2(0.05, 0.35) * r, 0.45 * r, c, true, -1.0, true)
			for q in [[-0.3, -0.6], [-0.05, -0.85], [0.2, -0.8], [0.44, -0.55]]:
				_l(ci, m, r, c, [[q[0] * 0.9 + 0.03, 0.15], q], 0.19)
				ci.draw_circle(m + Vector2(q[0], q[1]) * r, 0.095 * r, c, true, -1.0, true)
			_l(ci, m, r, c, [[-0.25, 0.4], [-0.72, 0.02]], 0.2)
		"sigorta":
			ci.draw_rect(Rect2(m + Vector2(-0.6, -0.26) * r, Vector2(1.2, 0.52) * r), c)
			for x in [-0.9, 0.6]:
				ci.draw_rect(Rect2(m + Vector2(x, -0.17) * r, Vector2(0.3, 0.34) * r), c)
			_l(ci, m, r, Color(0, 0, 0, 0.6), [[-0.4, 0.05], [-0.1, -0.1], [0.1, 0.1], [0.4, -0.05]], 0.08)
		"vana":
			ci.draw_arc(m, 0.68 * r, 0, TAU, 32, c, 0.18 * r, true)
			for i in 3:
				var v := Vector2.from_angle(i * PI / 3.0) * 0.6
				_l(ci, m, r, c, [[v.x, v.y], [-v.x, -v.y]], 0.13)
		"mum":
			ci.draw_rect(Rect2(m + Vector2(-0.25, -0.1) * r, Vector2(0.5, 0.95) * r), c)
			_p(ci, m, r, c, [[0, -0.9], [0.2, -0.45], [0, -0.2], [-0.2, -0.45]])
		"kaset":
			ci.draw_rect(Rect2(m + Vector2(-0.85, -0.55) * r, Vector2(1.7, 1.1) * r), c)
			for x in [-0.38, 0.38]:
				ci.draw_circle(m + Vector2(x, 0.0) * r, 0.2 * r, Color(0, 0, 0, 0.7), true, -1.0, true)
		_:
			ci.draw_circle(m, 0.5 * r, c, true, -1.0, true)
