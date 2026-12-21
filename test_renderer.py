"""Composição, substituição de assets e preview sem necessidade de janela."""

import tempfile
import unittest
from copy import deepcopy
from pathlib import Path

from PIL import Image

from hikari_arena.assets_bootstrap import generate_assets
from hikari_arena.combat import advance_turn, start_game
from hikari_arena.renderer import AssetCache, Renderer, enemy_position


class TestRenderer(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory()
        cls.root = Path(cls.temp.name)
        generate_assets(cls.root)

    @classmethod
    def tearDownClass(cls):
        cls.temp.cleanup()

    def test_bootstrap_preserva_arte_existente(self):
        path = self.root / "hikari.png"
        original = path.read_bytes()
        self.assertEqual(generate_assets(self.root), [])
        self.assertEqual(path.read_bytes(), original)

    def test_nine_slice_preserva_cantos_e_usa_cache(self):
        cache = AssetCache(self.root)
        source = cache.get("paper/frame.png")
        resized = cache.nine_slice("paper/frame.png", (400, 180))
        self.assertEqual(resized.size, (400, 180))
        corner = resized.crop((0, 0, 28, 28))
        original = source.crop((0, 0, 28, 28))
        self.assertEqual(corner.getchannel("A").tobytes(), original.getchannel("A").tobytes())
        for y in range(28):
            for x in range(28):
                if original.getpixel((x, y))[3] == 255:
                    self.assertEqual(corner.getpixel((x, y)), original.getpixel((x, y)))
        self.assertIs(resized, cache.nine_slice("paper/frame.png", (400, 180)))
        self.assertEqual(cache.nine_slice("paper/button.png", (120, 40), 8).size, (120, 40))

    def test_camada_livro_e_preview_sem_acoes_de_compra(self):
        book = Image.open(self.root / "paper" / "book.png").convert("RGBA")
        self.assertEqual(book.getpixel((358, 200))[3], 255)
        renderer = Renderer(self.root)
        state = start_game(3)
        battle, zones = renderer.render(state)
        preview, preview_zones = renderer.render(state, preview=True)
        self.assertEqual(battle.size, (1280, 760))
        self.assertNotEqual(battle.getpixel((550, 210)), preview.getpixel((550, 210)))
        self.assertTrue(any(action and action[0] == "play" for _, action, _ in zones))
        self.assertTrue(all(action is None for _, action, _ in preview_zones))
        self.assertEqual(len(preview_zones), 4)

    def test_arte_por_carta_pode_ser_substituida(self):
        renderer = Renderer(self.root)
        state = start_game(3)
        state["hand"] = ["corte"]
        before, _ = renderer.render(state)
        (self.root / "cards").mkdir(exist_ok=True)
        custom = self.root / "cards" / "corte.png"
        Image.new("RGBA", (220, 150), (30, 70, 180, 255)).save(custom)
        try:
            after, _ = renderer.render(state)
            self.assertNotEqual(before.getpixel((120, 300)), after.getpixel((120, 300)))
        finally:
            custom.unlink()

    def test_erro_explicito_se_asset_ausente(self):
        with self.assertRaisesRegex(FileNotFoundError, "assets_bootstrap"):
            AssetCache(self.root).get("inexistente.png")

    def test_arte_pintada_tem_precedencia_sem_apagar_fundo_original(self):
        renderer = Renderer(self.root)
        before = renderer._background(0).getpixel((400, 250))
        path = self.root / "backgrounds" / "aurora_pintado.png"
        Image.new("RGB", (800, 540), (15, 70, 180)).save(path)
        try:
            renderer = Renderer(self.root)
            self.assertNotEqual(before, renderer._background(0).getpixel((400, 250)))
            self.assertTrue((self.root / "backgrounds" / "aurora.png").is_file())
            self.assertEqual(generate_assets(self.root), [])
            self.assertTrue(path.is_file())
        finally:
            path.unlink()

    def test_hikari_ilustrada_tem_precedencia(self):
        state = start_game(3)
        before, _ = Renderer(self.root).render(state)
        path = self.root / "hikari_pintado.png"
        Image.new("RGBA", (100, 140), (200, 15, 20, 255)).save(path)
        try:
            after, _ = Renderer(self.root).render(state)
            self.assertNotEqual(before.getpixel((704, 430)), after.getpixel((704, 430)))
            self.assertTrue((self.root / "hikari.png").is_file())
        finally:
            path.unlink()

    def test_invasor_ilustrado_tem_precedencia_e_preserva_selecao(self):
        state = start_game(3)
        before, old_zones = Renderer(self.root).render(state)
        enemy = state["enemies"][0]
        x, y = enemy_position(enemy)
        path = self.root / "enemy_pintado.png"
        Image.new("RGBA", (100, 140), (200, 15, 20, 255)).save(path)
        try:
            after, zones = Renderer(self.root).render(state)
            self.assertNotEqual(before.getpixel((x, y)), after.getpixel((x, y)))
            self.assertEqual(old_zones, zones)
            self.assertTrue((self.root / "enemy.png").is_file())
        finally:
            path.unlink()

    def test_invasores_na_mesma_distancia_continuam_selecionaveis(self):
        state = start_game(3)
        state["enemies"] = [
            {"id": i, "distance": 4, "hp": 5, "max_hp": 5, "shield": 0,
             "slow": 0, "silence": 0, "threat": "credential"}
            for i in range(5)
        ]
        _, zones = Renderer(self.root).render(state)
        for enemy in state["enemies"]:
            x, y = enemy_position(enemy)
            hit = next(action for (x1, y1, x2, y2), action, _ in reversed(zones)
                       if x1 <= x <= x2 and y1 <= y <= y2)
            self.assertEqual(hit, ("select", enemy["id"]))

    def test_ataque_inimigo_e_representado_na_arena(self):
        state = start_game(3)
        renderer = Renderer(self.root)
        normal, _ = renderer.render(state)
        effect = {
            "enemy_turn": True, "step": 13,
            "movements": [{"id": e["id"], "from": e["distance"], "to": e["distance"] - 1}
                          for e in state["enemies"]],
            "attacks": [{"id": 0, "name": "Engenharia social", "target": "hikari", "damage": 12}],
        }
        attack, zones = renderer.render(state, effect=effect)
        self.assertNotEqual(normal.tobytes(), attack.tobytes())
        self.assertFalse(any(action == ("advance",) for _, action, _ in zones))

    def test_projetil_distante_virus_e_veredito_aparecem_na_arena(self):
        state = start_game(3)
        before = deepcopy(state)
        result = advance_turn(state)
        effect = {
            "enemy_turn": True, "step": 10,
            "movements": result["movements"], "attacks": result["attacks"],
            "turn_verdict": result["turn_verdict"],
        }

        normal, _ = Renderer(self.root).render(before)
        attacked, _ = Renderer(self.root).render(before, effect=effect)

        self.assertNotEqual(normal.tobytes(), attacked.tobytes())
        self.assertEqual(result["turn_verdict"]["turn"], 1)
        self.assertTrue(any(
            attack["range_type"] == "ranged_attack" and attack["source_distance"] > 0
            for attack in result["attacks"]
        ))
        self.assertTrue(any(
            attack["range_type"] == "virus_dot" and attack["active"]
            for attack in result["attacks"]
        ))

    def test_animacao_visual_muda_por_tipo_de_golpe(self):
        state = start_game(3)
        renderer = Renderer(self.root)
        movements = [
            {"id": enemy["id"], "from": enemy["distance"], "to": enemy["distance"]}
            for enemy in state["enemies"]
        ]
        target = state["enemies"][0]
        verdict = {
            "turn": 1, "rating": "ARRISCADA",
            "summary": "Ataque recebido.", "tip": "Interrompa a ameaça.",
        }
        cases = (
            ("ranged_attack", {"windup_turns": 0}),
            ("virus_dot", {"active": True, "applied": False}),
            ("trap_armed", {"armed": True, "detonated": False}),
            ("melee", {}),
        )
        frames = []
        for range_type, details in cases:
            attack = {
                "id": target["id"], "name": "Atacante", "target": "empresa",
                "range_type": range_type, "source_distance": 5, "damage": 4,
                **details,
            }
            frame, _ = renderer.render(state, effect={
                "enemy_turn": True, "step": 10, "attacks": [attack],
                "movements": movements, "turn_verdict": verdict,
            })
            frames.append(frame.tobytes())

        self.assertEqual(len(set(frames)), len(cases))

    def test_tema_futurista_altera_visual_sem_mudar_layout_ou_estado(self):
        state = start_game(3)
        original_state = deepcopy(state)
        field, field_zones = Renderer(self.root).render(state)
        future, future_zones = Renderer(self.root, theme="futuristic").render(state)

        self.assertNotEqual(field.tobytes(), future.tobytes())
        self.assertEqual(field_zones, future_zones)
        self.assertEqual(
            {key: value for key, value in state.items() if key != "rng"},
            {key: value for key, value in original_state.items() if key != "rng"},
        )
        with self.assertRaisesRegex(ValueError, "Tema desconhecido"):
            Renderer(self.root, theme="unknown")


if __name__ == "__main__":
    unittest.main()
