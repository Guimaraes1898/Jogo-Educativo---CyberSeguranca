"""Testes da campanha completa, relatórios e persistência."""

import io
import json
import tempfile
import unittest
from contextlib import redirect_stdout
from copy import deepcopy
from pathlib import Path
from unittest.mock import patch

from atos import ATOS, iniciar_proximo_ato
from campanha import concluir_duelo, criar_campanha, jogar_carta, resolver_ataque, resolver_crise
from cartas import AMEACAS_CAMPANHA
from relatorios import avaliar_campanha, post_mortem, resumo_campanha
from salvamento import carregar_campanha, salvar_campanha
from terminal_campanha import jogar_campanha
from principal import main


def decidir_crise(campanha):
    crise = campanha["duelo"]["crise"]
    resolver_crise(campanha, crise["opcoes"][0]["id"])


class TesteHistoria(unittest.TestCase):
    def test_tres_atos_com_deck_e_perfis_distintos(self):
        campanha = criar_campanha()
        decks = []
        for ato in ATOS:
            iniciar_proximo_ato(campanha)
            duelo = campanha["duelo"]
            self.assertEqual(duelo["nome"], ato["nome"])
            self.assertEqual(len(duelo["ameacas"]), 10)
            decks.append(duelo["ameacas"])
            while duelo["fase"] != "finalizado":
                if duelo["fase"] == "crise":
                    decidir_crise(campanha)
                else:
                    resolver_ataque(campanha)
            concluir_duelo(campanha)
        self.assertNotEqual(decks[0], decks[1])
        self.assertNotEqual(decks[1], decks[2])
        self.assertEqual(avaliar_campanha(campanha)["id"], "incidente")

    def test_cicatrizes_modificam_deck_e_agressividade(self):
        limpa = criar_campanha()
        marcada = criar_campanha()
        marcada["alertas_ignorados"] = 2
        marcada["divida"] = 3
        iniciar_proximo_ato(limpa)
        iniciar_proximo_ato(marcada)
        self.assertNotEqual(limpa["duelo"]["ameacas"][6:8], marcada["duelo"]["ameacas"][6:8])
        self.assertEqual(marcada["duelo"]["agressividade"], 6)

    def test_campanha_preventiva_completa_trinta_turnos(self):
        campanha = criar_campanha()
        defesas = {
            "segredos": ("cofre", "rotacao"),
            "entrada": ("validacao", "filtro"),
            "acesso": ("identidade", "bloqueio"),
            "escala": ("arquitetura", "limite"),
        }
        for _ in ATOS:
            iniciar_proximo_ato(campanha)
            duelo = campanha["duelo"]
            while duelo["fase"] != "finalizado":
                if duelo["fase"] == "crise":
                    decidir_crise(campanha)
                    continue
                ameaca_id = duelo["ameacas"][duelo["indice"]]
                ameaca = next(c for c in AMEACAS_CAMPANHA if c["id"] == ameaca_id)
                prevencao, defesa = defesas[ameaca["alvo"]]
                if prevencao not in duelo["preparadas"]:
                    jogar_carta(campanha, prevencao)
                else:
                    jogar_carta(campanha, "telemetria")
                jogar_carta(campanha, defesa)
                resolver_ataque(campanha)
            concluir_duelo(campanha)
        self.assertEqual(sum(len(d["historico"]) for d in campanha["duelos"]), 30)
        self.assertEqual(avaliar_campanha(campanha)["id"], "solido")
        self.assertEqual(resumo_campanha(campanha)["turnos"], 30)
        self.assertIn("shift_left", campanha["codex"])
        self.assertIn("telemetria", campanha["codex"])
        self.assertIn("resiliencia", campanha["codex"])
        variacao = deepcopy(campanha)
        variacao["reputacao"] = 30
        self.assertEqual(avaliar_campanha(variacao)["id"], "ressalvas")
        variacao["divida"] = 6
        self.assertEqual(avaliar_campanha(variacao)["id"], "desgaste")
        variacao["duelos"][0]["integridade"] = 0
        self.assertEqual(avaliar_campanha(variacao)["id"], "incidente")

    def test_crise_relatorio_e_retomada_em_json(self):
        campanha = criar_campanha()
        iniciar_proximo_ato(campanha)
        with tempfile.TemporaryDirectory() as pasta:
            caminho = Path(pasta) / "save.json"
            jogar_carta(campanha, "telemetria")
            salvar_campanha(campanha, caminho)
            carregada = carregar_campanha(caminho)
            self.assertEqual(carregada, campanha)
            self.assertTrue(carregada["duelo"]["revelada"])
            resolver_ataque(carregada)
            while carregada["duelo"]["fase"] != "crise":
                resolver_ataque(carregada)
            salvar_campanha(carregada, caminho)
            retomada = carregar_campanha(caminho)
            self.assertEqual(retomada["duelo"]["fase"], "crise")
            decidir_crise(retomada)
            while retomada["duelo"]["fase"] != "finalizado":
                if retomada["duelo"]["fase"] == "crise":
                    decidir_crise(retomada)
                else:
                    resolver_ataque(retomada)
            resumo = concluir_duelo(retomada)
            salvar_campanha(retomada, caminho)
            relatorio = post_mortem(carregar_campanha(caminho)["duelos"][0])
            self.assertEqual(relatorio["decisoes"][0]["escolha"], resumo["historico"][2]["crise"]["escolha"])
            self.assertTrue(relatorio["falhas"])
            self.assertIn("tradeoff", retomada["codex"])

    def test_json_corrompido_e_versao_incompativel_sao_rejeitados(self):
        with tempfile.TemporaryDirectory() as pasta:
            caminho = Path(pasta) / "save.json"
            for conteudo in ("{", json.dumps({"versao": 999, "campanha": {}}),
                             json.dumps({"versao": 1, "campanha": {"duelo": []}})):
                caminho.write_text(conteudo, encoding="utf-8")
                with self.assertRaises(ValueError):
                    carregar_campanha(caminho)
                self.assertEqual(caminho.read_text(encoding="utf-8"), conteudo)

    def test_mutirao_reduz_divida_sem_abaixo_de_zero(self):
        campanha = criar_campanha()
        campanha["divida"] = 1
        iniciar_proximo_ato(campanha)
        jogar_carta(campanha, "refatoracao")
        self.assertEqual(campanha["divida"], 0)
        self.assertEqual(campanha["duelo"]["pontos"], 1)
        self.assertIn("divida", campanha["codex"])
        with self.assertRaises(ValueError):
            jogar_carta(campanha, "refatoracao")

    def test_terminal_completo_salva_campanha_e_mostra_relatorio(self):
        campanha = criar_campanha()
        saida = io.StringIO()
        with tempfile.TemporaryDirectory() as pasta:
            caminho = Path(pasta) / "save.json"

            def salvar_teste(estado):
                salvar_campanha(estado, caminho)

            def entrada(mensagem):
                if mensagem.strip().startswith("Sua escolha (pontos:"):
                    return "0"
                if mensagem.startswith("Sua decisão:"):
                    return "1"
                self.fail(f"Pergunta inesperada: {mensagem}")

            with patch("terminal_campanha.salvar_campanha", side_effect=salvar_teste), \
                 patch("builtins.input", side_effect=entrada), redirect_stdout(saida):
                jogar_campanha(campanha)
            self.assertEqual(carregar_campanha(caminho), campanha)
        self.assertIn("FINAL DA CAMPANHA", saida.getvalue())
        self.assertIn("POST-MORTEM DA CAMPANHA", saida.getvalue())
        self.assertEqual(len(campanha["duelos"]), 3)

    def test_terminal_retomando_turno_e_crise(self):
        campanha = criar_campanha()
        with tempfile.TemporaryDirectory() as pasta:
            caminho = Path(pasta) / "save.json"
            salvar_teste = lambda estado: salvar_campanha(estado, caminho)
            with patch("terminal_campanha.salvar_campanha", side_effect=salvar_teste), \
                 patch("builtins.input", side_effect=["11", "1", "16"]), \
                 redirect_stdout(io.StringIO()):
                jogar_campanha(campanha)
            campanha = carregar_campanha(caminho)
            self.assertTrue(campanha["duelo"]["revelada"])
            self.assertEqual(campanha["duelo"]["pontos"], 3)

            while campanha["duelo"]["fase"] != "crise":
                resolver_ataque(campanha)
            salvar_campanha(campanha, caminho)
            saida = io.StringIO()
            with patch("terminal_campanha.salvar_campanha", side_effect=salvar_teste), \
                 patch("builtins.input", side_effect=["0"]), redirect_stdout(saida):
                jogar_campanha(carregar_campanha(caminho))
            self.assertEqual(carregar_campanha(caminho)["duelo"]["fase"], "crise")
            with patch("terminal_campanha.salvar_campanha", side_effect=salvar_teste), \
                 patch("builtins.input", side_effect=["1", "16"]), redirect_stdout(saida):
                jogar_campanha(carregar_campanha(caminho))
            self.assertEqual(carregar_campanha(caminho)["duelo"]["fase"], "acao")
            self.assertIn("CRISE", saida.getvalue())

    def test_menu_principal_inicia_e_retoma_campanha(self):
        saida = io.StringIO()
        with tempfile.TemporaryDirectory() as pasta:
            caminho = Path(pasta) / "save.json"
            with patch("terminal_campanha.CAMINHO_PADRAO", caminho), \
                 patch("terminal_campanha.salvar_campanha",
                       side_effect=lambda estado: salvar_campanha(estado, caminho)), \
                 patch("terminal_campanha.carregar_campanha",
                       side_effect=lambda: carregar_campanha(caminho)), \
                 patch("builtins.input",
                       side_effect=["1", "1", "11", "1", "16", "1", "2", "16", "0"]), \
                 redirect_stdout(saida):
                main()
            salva = carregar_campanha(caminho)
            self.assertTrue(salva["duelo"]["revelada"])
            self.assertEqual(salva["duelo"]["pontos"], 3)
            self.assertIn("Retomando", saida.getvalue())

if __name__ == "__main__":
    unittest.main()
