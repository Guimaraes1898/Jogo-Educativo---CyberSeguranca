extends RefCounted


static func definir(estado: Node, ids: Array) -> void:
	var duelo: Dictionary = estado._estado["duelo"]
	var mao: Array = duelo["jogadas"].duplicate()
	for id in ids + duelo["mao"] + estado._cartas.keys():
		if mao.size() >= estado.CARTAS_POR_TURNO:
			break
		if id not in mao and id not in duelo["preparadas"]:
			mao.append(id)
	duelo["mao"] = mao
	estado._notificar()


static func jogar(estado: Node, id: String) -> Error:
	definir(estado, [id])
	return estado.jogar_carta(id)
