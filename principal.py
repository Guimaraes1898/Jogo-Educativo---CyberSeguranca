"""Ponto de entrada do jogo e seleção de modo."""

from terminal import iniciar
from terminal_campanha import menu_campanha
from salvamento import ErroSalvamento


def main():
    while True:
        print("\n=== GUARDIÃ DO CÓDIGO ===")
        print("[1] Campanha | [2] Duelo original | [0] Sair")
        escolha = input("Sua escolha: ").strip()
        if escolha == "0":
            return
        if escolha == "1":
            try:
                menu_campanha()
            except (OSError, ErroSalvamento) as erro:
                print(f"Não foi possível salvar ou carregar a campanha: {erro}")
                print("O último salvamento válido foi preservado, quando disponível.")
        elif escolha == "2":
            iniciar()
        else:
            print("Escolha um dos números apresentados.")


if __name__ == "__main__":
    try:
        main()
    except (EOFError, KeyboardInterrupt):
        print("\nJogo encerrado. A campanha mantém o último salvamento automático.")
