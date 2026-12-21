"""História e perfis determinísticos do atacante em cada ato."""

from campanha import iniciar_duelo

ATOS = [
    {
        "nome": "Ato 1 — A startup Aurora",
        "contexto": (
            "A Aurora prepara o MVP de uma plataforma para aproximar moradores "
            "de serviços locais. Sob pressão para demonstrar o produto, a equipe "
            "deixou segredos e entradas sem revisão."
        ),
        "fala": 'Hikari: "Mesmo um primeiro protótipo merece proteger pessoas!"',
        "meio": (
            'Hikari: "O MVP está crescendo. O que protegemos hoje acompanhará '
            'cada nova funcionalidade!"'
        ),
        "desfecho": (
            "Hikari deixa a Aurora com uma lição: fundamentos e segredos não "
            "devem esperar o sucesso do produto."
        ),
        "perfil": "O invasor alterna exposição de segredos e entradas suspeitas.",
        "ameacas": [
            "segredo_log", "entrada_maliciosa", "arquivo_suspeito", "chave_vazada",
            "segredo_log", "entrada_maliciosa", "conta_abusada", "arquivo_suspeito",
            "chave_vazada", "entrada_maliciosa",
        ],
        "escalada": "chave_vazada",
    },
    {
        "nome": "Ato 2 — O e-commerce Vitrine",
        "contexto": (
            "Durante uma grande promoção, a Vitrine precisa atender clientes "
            "sem deixar que contas roubadas, automação e sobrecarga parem as compras."
        ),
        "fala": 'Hikari: "Cada pedido representa alguém confiando em nós!"',
        "meio": (
            'Hikari: "O tráfego aumenta! Segurança e disponibilidade precisam '
            'ser planejadas juntas."'
        ),
        "desfecho": (
            "A desenvolvedora agora coordena uma equipe: proteger o checkout "
            "também significa cuidar da confiança das pessoas."
        ),
        "perfil": "O invasor combina ataques a contas com abuso de tráfego e checkout.",
        "ameacas": [
            "conta_abusada", "pico", "automacao", "checkout", "conta_abusada",
            "pico", "privilegio", "automacao", "checkout", "conta_abusada",
        ],
        "escalada": "checkout",
    },
    {
        "nome": "Ato 3 — A rede crítica Farol",
        "contexto": (
            "A Farol opera serviços regulados dos quais comunidades dependem. "
            "Uma falha pode atravessar integrações, afetar operações e exigir contenção."
        ),
        "fala": 'Hikari: "Vou defender a arquitetura e as pessoas ligadas a ela!"',
        "meio": (
            'Hikari: "Uma falha não fica isolada por vontade própria. '
            'Precisamos conter a cadeia!"'
        ),
        "desfecho": (
            "Hikari chegou à fronteira entre desenvolvimento e operação. Sua "
            "jornada agora é a de uma guardiã de arquitetura segura."
        ),
        "perfil": "O invasor encadeia privilégios, segredos e falhas de infraestrutura.",
        "ameacas": [
            "privilegio", "cadeia", "chave_vazada", "arquivo_suspeito", "cadeia",
            "privilegio", "segredo_log", "pico", "cadeia", "privilegio",
        ],
        "escalada": "cadeia",
    },
]


def iniciar_proximo_ato(campanha):
    if campanha["duelo"] is not None:
        raise ValueError("Já existe um ato em andamento.")
    indice = len(campanha["duelos"])
    if indice >= len(ATOS):
        raise ValueError("A campanha já terminou.")
    ato = ATOS[indice]
    ameacas = list(ato["ameacas"])
    if campanha["alertas_ignorados"] >= 2:
        ameacas[7] = "conta_abusada"
    if campanha["divida"] >= 3:
        ameacas[6] = ato["escalada"]
    iniciar_duelo(campanha, ato["nome"], ameacas)
