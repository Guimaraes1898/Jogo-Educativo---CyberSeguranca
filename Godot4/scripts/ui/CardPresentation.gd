extends RefCounted


static func efeito_curto(carta: Dictionary) -> String:
	if carta.has("reducao"):
		return "DEFESA -%d" % int(carta["reducao"])
	match carta.get("efeito", ""):
		"revelar":
			return "REVELA AMEAÇA"
		"investigar_alertas":
			return "REVELA / LIMPA"
		"reduzir_divida":
			return "DÍVIDA -1"
	return "EFEITO ESPECIAL"


static func efeito_detalhado(carta: Dictionary) -> String:
	if carta.has("reducao"):
		var alvo := str(carta.get("alvo", "todos os alvos"))
		var duracao := "permanece no ato" if carta["tipo"] == "prevencao" else "neste turno"
		return "Redução de até %d de dano · %s · %s" % [int(carta["reducao"]), alvo, duracao]
	match carta.get("efeito", ""):
		"revelar":
			return "Revela a intenção da ameaça."
		"investigar_alertas":
			return "Revela a ameaça, reduz até 1 alerta e limpa vírus ativos."
		"reduzir_divida":
			return "Reduz até 1 ponto de dívida."
	return carta["o_que_faz"]


static func disponibilidade(carta: Dictionary, estado: Dictionary) -> String:
	var duelo: Variant = estado["duelo"]
	if duelo == null or duelo["fase"] != "acao":
		return "INDISPONÍVEL"
	if carta["id"] not in duelo["mao"]:
		return "FORA DA MÃO"
	if carta["id"] in duelo["preparadas"]:
		return "PREPARADA"
	if carta["id"] in duelo["jogadas"]:
		return "USADA"
	if int(carta["custo"]) > int(duelo["pontos"]):
		return "SEM ENERGIA"
	return "PRONTA"
