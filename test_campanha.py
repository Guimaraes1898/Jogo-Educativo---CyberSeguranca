"""Cenários focados na campanha e nas consequências entre duelos."""

import unittest

from campanha import (
    concluir_duelo, criar_campanha, iniciar_duelo, jogar_carta,
    resolver_ataque, resolver_crise,
)
from cartas import AMEACAS_CAMPANHA, CARTAS_CAMPANHA


class TesteCampanha(unittest.TestCase):
    def setUp(self):
        self.campanha = criar_campanha()

    def iniciar(self, *ameacas):
        iniciar_duelo(self.campanha, "Teste", ameacas)
        return self.campanha["duelo"]

    def test_catalogo_identificadores_unicos_e_explicacoes(self):
        for catalogo, minimo in ((CARTAS_CAMPANHA, 12), (AMEACAS_CAMPANHA, 10)):
            self.assertGreaterEqual(len(catalogo), minimo)
            self.assertEqual(len({carta["id"] for carta in catalogo}), len(catalogo))
            for carta in catalogo:
                self.assertTrue(carta["o_que_faz"])
                self.assertTrue(carta["por_que_importa"])

    def test_pontos_telemetria_e_renovacao(self):
        duelo = self.iniciar("entrada_maliciosa", "pico")
        intencao = jogar_carta(self.campanha, "telemetria")
        self.assertEqual(intencao["id"], "entrada_maliciosa")
        self.assertEqual(duelo["pontos"], 3)
        with self.assertRaises(ValueError):
            jogar_carta(self.campanha, "telemetria")
        jogar_carta(self.campanha, "contingencia")
        with self.assertRaises(ValueError):
            jogar_carta(self.campanha, "cofre")
        self.assertEqual(duelo["pontos"], 0)
        resolver_ataque(self.campanha)
        self.assertEqual((duelo["pontos"], duelo["indice"], duelo["revelada"]), (4, 1, False))
        self.assertEqual(jogar_carta(self.campanha, "telemetria")["id"], "pico")

    def test_dois_combos_e_alvo_incorreto(self):
        for prevencao, defesa, ameaca in (
            ("cofre", "rotacao", "chave_vazada"),
            ("validacao", "filtro", "entrada_maliciosa"),
        ):
            with self.subTest(combo=prevencao):
                campanha = criar_campanha()
                iniciar_duelo(campanha, "Teste", [ameaca])
                jogar_carta(campanha, prevencao)
                jogar_carta(campanha, defesa)
                evento = resolver_ataque(campanha)
                self.assertEqual(evento["dano"], 0)
                self.assertEqual(evento["combos"], [[prevencao, defesa]])
        self.iniciar("pico")
        jogar_carta(self.campanha, "cofre")
        jogar_carta(self.campanha, "rotacao")
        evento = resolver_ataque(self.campanha)
        self.assertEqual((evento["dano"], evento["combos"]), (13, []))

    def test_divida_persiste_e_aumenta_agressividade_do_proximo_duelo(self):
        duelo = self.iniciar("entrada_maliciosa", "pico")
        resolver_ataque(self.campanha)
        resolver_ataque(self.campanha)
        self.assertEqual(duelo["fase"], "finalizado")
        resumo = concluir_duelo(self.campanha)
        self.assertEqual((self.campanha["divida"], self.campanha["alertas_ignorados"]), (2, 2))
        self.assertEqual(resumo["divida_ao_final"], 2)
        self.iniciar("conta_abusada")
        evento = resolver_ataque(self.campanha)
        self.assertEqual(evento["dano_bruto"], 19)
        self.assertEqual(self.campanha["duelo"]["fase"], "crise")

    def test_crise_critica_tradeoffs_e_historico(self):
        resultados = {}
        for escolha in ("revogar", "rotacao_gradual"):
            campanha = criar_campanha()
            iniciar_duelo(campanha, "Teste", ["chave_vazada"])
            resolver_ataque(campanha)
            with self.assertRaises(ValueError):
                resolver_ataque(campanha)
            with self.assertRaises(ValueError):
                resolver_crise(campanha, "inexistente")
            resolver_crise(campanha, escolha)
            resumo = concluir_duelo(campanha)
            resultados[escolha] = (campanha, resumo)
            self.assertEqual(resumo["historico"][0]["crise"]["escolha"], escolha)
        imediata, resumo = resultados["revogar"]
        gradual, _ = resultados["rotacao_gradual"]
        self.assertEqual((resumo["disponibilidade"], imediata["reputacao"]), (85, 97))
        self.assertEqual((gradual["reputacao"], gradual["divida"]), (90, 2))

    def test_divida_alta_dispara_crise_mesmo_sem_dano(self):
        self.campanha["divida"] = 3
        duelo = self.iniciar("entrada_maliciosa")
        jogar_carta(self.campanha, "validacao")
        jogar_carta(self.campanha, "filtro")
        self.assertEqual(resolver_ataque(self.campanha)["dano"], 0)
        self.assertEqual(duelo["fase"], "crise")
        resolver_crise(self.campanha, "conter")
        self.assertEqual(duelo["fase"], "finalizado")

    def test_investigacao_trata_alerta_e_nao_zera_divida(self):
        self.campanha["alertas_ignorados"] = 2
        self.campanha["divida"] = 1
        self.iniciar("pico")
        jogar_carta(self.campanha, "investigacao")
        self.assertEqual((self.campanha["alertas_ignorados"], self.campanha["divida"]), (1, 1))

    def test_validacao_de_fases_e_ameacas_nao_perde_estado(self):
        with self.assertRaises(ValueError):
            iniciar_duelo(self.campanha, "Teste", ["inexistente"])
        self.assertIsNone(self.campanha["duelo"])
        self.iniciar("pico")
        with self.assertRaises(ValueError):
            concluir_duelo(self.campanha)
        with self.assertRaises(ValueError):
            iniciar_duelo(self.campanha, "Outro", ["pico"])
        with self.assertRaises(ValueError):
            resolver_crise(self.campanha, "conter")


if __name__ == "__main__":
    unittest.main()
