# Guardiã do Código — campanha 2D

Hikari protege pessoas e sistemas em uma campanha de cinco atos no Godot 4.
Esta versão foi testada no Godot 4.8; a compatibilidade com 4.4.1 não foi verificada.
Não é necessário programar para jogar. A arena usa uma direção cyber-monarch
original: cenários ilustrados em azul-violeta, ícones de segurança e Hikari
e os invasores como cyber-samurais em ilustrações de anime, com armadura
segmentada e lâminas de energia.
As reações do retrato acompanham os vereditos e as ações inimigas; não há
dependências externas.

As ilustrações geradas ficam em `assets/personagens/`: `hikari_cyber_samurai.png`
é usada na arena e no mapa; `invasor_01.png` a `invasor_05.png` alternam na
arena. Nexo usa a ilustração própria `nexo_cyber_samurai.png` no ato final.
A escolha dos invasores comuns depende do turno e do número de atos concluídos,
sem revelar a ameaça e sem mudar as regras; ao retomar um save, a aparência é
restaurada.
Para substituir as artes, mantenha PNGs transparentes de corpo inteiro nesses
caminhos. `HikariDuel.gd` ajusta a escala e mantém as animações dos personagens.
Os fundos `assets/arte/mapa.png`, `arena.png` e `cartas.png` podem ser trocados
por ilustrações de mesma função. Para substituir Nexo, mantenha PNG transparente
de corpo inteiro em `assets/personagens/nexo_cyber_samurai.png`. O mapa preserva
o caminho interativo; na arena,
os indicadores e golpes são desenhados por cima do cenário. As cartas combinam
o fundo com ícones próprios de cada controle de segurança.

## Abrir e jogar

1. Abra o **Godot 4.4.1**, escolha **Importar** e selecione
   `Godot4/project.godot`.
2. Pressione **F5** para abrir o mapa. Escolha **Nova campanha** ou
   **Continuar save**; uma nova campanha pede confirmação antes de substituir
   o progresso anterior.
3. Selecione um castelo desbloqueado e clique em **Entrar no castelo**.
   Hikari percorre o caminho entre os castelos; os concluídos mostram suas
   cicatrizes e permitem **Rever relatório**. A progressão é linear. Ao iniciar
   o primeiro ato, avance ou pule a abertura do episódio; retomar um duelo
   não repete a abertura.
4. No primeiro acesso à arena, leia ou pule o tutorial. Use **Tutorial** no
   rodapé para revê-lo. A vitalidade compartilhada da empresa e de Hikari
   aparece como **EMPRESA** no alto. A mão contém cinco cartas sorteadas.
   Passe o mouse ou use o teclado para inspecionar uma carta; os detalhes
   fecham ao sair da carta ou mover o foco. Clique ou pressione Enter para
   ativá-la quando estiver pronta. Cada carta mostra o custo **EN**, o
   dano ao invasor (**ATQ**), sua defesa (**DEF**) ou efeito e o estado
   **PRONTA**, **PREPARADA**, **USADA** ou **SEM ENERGIA**. A defesa
   indicada depende do alvo do ataque. Cartas indisponíveis
   continuam inspecionáveis. **Detalhes** reabre a última carta inspecionada
   e a situação geral do duelo para leitura com rolagem.
5. Clique em **Enfrentar ataque**. Em uma crise, compare impactos e a explicação
   **Na prática** antes de escolher; não há uma resposta universal. Ao fim do
   ato, abra o post-mortem e responda à reflexão opcional, sem nota ou penalidade,
   antes de voltar ao mapa para entrar no
   castelo seguinte. No primeiro duelo, Hikari orienta as escolhas no rodapé e
   comenta o dano e a redução reais do primeiro ataque. Depois do quinto
   ato, leia o final da campanha.
6. O botão **Codex** mostra conceitos desbloqueados por cartas, crises e
   cicatrizes. Cada conceito inclui uma pergunta de revisão e uma aplicação
   revelável. Use **Salvar** ou confie no salvamento automático.
7. Ao derrotar Nexo e terminar o confronto com integridade acima de zero, você
   conclui a campanha e recebe o **Troféu Guardião da Rede**, acompanhado de uma
   mensagem que reconhece a importância de profissionais de cibersegurança.

## Jogar no navegador

O workflow `.github/workflows/deploy-pages.yml` exporta o projeto para Web
com Godot 4.8 e publica o resultado no GitHub Pages quando há alterações em
`Godot4/` na branch `main`. O preset Web usa exportação sem threads, que não
depende de cabeçalhos especiais do servidor.

Na primeira publicação, abra **Settings → Pages** no repositório e selecione
**GitHub Actions** como fonte. Depois que o workflow terminar com sucesso, o
jogo estará disponível em
`https://guimaraes1898.github.io/Jogo-Educativo---CyberSeguranca/`.

## Roteiro rápido: duelo e transição

1. Inicie uma campanha e entre no **Castelo Aurora**. Leia o tutorial e
   inspecione as cinco cartas sorteadas.
2. Compare o custo com a energia disponível. Prepare uma prevenção e combine-a
   com uma defesa compatível quando as cartas aparecerem; os combos não são
   garantidos em todos os turnos.
3. Enfrente o ataque, ou reduza a vida do invasor a zero para neutralizá-lo.
   Se houver crise, compare as consequências antes de escolher.
4. Ao fim do ato, abra o **post-mortem**, confira as dicas e siga pelo mapa
   para a **Fortaleza Commerce**.

## Campanha e regras

- **Ato 1 — Startup de Pagamentos:** segredos, entradas e fundamentos.
- **Ato 2 — E-commerce sob Pico:** autenticação, abuso, escala e checkout.
- **Ato 3 — Infraestrutura Crítica:** dependências, contenção e continuidade.
- **Ato 4 — Rede de Confiança:** fornecedores, integrações e continuidade.
- **Ato 5 — Núcleo da Sombra:** Hikari enfrenta Nexo, o Arquiteto do Vazio.

O catálogo tem 14 cartas, 6 combos e 25 ameaças. Em cada turno são sorteadas
cinco cartas distintas. A mão inclui pelo menos uma defesa e uma prevenção
ainda não preparada; se todas as prevenções estiverem preparadas, entram outras
cartas em seu lugar. Prevenções já preparadas não voltam à mão nos turnos
seguintes. Prevenções permanecem preparadas durante o ato e defesas, respostas e
investigações valem para o turno. A energia começa em 4 e é renovada a cada
rodada, sujeita à consequência de energia da crise anterior. Uma consequência
de energia não se aplica se não houver próxima rodada.

Cada invasor comum começa com **15 de vida**, exibida junto da energia no HUD.
Hikari arremessa uma carta para cada ação: cartas que reduzem dano causam ao
invasor um valor igual à sua redução, independentemente do alvo; isso não
revela a intenção escondida. Investigação causa 2 de dano quando revela a
ameaça, reduz alertas ou limpa um vírus; engenharia causa 2 quando reduz
dívida. Se não trouxerem esses benefícios, causam 0. Ao chegar a zero, o
invasor é neutralizado antes da ação atual, e o turno avança automaticamente
após resolver os efeitos anteriores. Vírus, armadilhas e projéteis que já
estavam ativos continuam podendo causar dano ou provocar crise. O próximo
invasor começa com 15 de vida; se o ato terminar, o relatório fica disponível.
O dano é uma representação educativa simplificada, não um ataque real.

### Big boss: Nexo

Nexo acredita que equipes pressionadas sempre deixarão a segurança para depois.
Seu duelo começa com uma abertura de história que pode ser pulada. Ele possui
**36 de vida**, que permanece entre turnos, e cinco ações planejadas. Enquanto
nenhuma prevenção estiver preparada, seu escudo reduz em 2 o dano de cada carta
que não seja de prevenção, até o mínimo de zero. Jogar uma prevenção rompe o
escudo para o restante do ato; a própria carta de prevenção já causa seu dano
normal. O ATQ mostrado na carta considera o escudo.

Zerar a vida de Nexo cancela a ação atual e encerra o ato após os efeitos
anteriores e eventuais crises. Se a integridade acabar ou os cinco turnos
terminarem com Nexo ainda vivo, a campanha tem um desfecho de derrota. O
histórico e os finais também consideram as cicatrizes dos atos anteriores.

Cada ato usa uma sequência fixa de ameaças descrita nos dados. A IA acrescenta
pressão ao iniciar o ato conforme a dívida e, nos atos 2 e 3, os alertas
ignorados herdados, até o limite definido para o ato. As cicatrizes são
**dívida**, **alertas ignorados** e **reputação**; elas persistem entre atos.
Um ataque que cause pelo menos 10 de dano acrescenta dívida. Sofrer dano sem
defesa ativa ou resposta acrescenta um alerta. Uma ameaça crítica que cause
dano, ou dívida de pelo menos 3, dispara uma crise.

As ameaças também têm ação e alcance próprios: projéteis podem ser imediatos
ou ter preparação (`windup_turns`); vírus causam dano periódico até expirarem
ou serem limpos por investigação; armadilhas mostram sua condição e detonam
quando ela é satisfeita; avanços acumulam pressão e só causam dano ao completar
o ciclo. Prevenções Shift-Left reduzem o dano por alvo e, quando declaram
`intercepts` compatível, podem interceptar a ação antes do impacto. A arena
anima projéteis e indica infecção, armadilha armada e pressão de avanço.
Esses estados e ações pendentes são mantidos no salvamento.

Cada carta, ataque e decisão de crise gera um veredito **ÓTIMA**,
**PRAGMÁTICA**, **ARRISCADA** ou **CUSTOSA**, com resumo, dica e deltas de
integridade, energia e dívida. São avaliações contextuais, não respostas
universais. A avaliação da carta não revela a intenção oculta; a eficácia
real é considerada depois do ataque. Os deltas de cada carta registram sua
energia gasta; os do ataque não confundem a recarga automática com ganho da
jogada. Na crise, energia registra a alteração efetiva da próxima rodada.
O post-mortem preserva avaliações, falhas por dano e escolhas de crise.
Cada veredito conecta a decisão a uma aplicação no mundo real; a prática aparece
no rodapé e, com o resumo e a dica, no painel **Detalhes**.

O post-mortem apresenta **MISSION DEBRIEF** e **SYSTEM UPGRADES** em painéis
escuros lado a lado. O segundo lista as cartas/controles de segurança usados
no ato, incluindo categoria Shift-Left, energia e redução quando aplicável;
não representa compras ou regras novas.
O debrief também destaca um ponto forte, um aspecto a fortalecer e uma ação
prática para a equipe. A reflexão por ato oferece feedback explicativo sem nota
e não bloqueia a campanha.

Na resolução base de 1440×900, a área cênica sem HUD ocupa 72% da tela; com o
painel lateral aberto, pelo menos 66% permanecem livres. Crises, Codex e
post-mortem são modais e cobrem a arena enquanto estiverem abertos.

Os números são simplificações educativas, não garantias de segurança real.
Um ato pode terminar com integridade zero; ainda é possível continuar, mas as
cicatrizes e perdas afetam a pressão e o desfecho.

## Salvamento

O jogo grava `user://save_campaign.json` depois de iniciar uma campanha ou um ato,
jogar carta, enfrentar ataque, escolher crise e concluir duelo. **Continuar**
retoma o ato e reabre uma crise pendente; entre atos, mostra o mapa. Selecione
um castelo concluído e use **Rever relatório** para reabrir seu post-mortem.
Erros de leitura e gravação aparecem na interface. Se o novo arquivo ainda não
existir, o jogo aceita o salvamento anterior `user://campanha_2d.json`; ao
salvar novamente, grava o novo arquivo sem apagar o antigo. O salvamento
Python é independente.
Campanhas salvas após o antigo terceiro ato podem continuar nas novas etapas.
Saves anteriores sem a vida do invasor são carregados com 15 pontos em
duelos ativos; novos saves preservam a vida restante. Saves anteriores sem
mão recebem um sorteio que preserva as cartas já jogadas no turno; novos
saves mantêm a mesma mão ao retomar. A preferência de tutorial concluído ou
pulado fica em `user://tutorial_hikari.cfg`, independente da campanha.

## Arquivos e fluxo de sinais

```text
data/
  acts.json, cards.json, combos.json, threats.json, crises.json, codex.json
scripts/autoload/GameState.gd
scripts/ui/
  WorldMap2D.gd, WorldMapArt.gd, MapHikari.gd, CastleBackdrop.gd, ArtUtils.gd,
  BattleBoard2D.gd, HikariDuel.gd, CardThrow.gd, SamuraiArt.gd, CardUI.gd, CardArt.gd, CrisisModal.gd,
  PostMortemScreen.gd, CodexDrawer.gd
scenes/
  WorldMap2D.tscn, BattleBoard2D.tscn, CardUI.tscn, CrisisModal.tscn,
  PostMortemScreen.tscn, CodexDrawer.tscn
tests/
  test_turn_verdict.gd, test_campaign.gd, test_enemy_actions.gd,
  test_world_map.gd, test_arena_layout.gd, test_enemy_portraits.gd,
  test_visual_effects.gd, test_card_inspection.gd, test_episode_intro.gd,
  test_enemy_health.gd, test_hand_tutorial.gd, test_boss_campaign.gd
```

### Árvore das cenas principais

```text
WorldMap2D (Control)
├── Fundo
├── Margem / Layout
│   ├── Topo (nova campanha e continuar)
│   ├── Mapa (caminho, Hikari animada e cinco destinos)
│   ├── Status (cicatrizes)
│   └── Acoes (entrar e rever relatório)
├── PostMortem
├── ConfirmarNova
└── AvisoErro

BattleBoard2D (Control)
├── Castelo (céu, muralhas, flash e tremor)
├── AreaCenica / RetratoHikari e RetratoInvasor (ilustrações animadas)
├── Hud (métricas, Shift-Left, ameaça e veredito)
├── Mao (cinco cartas sorteadas com ícones vetoriais)
├── Rodape / Acoes (duelo, tutorial, detalhes, salvar, Codex e mapa)
├── Inspecao (painel lateral recolhível)
├── PostMortem
├── CodexDrawer
├── CrisisModal
├── Tutorial
├── AvisoErro
└── Banner
```

`GameState` carrega e valida os JSONs, mantém as regras e emite
`estado_alterado`, `turno_iniciado`, `turno_encerrado`, `intencao_revelada`,
`ataque_resolvido`, `inimigo_acao_visualizada`, `efeitos_inimigos_alterados`,
`combo_ativado`, `carta_lancada`, `crise_iniciada`, `turn_verdict_ready`,
`ato_encerrado`, `post_mortem_disponivel`, `campanha_encerrada` e
`erro_ocorrido`. O tabuleiro escuta estado, intenção, ataques, início de
turno, combos, crises, vereditos, post-mortem e erros. `CardUI` emite
`carta_escolhida` e `carta_inspecionada`; `CrisisModal` emite `opcao_escolhida`;
`PostMortemScreen` emite `proximo_ato` ou `voltar_inicio`. A interface chama
o autoload para executar as ações, sem duplicar as regras.

O projeto Python e os arquivos antigos em `dados/` e `scripts/game_state.gd`
permanecem separados do autoload atual.

## Testes

Alguns testes acionam o salvamento automático. Para não alterar seu progresso,
execute-os em um perfil isolado; no Windows, abra um PowerShell separado e
defina uma pasta temporária para `APPDATA` antes de iniciar os testes. Com o
executável Godot disponível no PATH, a partir de `Godot4`:

```powershell
$env:APPDATA = Join-Path $env:TEMP 'HikariTestes'
New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
```

```text
godot --headless --path . --script res://tests/test_turn_verdict.gd
godot --headless --path . --script res://tests/test_campaign.gd
godot --headless --path . --script res://tests/test_enemy_actions.gd
godot --headless --path . --script res://tests/test_world_map.gd
godot --headless --path . --script res://tests/test_arena_layout.gd
godot --headless --path . --script res://tests/test_enemy_portraits.gd
godot --headless --path . --script res://tests/test_visual_effects.gd
godot --headless --path . --script res://tests/test_card_inspection.gd
godot --headless --path . --script res://tests/test_episode_intro.gd
godot --headless --path . --script res://tests/test_enemy_health.gd
godot --headless --path . --script res://tests/test_hand_tutorial.gd
godot --headless --path . --script res://tests/test_boss_campaign.gd
```

Feche esse PowerShell ao terminar para descartar a alteração de ambiente.
O teste `test_hand_tutorial.gd` registra intencionalmente um erro ao verificar
que uma carta fora da mão é rejeitada.
