"""Catálogo de cartas e seus efeitos na simulação."""

# Os identificadores ligam ameaças às prevenções, sem depender do texto da tela.
PREVENCOES = [
    {
        "id": "acesso",
        "nome": "Identidade desde o projeto",
        "custo": 2,
        "reducao": 20,
        "o_que_faz": "Planeja autenticação forte e controle de acesso.",
        "por_que_importa": "Dificulta acessos indevidos antes do lançamento.",
    },
    {
        "id": "dados",
        "nome": "Backups desde o projeto",
        "custo": 2,
        "reducao": 20,
        "o_que_faz": "Planeja cópias de segurança e testes de restauração.",
        "por_que_importa": "Ajuda a recuperar dados após um incidente.",
    },
]

AMEACAS = [
    {
        "id": "acesso",
        "nome": "Invasão de conta",
        "dano": 30,
        "o_que_faz": "O criminoso tenta entrar em uma conta sem autorização.",
        "por_que_importa": "Contas comprometidas podem expor dados de pessoas reais.",
        "fala": "Criminoso: Uma conta desprotegida é tudo que eu preciso!",
    },
    {
        "id": "dados",
        "nome": "Dados indisponíveis",
        "dano": 30,
        "o_que_faz": "Um ataque deixa dados importantes indisponíveis.",
        "por_que_importa": "Sem recuperação, o serviço e seus usuários podem parar.",
        "fala": "Criminoso: E agora, como vão recuperar os dados?",
    },
]

RESPOSTAS = [
    {
        "id": "conter",
        "nome": "Contenção de emergência",
        "custo": 5,
        "reducao": 18,
        "o_que_faz": "Mobiliza a equipe para conter rapidamente o incidente.",
        "por_que_importa": "Reduz o impacto, mas emergências consomem recursos.",
    },
    {
        "id": "responder",
        "nome": "Resposta essencial",
        "custo": 3,
        "reducao": 8,
        "o_que_faz": "Executa medidas básicas de resposta ao incidente.",
        "por_que_importa": "Uma reação limitada ajuda, mas pode deixar danos maiores.",
    },
]

# Catálogo da campanha separado do duelo original para preservar suas regras.
CARTAS_CAMPANHA = [
    {
        "id": "cofre", "nome": "Cofre de segredos", "tipo": "prevencao",
        "custo": 2, "alvo": "segredos",
        "o_que_faz": "Planeja armazenamento e controle de acesso para segredos.",
        "por_que_importa": "Reduz a exposição de credenciais em projetos e sistemas.",
    },
    {
        "id": "validacao", "nome": "Validação desde a origem", "tipo": "prevencao",
        "custo": 2, "alvo": "entrada",
        "o_que_faz": "Planeja validação de dados recebidos pelo sistema.",
        "por_que_importa": "Ajuda a impedir que entradas maliciosas causem danos.",
    },
    {
        "id": "identidade", "nome": "Identidade segura", "tipo": "prevencao",
        "custo": 2, "alvo": "acesso",
        "o_que_faz": "Planeja autenticação forte e controle de acesso.",
        "por_que_importa": "Dificulta o uso indevido de contas e privilégios.",
    },
    {
        "id": "arquitetura", "nome": "Arquitetura resiliente", "tipo": "prevencao",
        "custo": 2, "alvo": "escala",
        "o_que_faz": "Planeja capacidade e isolamento de componentes.",
        "por_que_importa": "Ajuda o serviço a resistir a falhas e picos de acesso.",
    },
    {
        "id": "rotacao", "nome": "Rotação preparada", "tipo": "defesa",
        "custo": 2, "alvo": "segredos", "combo": "cofre",
        "o_que_faz": "Troca uma credencial exposta e reduz o impacto do ataque.",
        "por_que_importa": "Um cofre facilita identificar e substituir segredos.",
    },
    {
        "id": "filtro", "nome": "Filtro de entrada", "tipo": "defesa",
        "custo": 2, "alvo": "entrada", "combo": "validacao",
        "o_que_faz": "Filtra requisições suspeitas neste turno.",
        "por_que_importa": "Funciona melhor quando as regras de entrada foram planejadas.",
    },
    {
        "id": "bloqueio", "nome": "Bloqueio de acesso", "tipo": "defesa",
        "custo": 2, "alvo": "acesso", "combo": "identidade",
        "o_que_faz": "Bloqueia tentativas suspeitas de acesso neste turno.",
        "por_que_importa": "Controles de identidade ajudam a limitar contas abusadas.",
    },
    {
        "id": "limite", "nome": "Limite de tráfego", "tipo": "defesa",
        "custo": 2, "alvo": "escala", "combo": "arquitetura",
        "o_que_faz": "Limita requisições excessivas neste turno.",
        "por_que_importa": "Uma arquitetura resiliente facilita proteger o serviço sob carga.",
    },
    {
        "id": "resposta_rapida", "nome": "Equipe de resposta", "tipo": "resposta",
        "custo": 2, "reducao": 5,
        "o_que_faz": "Mobiliza a equipe para reduzir o impacto do próximo ataque.",
        "por_que_importa": "Ter uma resposta preparada diminui o tempo de reação.",
    },
    {
        "id": "contingencia", "nome": "Plano de contingência", "tipo": "resposta",
        "custo": 3, "reducao": 9,
        "o_que_faz": "Ativa medidas de contingência para o próximo ataque.",
        "por_que_importa": "Planos exercitados ajudam a manter serviços essenciais.",
    },
    {
        "id": "telemetria", "nome": "Telemetria", "tipo": "investigacao",
        "custo": 1,
        "o_que_faz": "Revela a próxima intenção do atacante.",
        "por_que_importa": "Sinais observáveis ajudam a equipe a tomar decisões informadas.",
    },
    {
        "id": "investigacao", "nome": "Investigação de alertas", "tipo": "investigacao",
        "custo": 2,
        "o_que_faz": "Revela a próxima intenção e trata um alerta ignorado anterior.",
        "por_que_importa": "Investigar alertas ajuda a descobrir problemas acumulados.",
    },
    {
        "id": "refatoracao", "nome": "Mutirão de segurança", "tipo": "engenharia",
        "custo": 3,
        "o_que_faz": "Corrige uma unidade de dívida de segurança acumulada.",
        "por_que_importa": "Reservar tempo para corrigir riscos evita que se acumulem.",
    },
]

AMEACAS_CAMPANHA = [
    {
        "id": "chave_vazada", "nome": "Chave de API exposta", "alvo": "segredos",
        "dano": 16, "critica": True,
        "o_que_faz": "Uma credencial de integração aparece em local exposto.",
        "por_que_importa": "Uma chave exposta pode permitir acesso indevido.",
    },
    {
        "id": "segredo_log", "nome": "Segredo em registros", "alvo": "segredos",
        "dano": 12, "critica": False,
        "o_que_faz": "Um registro do sistema revela uma informação sensível.",
        "por_que_importa": "Registros também precisam proteger informações confidenciais.",
    },
    {
        "id": "entrada_maliciosa", "nome": "Entrada maliciosa", "alvo": "entrada",
        "dano": 14, "critica": False,
        "o_que_faz": "Dados inesperados tentam alterar o funcionamento do serviço.",
        "por_que_importa": "Entradas não confiáveis podem causar falhas ou exposição de dados.",
    },
    {
        "id": "arquivo_suspeito", "nome": "Arquivo suspeito", "alvo": "entrada",
        "dano": 13, "critica": False,
        "o_que_faz": "Um arquivo enviado tenta explorar o processamento do sistema.",
        "por_que_importa": "Arquivos recebidos precisam de validação e isolamento.",
    },
    {
        "id": "conta_abusada", "nome": "Conta sob ataque", "alvo": "acesso",
        "dano": 15, "critica": False,
        "o_que_faz": "O atacante tenta usar uma conta sem autorização.",
        "por_que_importa": "Uma conta comprometida pode expor informações de clientes.",
    },
    {
        "id": "privilegio", "nome": "Privilégio indevido", "alvo": "acesso",
        "dano": 17, "critica": True,
        "o_que_faz": "O atacante tenta obter permissões além das necessárias.",
        "por_que_importa": "Privilégios excessivos ampliam o alcance de um incidente.",
    },
    {
        "id": "pico", "nome": "Pico de tráfego", "alvo": "escala",
        "dano": 13, "critica": False,
        "o_que_faz": "Um volume excessivo de acessos sobrecarrega o serviço.",
        "por_que_importa": "A indisponibilidade impede pessoas de usar o sistema.",
    },
    {
        "id": "automacao", "nome": "Abuso automatizado", "alvo": "escala",
        "dano": 15, "critica": False,
        "o_que_faz": "Requisições automatizadas consomem recursos do serviço.",
        "por_que_importa": "Abuso em escala afeta a disponibilidade e os custos.",
    },
    {
        "id": "checkout", "nome": "Checkout sob suspeita", "alvo": "entrada",
        "dano": 18, "critica": True,
        "o_que_faz": "Sinais indicam possível invasão no fluxo de pagamento.",
        "por_que_importa": "Uma invasão pode afetar compras e dados pessoais.",
    },
    {
        "id": "cadeia", "nome": "Falha em cadeia", "alvo": "escala",
        "dano": 20, "critica": True,
        "o_que_faz": "Uma falha em um componente se propaga pelo serviço.",
        "por_que_importa": "Dependências mal isoladas ampliam o impacto de incidentes.",
    },
]
