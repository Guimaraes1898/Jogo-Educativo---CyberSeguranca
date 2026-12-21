"""Entradas Tkinter ligadas ao compositor e às regras de combate."""

import argparse
from copy import deepcopy
import tkinter as tk

from PIL import ImageTk

from . import combat
from .cards import CARDS
from .renderer import Renderer, SIZE, enemy_position


class ArenaApp:
    def __init__(self, root, preview=False, theme="field"):
        self.root = root
        self.preview = preview
        self.theme = theme
        theme_label = " • Futurista" if theme == "futuristic" else ""
        root.title("Hikari • Guardiã da Rede" + theme_label +
                   (" — Preview" if preview else ""))
        root.resizable(False, False)
        self.canvas = tk.Canvas(root, width=SIZE[0], height=SIZE[1], highlightthickness=0)
        self.canvas.pack()
        self.renderer = Renderer(theme=theme)
        self.state = combat.start_game()
        self.overclock = False
        self.hovered = None
        self.hotspots = []
        self.effect = None
        self.animation_state = None
        self.enemy_turn_running = False
        self.animation_id = 0
        self._after_ids = set()
        root.bind("<Destroy>", self._on_destroy, add="+")
        self.canvas.bind("<Button-1>", self._click)
        self.canvas.bind("<Motion>", self._motion)
        self.canvas.bind("<Leave>", self._leave)
        root.bind("<space>", lambda _event: self.advance() if not self.preview and
                  self.state["phase"] == "battle" else None)
        for number in range(1, 5):
            root.bind(str(number), lambda _event, i=number-1: self.play(i) if not self.preview else None)
        self.render()

    def render(self):
        image, self.hotspots = self.renderer.render(
            self.animation_state if self.animation_state is not None else self.state,
            self.overclock, self.hovered, self.preview, self.effect
        )
        self.photo = ImageTk.PhotoImage(image, master=self.root)
        self.canvas.delete("all")
        self.canvas.create_image(0, 0, image=self.photo, anchor="nw")

    def _hit(self, event):
        for (x1, y1, x2, y2), action, card_id in reversed(self.hotspots):
            if x1 <= event.x <= x2 and y1 <= event.y <= y2:
                return action, card_id
        return None, None

    def _click(self, event):
        if self.enemy_turn_running:
            return
        action, _ = self._hit(event)
        if not action:
            return
        name, *arguments = action
        handlers = {
            "play": self.play, "select": self.select, "overclock": self.toggle_overclock,
            "advance": self.advance, "repair": self.repair, "buy": self.buy,
            "next": self.next_wave, "restart": self.restart,
        }
        handlers[name](*arguments)

    def _motion(self, event):
        action, card_id = self._hit(event)
        self.canvas.configure(cursor="hand2" if action else "")
        if self.hovered != card_id:
            self.hovered = card_id
            self.render()

    def _leave(self, _event):
        if self.hovered is not None:
            self.hovered = None
            self.render()

    def _schedule(self, delay, callback):
        def run():
            self._after_ids.discard(job)
            callback()

        job = self.root.after(delay, run)
        self._after_ids.add(job)

    def _on_destroy(self, event):
        if event.widget is self.root:
            for job in self._after_ids:
                self.root.after_cancel(job)
            self._after_ids.clear()

    def _action(self, operation, *args):
        try:
            result = operation(self.state, *args)
        except ValueError as error:
            self.state["log"] = str(error)
            result = None
        self.render()
        return result

    def toggle_overclock(self):
        self.overclock = not self.overclock
        self.render()

    def select(self, enemy_id):
        self._action(combat.select_enemy, enemy_id)

    def play(self, index):
        if self.enemy_turn_running:
            return
        target = next((e for e in self.state["enemies"] if e["id"] == self.state["selected"]), None)
        position = enemy_position(target) if target else (850, 400)
        result = self._action(combat.play_card, index, self.overclock)
        if result is not None:
            self._animate(position, CARDS[result["card"]]["type"], result["feedback"] > 0)

    def advance(self):
        if self.enemy_turn_running:
            return
        previous = deepcopy(self.state)
        try:
            result = combat.advance_turn(self.state)
        except ValueError as error:
            self.state["log"] = str(error)
            self.render()
            return
        self.animation_id += 1
        self.enemy_turn_running = True
        self.animation_state = previous
        self.animation_state["turn_verdict"] = result["turn_verdict"]
        self.animation_state["log"] = "Turno inimigo: observe o avanço e o ataque."
        self._animate_enemy_turn(result, self.animation_id)

    def repair(self):
        self._action(combat.repair)

    def buy(self, card_id):
        self._action(combat.buy_card, card_id)

    def next_wave(self):
        self._action(combat.next_wave)

    def restart(self):
        self.state = combat.start_game()
        self.overclock = False
        self.hovered = None
        self.animation_id += 1
        self.effect = None
        self.animation_state = None
        self.enemy_turn_running = False
        self.render()

    def _animate_enemy_turn(self, result, animation_id):
        last_step = 16 if result["attacks"] else 6

        def frame(step):
            if animation_id != self.animation_id:
                return
            if step > last_step:
                self.effect = None
                self.animation_state = None
                self.enemy_turn_running = False
                self.render()
                return
            if step >= 13:
                self.animation_state["integrity"] = self.state["integrity"]
                if self.state["phase"] == "battle":
                    self.animation_state["ram"] = self.state["ram"]
                self.animation_state["turn_verdict"] = result["turn_verdict"]
                self.animation_state["log"] = result["turn_verdict"]["summary"]
            self.effect = {"enemy_turn": True, "step": step,
                           "movements": result["movements"], "attacks": result["attacks"],
                           "turn_verdict": result["turn_verdict"]}
            self.render()
            self._schedule(50, lambda: frame(step+1))

        frame(0)

    def _animate(self, target, kind, feedback):
        self.animation_id += 1
        animation_id = self.animation_id

        def frame(step):
            if animation_id != self.animation_id:
                return
            if step > 11:
                self.effect = None
                self.render()
                if feedback:
                    self._animate_flash()
                return
            self.effect = {"target": target, "kind": kind, "step": step}
            self.render()
            self._schedule(30, lambda: frame(step+1))

        frame(0)

    def _animate_flash(self):
        self.animation_id += 1
        animation_id = self.animation_id
        self.effect = {"flash": True}
        self.render()

        def clear():
            if animation_id == self.animation_id:
                self.effect = None
                self.render()

        self._schedule(180, clear)


def main():
    parser = argparse.ArgumentParser(description="Hikari — defesa por cartas")
    parser.add_argument("--preview", action="store_true", help="Exibe cartas, HUD e livro lado a lado.")
    parser.add_argument("--theme", choices=("field", "futuristic"), default="field",
                        help="Escolhe a direção de arte (field ou futuristic).")
    args = parser.parse_args()
    root = tk.Tk()
    ArenaApp(root, preview=args.preview, theme=args.theme)
    root.mainloop()


if __name__ == "__main__":
    main()
