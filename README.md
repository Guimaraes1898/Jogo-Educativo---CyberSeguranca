# Guardiã do Código

## Hikari — Guardiã da Rede: edição ilustrada

O jogo usa **Tkinter + Pillow**: Tkinter abre a janela e Pillow compõe os
PNGs, máscaras, textura e transparência por software. Não é necessário
Pygame, NumPy, GPU ou shaders. No VS Code, selecione um interpretador Python
com Tkinter, abra o terminal nesta pasta e execute:

```powershell
python -m pip install -r requirements.txt
python -m hikari_arena.assets_bootstrap
python -m hikari_arena.main
```

O gerador cria apenas imagens ausentes; não substitui imagens existentes.
Para inspecionar cartas, HUD e livro lado a lado, sem alterar a campanha:

```powershell
python -m hikari_arena.main --preview
```

Para testar a direção de arte futurista de fantasia sombria (HUD holográfico,
portais, tons azul-noite e ciano), sem alterar as regras da campanha:

```powershell
python -m hikari_arena.main --theme futuristic
```

Também é possível abrir esse visual diretamente no preview:

```powershell
python -m hikari_arena.main --preview --theme futuristic
```

O tema original de diário ilustrado continua como padrão (`--theme field`).
O visual futurista é uma interpretação original de anime de fantasia urbana,
sem reutilizar personagens ou artes de outras obras.

Os três cenários, Hikari, invasores e ilustrações das categorias de carta foram
gerados como artes originais inspiradas na referência. Os pergaminhos e demais
elementos continuam provisórios. O bootstrap gera esses elementos
locais e não recria as ilustrações pintadas. Para regenerar os arquivos
procedurais, inclusive os substituídos por você, existe
`python -m hikari_arena.assets_bootstrap --force`: **esse comando sobrescreve
os arquivos procedurais existentes**, mas não as imagens `_pintado.png`.

Uma janela de 1280 × 760 pixels apresenta o console de cartas à esquerda e
o campo à direita. Clique em um invasor e depois em uma carta (ou use as
teclas 1 a 4); passe o mouse sobre a carta para ler seu efeito e a explicação
educativa. **Executar / Avançar turno** ou Espaço move os invasores e renova
a RAM. Corte quebra escudos, Carga atinge inimigos próximos e Exploit controla
o alvo ou recupera RAM. Selecione um invasor para ver sua ameaça, o alvo e
quantos turnos faltam para o ataque. Ações `ranged_attack`, `virus_dot` e
`trap_armed` são resolvidas antes do avanço: projéteis podem atingir à distância
no primeiro turno, vírus aplicam dano periódico e armadilhas mostram sua
detonação. O veredito da rodada e os efeitos aparecem na arena. Invasores de
combate corpo a corpo continuam avançando até alcançar a defesa. Um ataque à
Hikari também reduz em 1 a RAM do turno seguinte
se ainda houver combate (até o limite de 1 RAM restante). Não há barra de vida
separada para ela: a integridade representa a defesa conjunta da empresa.
Cartas de controle atrasam ou interrompem o avanço; derrotar o invasor antes
do ataque evita o dano. O relatório registra os ataques que atravessaram.

Ative **Overclock** para permitir gastar além da RAM: cada ponto excedente
acrescenta um ponto de dano e calor, até 3 pontos excedentes por turno. Ao
atingir 3 de calor, o feedback causa 4 de dano à integridade e bloqueia novo
excesso até o turno seguinte. O calor restante diminui em 1 ao avançar.
Quando a onda termina, o relatório paga moedas para reparos e cartas; avance
até concluir as três ondas. O protótipo não possui salvamento: a campanha
de terminal e seu arquivo de save permanecem independentes e inalterados.

### Substituir por arte definitiva

Substitua os arquivos na pasta `hikari_arena\assets` e reinicie o jogo:

| Arquivo | Uso e formato recomendado |
| --- | --- |
| `backgrounds\aurora_pintado.png`, `commerce_pintado.png`, `torre_pintado.png` | Cenários ilustrados dos três atos; PNG horizontal, redimensionado para o campo. |
| `backgrounds\aurora.png`, `commerce.png`, `torre.png` | Cenários procedurais usados quando a respectiva imagem `_pintado.png` não existe. |
| `hikari_pintado.png` | Hikari ilustrada em PNG transparente; é ajustada proporcionalmente ao campo. |
| `enemy_pintado.png` | Invasor ilustrado em PNG transparente; é ajustado proporcionalmente ao campo. |
| `hikari.png`, `enemy.png` | Sprites provisórios usados se suas versões `_pintado.png` não existirem. |
| `icons\corte_pintado.png`, `carga_pintado.png`, `exploit_pintado.png` | Ilustrações de cada categoria; recortadas centralmente para caber na carta. |
| `icons\corte.png`, `carga.png`, `exploit.png` | Ícones procedurais usados quando a respectiva imagem `_pintado.png` não existe. |
| `cards\<id>.png` | Arte opcional individual, por exemplo `cards\corte.png`; substitui o ícone da categoria para essa carta. Use 220 × 150, transparente. |
| `paper\washi.png` | Textura RGB ou RGBA 256 × 256; aplicada por multiplicação suave sobre cada fundo e como base da tela. Branco escurece menos; a transparência não controla a intensidade. |
| `paper\frame.png`, `card.png` | Molduras RGBA 256 × 256 com margem de 28 pixels preservada pelo nine-slice. |
| `paper\button.png` | Moldura RGBA 256 × 60, com margem de 8 pixels preservada. |
| `paper\book.png` | Livro aberto RGBA 720 × 430; deixe a área central e as páginas adequadas para os textos e botões. |
| `paper\seal.png` | Selo RGBA 150 × 150, redimensionado pelo jogo. |
| `paper\vignette.png` | Opcional: PNG RGBA sobreposto à tela inteira; se ausente, é usada uma vinheta procedural discreta. |

O cache e o nine-slice ficam em `renderer.py`; os caminhos estão em
`BACKGROUNDS`, `PAINTED_BACKGROUNDS`, `ICONS` e `PAINTED_ICONS`. O desenho
mantém fundo, personagens, cartas, pergaminhos, textura e vinheta em camadas
separadas. As artes são originais, não reproduções dos arquivos da referência.
Se um arquivo obrigatório estiver ausente, execute novamente o bootstrap;
arquivos presentes, mesmo corrompidos, não são substituídos silenciosamente.

- `hikari_arena\state.py`, `cards.py` e `combat.py`: estado e regras puras.
- `hikari_arena\assets_bootstrap.py`: geração local dos PNGs provisórios.
- `hikari_arena\renderer.py`: composição em camadas, cache e nine-slice.
- `hikari_arena\main.py`: janela, entradas e animações.
- `ui_deck.py` e `ui_arena.py` são a interface antiga, preservada mas não
  utilizada pela edição ilustrada.
- `test_arena.py` e `test_renderer.py`: testes sem abrir a janela.

## Campanha original de terminal

Um jogo educativo de terminal sobre desenvolver sistemas seguros desde o
início. Não é necessário saber programar para jogar nem instalar bibliotecas
externas.

## Começar

Abra esta pasta no VS Code e execute no terminal:

```powershell
python principal.py
```

Escolha **Campanha** para acompanhar Hikari em três empresas: uma startup em
fase de MVP, um e-commerce sob pressão e uma rede crítica. Cada ato tem até
10 turnos; um incidente que zere a integridade encerra o ato antecipadamente,
mas a campanha continua com as cicatrizes acumuladas. No mesmo menu,
**Duelo original** mantém a versão anterior.

A duração depende da leitura e das decisões: os três atos oferecem até 30
turnos, sem temporizador. A duração de 15 a 30 minutos não foi cronometrada
com jogadores.

## Como jogar a campanha

Digite o número da opção desejada e pressione Enter. Selecione uma carta para
ver sua explicação e confirme se quer ativá-la; há também uma opção para ler
todos os detalhes antes de escolher. Não é necessário digitar código.

- Cada turno oferece 4 pontos de engenharia/defesa, renovados no seguinte.
- Prevenções duram o ato e reduzem em 6 o dano da ameaça correspondente.
  Defesas correspondentes reduzem 8; com sua prevenção associada, reduzem
  mais 6. Por exemplo: Cofre de segredos + Rotação preparada, ou Validação
  desde a origem + Filtro de entrada.
- Telemetria revela a próxima intenção antes do ataque. Investigação também
  trata um alerta ignorado; o Mutirão de segurança reduz a dívida em 1.
- Digite `0` no menu de cartas para enfrentar o ataque. Use a opção de salvar
  e sair para interromper a campanha.

Danos de pelo menos 10 geram um ponto de dívida; sofrer dano sem defesa ativa
ou resposta registra um alerta ignorado. A dívida aumenta o dano inicial dos
ataques do próximo ato em 2 por ponto, até 10. A partir de 3 pontos de dívida,
cada ataque desencadeia uma crise; ameaças críticas também o fazem quando
causam dano. Alertas e dívida podem alterar a sequência de ameaças do próximo
ato. Os perfis do atacante são determinísticos e variam entre empresas.

Uma crise pausa o duelo até que uma escolha seja feita. Cada opção tem custos:
conter pode reduzir a disponibilidade, enquanto adiar pode prejudicar
integridade, reputação e dívida. A disponibilidade é uma métrica abstrata:
perdas de receita ou horas de interrupção não são simuladas individualmente.
Os números são simplificações educativas, não garantias de proteção real.

Ao fim de cada ato, o post-mortem agrupa danos por origem e registra as
decisões de crise. Ao fim da campanha, há um resumo geral e um dos quatro
finais. O codex é desbloqueado ao explorar cartas, ameaças e crises, e pode
ser consultado no menu durante o duelo.

## Salvar e continuar

A campanha é salva automaticamente após cada decisão em
`campanha_salva.json`, na pasta do jogo. O menu **Continuar campanha salva**
retoma o turno, as cartas ativadas e eventuais crises pendentes. Iniciar uma
nova campanha pede confirmação antes de substituir um salvamento existente.
Se o arquivo for inválido ou incompatível, o jogo informa o erro sem apagá-lo.

## Organização

- `cartas.py`, `crises.py` e `atos.py`: catálogo, cenários e história.
- `campanha.py`: estado e regras da campanha, independentes do terminal.
- `relatorios.py`: post-mortem, codex e finais da campanha.
- `salvamento.py`: gravação e leitura do JSON.
- `terminal_campanha.py`: menus e narrativa da campanha.
- `protagonista.py`, `duelo.py`, `finais.py` e `terminal.py`: protagonista e
  duelo original; `principal.py` seleciona o modo.
- `ensaio.py`: demonstração independente da primeira etapa, sem salvamento.

Uma interface gráfica futura pode usar as regras e os relatórios sem depender
dos menus de terminal.

Para executar os testes:

```powershell
python -m unittest -v
```
