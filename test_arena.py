"""Regras do protótipo visual testadas sem abrir janela."""

import unittest

from hikari_arena import combat
from hikari_arena.cards import CARDS, STARTING_DECK
from hikari_arena.state import draw_hand


class TestArena(unittest.TestCase):
    def setUp(self):
        self.state = combat.start_game(seed=3)

    def card(self, card_id, target=0, ram=4, overclock=False):
        self.state["hand"] = [card_id]
        self.state["ram"] = ram
        combat.select_enemy(self.state, target)
        return combat.play_card(self.state, 0, overclock)

    def test_corte_quebra_escudo_e_causa_dano(self):
        enemy = self.state["enemies"][1]
        self.card("corte", target=1)
        self.assertEqual(enemy["shield"], 0)
        self.assertEqual(enemy["hp"], 2)
        self.assertEqual(self.state["selected"], 1)

    def test_carga_atinge_proximo_mas_nao_distante(self):
        far = self.state["enemies"][2]
        self.card("carga")
        self.assertEqual(len(self.state["enemies"]), 3)
        self.assertEqual(self.state["enemies"][0]["hp"], 1)
        self.assertEqual(self.state["enemies"][1]["hp"], 5)
        self.assertEqual(far["hp"], far["max_hp"])

    def test_exploit_atrasa_e_dreno_recupera_ram_ao_abater(self):
        enemy = self.state["enemies"][0]
        self.card("lag")
        combat.advance_turn(self.state)
        self.assertEqual(enemy["distance"], 4)
        self.assertEqual(enemy["slow"], 0)
        enemy["hp"] = 2
        self.card("ram", ram=1)
        self.assertEqual(self.state["ram"], 2)
        self.assertNotIn(enemy, self.state["enemies"])

    def test_silencio_impede_acao_por_um_turno(self):
        enemy = self.state["enemies"][0]
        self.card("silencio")
        combat.advance_turn(self.state)
        self.assertEqual((enemy["distance"], enemy["silence"]), (4, 0))
        combat.advance_turn(self.state)
        self.assertEqual(enemy["distance"], 3)

    def test_overclock_explicito_bonus_feedback_e_bloqueio(self):
        enemy = self.state["enemies"][1]
        enemy["hp"] = 20
        with self.assertRaises(ValueError):
            self.card("iaijutsu", target=1, ram=0)
        self.assertEqual(self.state["hand"], ["iaijutsu"])
        result = combat.play_card(self.state, 0, True)
        self.assertEqual(enemy["hp"], 9)
        self.assertEqual(result["feedback"], 4)
        self.assertEqual(self.state["integrity"], 96)
        self.assertTrue(self.state["overclock_locked"])
        with self.assertRaises(ValueError):
            self.card("lag", target=1, ram=0, overclock=True)
        combat.advance_turn(self.state)
        self.assertFalse(self.state["overclock_locked"])

    def test_compra_descarte_reembaralha_sem_perder_cartas(self):
        state = self.state
        state["discard"].extend(state["hand"])
        state["hand"].clear()
        state["discard"].extend(state["draw"])
        state["draw"].clear()
        draw_hand(state)
        self.assertEqual(len(state["hand"]), 4)
        self.assertCountEqual(state["hand"] + state["draw"] + state["discard"], STARTING_DECK)

    def test_rompimento_fim_de_onda_e_economia(self):
        state = self.state
        for enemy in state["enemies"]:
            enemy["distance"] = 1
            enemy["range_type"] = "melee"
        result = combat.advance_turn(state)
        self.assertEqual(result["damage"], 36)
        self.assertEqual(state["phase"], "report")
        self.assertEqual(state["report"]["payment"], 10)
        self.assertEqual(len(result["attacks"]), 3)
        self.assertEqual(state["report"]["attacks"], result["attacks"])
        combat.repair(state)
        self.assertEqual((state["integrity"], state["money"]), (84, 5))
        with self.assertRaises(ValueError):
            combat.buy_card(state, "ram")
        self.assertEqual(state["money"], 5)
        combat.next_wave(state)
        self.assertEqual((state["phase"], state["wave"]), ("battle", 1))

    def test_ataque_contra_hikari_drena_ram_se_houver_proximo_turno(self):
        state = self.state
        enemy = state["enemies"][0]
        enemy["distance"] = 1
        for other in state["enemies"][1:]:
            other["range_type"] = "melee"
        result = combat.advance_turn(state)
        self.assertEqual(result["attacks"][0]["target"], "hikari")
        self.assertEqual((result["damage"], state["integrity"], state["ram"]), (12, 88, 3))
        self.assertEqual(state["wave_attacks"], result["attacks"])
        self.assertEqual(result["movements"][0]["status"], "ataque")

    def test_controle_interrompe_ataque_e_prevenir_evitar_dano(self):
        state = self.state
        enemy = state["enemies"][0]
        enemy["distance"] = 1
        for other in state["enemies"][1:]:
            other["range_type"] = "melee"
        self.card("silencio")
        blocked = combat.advance_turn(state)
        self.assertEqual((blocked["damage"], blocked["attacks"]), (0, []))
        self.assertEqual(blocked["movements"][0]["status"], "silencio")
        enemy["hp"] = 1
        self.card("lag")
        self.assertNotIn(enemy, state["enemies"])
        self.assertEqual(state["integrity"], 100)

    def test_ataque_na_empresa_nao_drena_foco(self):
        state = self.state
        state["enemies"][1]["distance"] = 1
        for other in (state["enemies"][0], state["enemies"][2]):
            other["range_type"] = "melee"
        result = combat.advance_turn(state)
        self.assertEqual(result["attacks"][0]["target"], "empresa")
        self.assertEqual((state["integrity"], state["ram"]), (88, 4))

    def test_compra_efetiva_e_tres_ondas_concluidas(self):
        state = self.state
        for wave in range(3):
            state["enemies"] = [state["enemies"][0]]
            state["enemies"][0]["distance"] = 1
            state["enemies"][0]["range_type"] = "melee"
            combat.advance_turn(state)
            self.assertEqual(state["phase"], "report")
            if wave == 0:
                before = state["discard"].count("ram")
                combat.buy_card(state, "ram")
                self.assertEqual(state["discard"].count("ram"), before + 1)
            combat.next_wave(state)
        self.assertEqual(state["phase"], "won")
        self.assertEqual(state["wave"], 2)

    def test_ataque_remoto_e_virus_dao_dano_no_turno_um(self):
        state = combat.start_game(seed=3)
        ranged = next(enemy for enemy in state["enemies"]
                      if enemy["range_type"] == "ranged_attack")
        virus = next(enemy for enemy in state["enemies"]
                     if enemy["range_type"] == "virus_dot")
        self.assertEqual((ranged["windup_turns"], ranged["windup_remaining"]), (0, 0))
        self.assertGreater(ranged["distance"], 0)

        result = combat.advance_turn(state)
        shot = next(attack for attack in result["attacks"]
                    if attack["range_type"] == "ranged_attack")
        infection = next(attack for attack in result["attacks"]
                         if attack["range_type"] == "virus_dot")
        verdict = result["turn_verdict"]

        self.assertEqual((shot["source_distance"], shot["damage"]), (5, 12))
        self.assertTrue(infection["applied"])
        self.assertTrue(infection["active"])
        self.assertEqual(infection["damage"], 5)
        self.assertEqual(result["damage"], 17)
        self.assertEqual(state["integrity"], 83)
        self.assertEqual(state["turn"], 1)
        self.assertEqual(verdict["rating"], "ARRISCADA")
        self.assertEqual(verdict["deltas"]["integrity"], -17)
        self.assertEqual(virus["virus_remaining"], 3)
        print(
            "[DEBUG] Onda 1 / Turno 1: ranged_attack a distância "
            f"{shot['source_distance']} causou -{shot['damage']}; "
            f"virus_dot causou -{infection['damage']}; dano total "
            f"-{result['damage']}; veredito {verdict['rating']}."
        )

    def test_derrota_por_feedback_nao_paga_onda(self):
        self.state["integrity"] = 4
        self.state["heat"] = 2
        self.state["enemies"] = [self.state["enemies"][0]]
        self.state["enemies"][0]["hp"] = 1
        self.card("lag", ram=0, overclock=True)
        self.assertEqual(self.state["phase"], "lost")
        self.assertEqual(self.state["money"], 0)

    def test_catalogo_referencia_cartas_validas(self):
        self.assertTrue(all(card in CARDS for card in STARTING_DECK))
        self.assertTrue(all(card in CARDS for card in combat.SHOP))


if __name__ == "__main__":
    unittest.main()
