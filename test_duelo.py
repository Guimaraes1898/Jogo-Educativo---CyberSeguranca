"""Testes das escolhas, consequências e finais do duelo."""

import unittest

from duelo import ameaca_atual, preparar, responder
from finais import avaliar_final
from protagonista import criar_estado


def partida(preparacoes, respostas):
    estado = criar_estado()
    for escolha in preparacoes:
        preparar(estado, escolha)
    for escolha in respostas:
        responder(estado, escolha)
    return estado


class TesteDuelo(unittest.TestCase):
    def test_prevenir_cedo_preserva_integridade_e_recursos(self):
        preventivo = partida(["acesso", "dados"], [None, None])
        reativo = partida([None, None], ["conter", "conter"])
        self.assertEqual((preventivo["integridade"], preventivo["recursos"]), (80, 8))
        self.assertEqual((reativo["integridade"], reativo["recursos"]), (76, 2))
        self.assertEqual(avaliar_final(preventivo)["id"], "solido")
        self.assertEqual(avaliar_final(reativo)["id"], "desgaste")

    def test_atalhos_e_preparacao_parcial_levam_a_finais_distintos(self):
        atalhos = partida([None, None], [None, None])
        parcial = partida(["acesso", None], [None, None])
        self.assertEqual((atalhos["integridade"], avaliar_final(atalhos)["id"]), (40, "incidente"))
        self.assertEqual((parcial["integridade"], avaliar_final(parcial)["id"]), (60, "ressalvas"))

    def test_preparacao_so_protege_ameaca_correspondente(self):
        estado = partida(["dados", None], [None, None])
        self.assertEqual([evento["dano"] for evento in estado["historico"]], [30, 10])

    def test_escolhas_invalidas_nao_alteram_estado(self):
        estado = criar_estado()
        preparar(estado, "acesso")
        with self.assertRaises(ValueError):
            preparar(estado, "acesso")
        self.assertEqual((estado["recursos"], estado["escolhas_preparacao"]), (10, 1))
        preparar(estado, None)
        estado["recursos"] = 0
        with self.assertRaises(ValueError):
            responder(estado, "conter")
        self.assertEqual((estado["turno"], estado["integridade"]), (0, 100))
        self.assertEqual(ameaca_atual(estado)["id"], "acesso")

    def test_regras_impedem_operacoes_fora_de_fase(self):
        estado = criar_estado()
        with self.assertRaises(ValueError):
            responder(estado)
        with self.assertRaises(ValueError):
            avaliar_final(estado)
        preparar(estado)
        preparar(estado)
        with self.assertRaises(ValueError):
            preparar(estado)
        responder(estado)
        responder(estado)
        with self.assertRaises(ValueError):
            responder(estado)


if __name__ == "__main__":
    unittest.main()
