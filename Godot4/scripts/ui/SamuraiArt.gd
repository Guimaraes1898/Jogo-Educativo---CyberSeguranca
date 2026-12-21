extends RefCounted


static func _placa(tela: CanvasItem, pontos: PackedVector2Array, cor: Color, contorno: Color) -> void:
	tela.draw_colored_polygon(pontos, cor)
	var borda := pontos.duplicate()
	borda.append(pontos[0])
	tela.draw_polyline(borda, contorno, 2.0, true)


static func desenhar(tela: CanvasItem, invasor: bool, expressao: String) -> void:
	var tinta := Color("080d1a")
	var sombra := Color("182039") if not invasor else Color("211525")
	var metal := Color("334760") if not invasor else Color("503249")
	var luz := Color("8ba3bc") if not invasor else Color("aa7b8d")
	var energia := Color("78eaff") if not invasor else Color("ff698e")
	var brilho := Color("e4fcff") if not invasor else Color("ffe1eb")
	var cabelo := Color("222844") if not invasor else Color("3b2338")
	var pele := Color("e5ad9e") if not invasor else Color("b98b91")
	var olhos := Color("b4f8ff") if not invasor else Color("ff839e")
	if expressao == "critico":
		olhos = Color("ff698e")

	# Silhueta, manto e cabelo comprido atrás da armadura.
	tela.draw_circle(Vector2(0, -131), 79, Color(energia.r, energia.g, energia.b, 0.05))
	tela.draw_arc(Vector2(0, -128), 76, PI * 1.06, PI * 1.94, 40,
		Color(energia.r, energia.g, energia.b, 0.38), 2.0, true)
	_placa(tela, PackedVector2Array([
		Vector2(-32, -142), Vector2(-61, -127), Vector2(-70, -68),
		Vector2(-84, -25), Vector2(-46, -38), Vector2(-26, -76),
		Vector2(33, -72), Vector2(58, -31), Vector2(76, -39),
		Vector2(51, -116), Vector2(29, -142)
	]), sombra, tinta)
	_placa(tela, PackedVector2Array([
		Vector2(-24, -207), Vector2(-42, -182), Vector2(-39, -134),
		Vector2(-49, -105), Vector2(-27, -116), Vector2(-16, -150),
		Vector2(18, -153), Vector2(32, -111), Vector2(40, -131),
		Vector2(35, -185), Vector2(20, -207)
	]), cabelo, tinta)

	# Pernas, grevas e botas.
	for lado in [-1, 1]:
		_placa(tela, PackedVector2Array([
			Vector2(lado * 5, -75), Vector2(lado * 26, -75),
			Vector2(lado * 27, -24), Vector2(lado * 12, -20)
		]), sombra, tinta)
		_placa(tela, PackedVector2Array([
			Vector2(lado * 11, -48), Vector2(lado * 28, -48),
			Vector2(lado * 30, -15), Vector2(lado * 13, -13)
		]), metal, tinta)
		tela.draw_line(Vector2(lado * 13, -41), Vector2(lado * 27, -38), luz, 1.5)
		tela.draw_line(Vector2(lado * 14, -30), Vector2(lado * 28, -27), luz, 1.5)
		_placa(tela, PackedVector2Array([
			Vector2(lado * 12, -17), Vector2(lado * 29, -17),
			Vector2(lado * 36, -5), Vector2(lado * 34, -2),
			Vector2(lado * 11, -2)
		]), sombra, tinta)

	# Braços e placas de ombro de samurai.
	for lado in [-1, 1]:
		_placa(tela, PackedVector2Array([
			Vector2(lado * 29, -136), Vector2(lado * 48, -131),
			Vector2(lado * 53, -96), Vector2(lado * 42, -78),
			Vector2(lado * 31, -84), Vector2(lado * 36, -104)
		]), sombra, tinta)
		_placa(tela, PackedVector2Array([
			Vector2(lado * 27, -145), Vector2(lado * 48, -146),
			Vector2(lado * 58, -130), Vector2(lado * 54, -111),
			Vector2(lado * 34, -117), Vector2(lado * 24, -128)
		]), metal, tinta)
		for i in range(3):
			var y := -137.0 + i * 7.0
			tela.draw_line(Vector2(lado * 34, y), Vector2(lado * 54, y + 6), luz, 1.5)
		tela.draw_circle(Vector2(lado * 43, -83), 7.0, pele)

	# Couraça e faixas de proteção sobrepostas.
	_placa(tela, PackedVector2Array([
		Vector2(-25, -146), Vector2(-15, -154), Vector2(15, -154),
		Vector2(25, -146), Vector2(29, -102), Vector2(18, -89),
		Vector2(-18, -89), Vector2(-29, -102)
	]), metal, tinta)
	tela.draw_polyline(PackedVector2Array([
		Vector2(-21, -137), Vector2(0, -128), Vector2(21, -137)
	]), luz, 2.0, true)
	tela.draw_polyline(PackedVector2Array([
		Vector2(-23, -125), Vector2(0, -116), Vector2(23, -125)
	]), luz, 2.0, true)
	tela.draw_line(Vector2(-17, -105), Vector2(17, -105), energia, 2.0)
	tela.draw_circle(Vector2(0, -137), 4.0, energia)
	_placa(tela, PackedVector2Array([
		Vector2(-27, -97), Vector2(27, -97), Vector2(31, -87),
		Vector2(22, -68), Vector2(9, -72), Vector2(0, -65),
		Vector2(-9, -72), Vector2(-22, -68), Vector2(-31, -87)
	]), sombra, tinta)
	tela.draw_line(Vector2(-25, -92), Vector2(25, -92), energia, 2.0)
	tela.draw_line(Vector2(-17, -87), Vector2(-18, -73), luz, 1.5)
	tela.draw_line(Vector2(17, -87), Vector2(18, -73), luz, 1.5)

	# Rosto, olhos expressivos e mechas com silhueta de anime.
	_placa(tela, PackedVector2Array([
		Vector2(-25, -188), Vector2(-22, -164), Vector2(-13, -153),
		Vector2(0, -148), Vector2(13, -153), Vector2(22, -164),
		Vector2(25, -188), Vector2(17, -203), Vector2(-17, -203)
	]), pele, tinta)
	tela.draw_colored_polygon(PackedVector2Array([
		Vector2(-21, -180), Vector2(-13, -184), Vector2(-4, -181),
		Vector2(-7, -175), Vector2(-16, -175),
		Vector2(-21, -180)
	]), Color("f5e8e4"))
	tela.draw_colored_polygon(PackedVector2Array([
		Vector2(4, -181), Vector2(13, -184), Vector2(21, -180),
		Vector2(16, -175), Vector2(7, -175)
	]), Color("f5e8e4"))
	for lado in [-1, 1]:
		tela.draw_circle(Vector2(lado * 12, -179), 3.5, olhos)
		tela.draw_circle(Vector2(lado * 12, -179), 1.5, tinta)
		tela.draw_line(Vector2(lado * 5, -184), Vector2(lado * 20, -187), tinta, 2.0)
	tela.draw_line(Vector2(-3, -164), Vector2(3, -164), Color("8a525e"), 1.5)
	_placa(tela, PackedVector2Array([
		Vector2(-28, -187), Vector2(-28, -202), Vector2(-16, -216),
		Vector2(9, -220), Vector2(29, -203), Vector2(27, -184),
		Vector2(17, -195), Vector2(8, -189), Vector2(5, -200),
		Vector2(-5, -186), Vector2(-5, -198), Vector2(-18, -186),
		Vector2(-23, -174)
	]), cabelo, tinta)
	tela.draw_polyline(PackedVector2Array([
		Vector2(-20, -202), Vector2(-8, -211), Vector2(6, -212),
		Vector2(16, -207)
	]), luz, 1.5, true)

	# Meia máscara e diadema kabuto com chifres tecnológicos.
	_placa(tela, PackedVector2Array([
		Vector2(-23, -171), Vector2(-15, -167), Vector2(0, -164),
		Vector2(15, -167), Vector2(23, -171), Vector2(18, -155),
		Vector2(0, -148), Vector2(-18, -155)
	]), sombra, tinta)
	tela.draw_polyline(PackedVector2Array([
		Vector2(-16, -160), Vector2(0, -155), Vector2(16, -160)
	]), energia, 1.5, true)
	tela.draw_line(Vector2(-25, -200), Vector2(26, -200), metal, 6.0)
	tela.draw_line(Vector2(-25, -200), Vector2(26, -200), luz, 1.5)
	tela.draw_polyline(PackedVector2Array([
		Vector2(-11, -201), Vector2(-27, -211), Vector2(-37, -225)
	]), energia, 3.0, true)
	tela.draw_polyline(PackedVector2Array([
		Vector2(11, -201), Vector2(27, -211), Vector2(37, -225)
	]), energia, 3.0, true)
	tela.draw_colored_polygon(PackedVector2Array([
		Vector2(0, -211), Vector2(6, -203), Vector2(0, -195), Vector2(-6, -203)
	]), energia)

	# Katana e guarda na frente do corpo.
	tela.draw_line(Vector2(42, -88), Vector2(75, -211),
		Color(energia.r, energia.g, energia.b, 0.14), 13.0, true)
	tela.draw_line(Vector2(42, -88), Vector2(75, -211), energia, 5.0, true)
	tela.draw_line(Vector2(42, -88), Vector2(75, -211), brilho, 1.6, true)
	tela.draw_line(Vector2(34, -90), Vector2(50, -85), luz, 4.0, true)
	tela.draw_line(Vector2(42, -88), Vector2(38, -73), sombra, 5.0, true)
	tela.draw_circle(Vector2(40, -83), 5.0, pele)
