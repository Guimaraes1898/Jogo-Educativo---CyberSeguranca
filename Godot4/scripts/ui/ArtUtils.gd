extends RefCounted


static func preencher(tela: CanvasItem, textura: Texture2D, tamanho: Vector2) -> void:
	if tamanho.x <= 0.0 or tamanho.y <= 0.0:
		return
	var original := textura.get_size()
	var escala := maxf(tamanho.x / original.x, tamanho.y / original.y)
	var recorte := tamanho / escala
	tela.draw_texture_rect_region(textura, Rect2(Vector2.ZERO, tamanho),
		Rect2((original - recorte) / 2.0, recorte))
