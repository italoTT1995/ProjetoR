# WORLD FORGE: The Living Realm
## Marco 04: Mundo Compartilhado (Shared Living World) — Final Fantasy Estilo + Simulação de Vida Autônoma

Projeto Godot 4.x, offline-first. O mundo é dividido em chunks: apenas a região próxima do jogador é construída; o restante é gerado sob demanda a partir da seed. Agora com suporte a multijogador host-authoritative via ENet/UDP, ciclo dia/noite, combate PvP, chat, civilizações, construção com recursos e **simulação de vida autônoma de NPCs**.

O projeto funciona **offline** e não depende de serviços de IA, contas ou servidores externos. O multijogador usa conexão direta (pode exigir abertura de porta no roteador do anfitrião).

---

## Ambientação (Design Rules)

- **Gênero:** Final Fantasy estilo — fantasia com tecnologia e magia (magitech)
- **Ciclo dia/noite:** Sim (afeta iluminação e comportamento dos NPCs)
- **Máximo de jogadores:** 10 (incluindo o host)
- **Construção:** Custa recursos (madeira, pedra, ferro, cristal mágico, ouro)
- **Combate PvP:** Sim (entre jogadores)
- **Civilizações/Nações:** Sim (reis, cidades, guerras, alianças — incluindo NPCs)
- **Chat de texto:** Sim (jogadores + NPCs)
- **Morte (jogador):** Reaparece em ponto seguro, perde itens
- **Morte (NPC):** Permanente (nenhum NPC reaparece automaticamente)
- **Simulação autônoma NPC:** Sim — NPCs têm pensamentos próprios, necessidades, relacionamentos, envelhecem e morrem
- **Simulação offline:** Sim — NPCs continuam vivendo sem jogadores online

---

## Requisitos
- Godot 4.3 ou superior (testado com Godot 4.8).
- Renderizador Compatibility ou Mobile.
- Não requer internet, conta, API ou servidor para jogar offline.
- Para multijogador: dois computadores na mesma rede (ou porta aberta para internet).

---

## Abrir o projeto
1. Extraia o ZIP.
2. No Godot, escolha **Importar**.
3. Selecione `project.godot`.
4. Abra e execute o projeto.

---

## Controles (jogador)
- WASD: mover
- Mouse: olhar ao redor
- Espaço: pular
- Shift: correr
- TAB: alternar modo criador (Deus)
- Clique esquerdo (modo criador): elevar terreno
- Clique direito (modo criador): abaixar terreno
- Clique esquerdo (jogo normal): atacar jogador ou NPC próximo (PvP)
- F5: salvar mundo (local, no computador do anfitrião)
- F9: carregar mundo salvo
- M: abrir/fechar menu de sessão multijogador

---

## Multijogador (Milestone 04)

### Arquitetura
- **Host-authoritative**: o computador do anfitrião simula o mundo e valida todas as ações.
- **ENet/UDP**: conexão direta entre host e convidados.
- **Limite**: 10 jogadores incluindo o anfitrião.
- Quando o anfitrião sai, a sessão é encerrada para todos.
- O mundo fica salvo no computador do anfitrião.

### Como criar uma sessão (anfitrião)
1. Clique em **M** para abrir o menu de sessão.
2. Digite seu nome e a porta (padrão: 7000).
3. Clique em **Criar sessão privada** (apenas quem tem o IP pode entrar) ou **Criar sessão pública**.
4. Compartilhe seu IP e porta com os convidados.
5. Os jogadores aparecem na lista do menu (máximo 10).

### Como entrar em uma sessão (convidado)
1. Clique em **M** para abrir o menu de sessão.
2. Digite o IP do anfitrião, seu nome e a porta.
3. Clique em **Entrar na sessão**.
4. Se a sessão estiver cheia (10 jogadores), a entrada será recusada.

### Sair / encerrar
- Qualquer jogador pode clicar em **Sair da sessão** para sair individualmente.
- Se o **anfitrião** sair, a sessão é encerrada para todos.

---

## Permissões (Modo Deus compartilhado)

Somente o anfitrião pode alterar cargos. Os cargos são:

| Cargo | Pode explorar | Pode interagir | Pode construir | Pode editar terreno | Comandos admin | Pode atacar PvP |
|-------|:---:|:---:|:---:|:---:|:---:|:---:|
| **Administrador** (host) | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Construtor** | ✅ | ✅ | ✅ (com recursos) | ❌ | ❌ | ✅ |
| **Aventureiro** | ✅ | ✅ | ❌ | ❌ | ❌ | ✅ |
| **Convidado** | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |

Convidados não podem modificar diretamente o estado do mundo. Todas as ações são validadas pelo anfitrião.

---

## Sistemas de Gameplay

### Vida, Morte e Respawn (Jogadores)
- Cada jogador tem 100 de vida.
- Dano pode ser causado por PvP ou quedas de altura.
- Ao morrer: reaparece em ponto seguro (0, 24, 0) e perde todos os itens.
- Itens dropados podem ser pegos por outros jogadores antes de desaparecer.

### Combate PvP
- Clique esquerdo para atacar um jogador ou NPC próximo (alcance: 3 unidades).
- Cooldown de 1 segundo entre ataques.
- Convidados não podem atacar.
- Host valida todo dano aplicado.

### Construção com Recursos
- Recursos disponíveis: madeira, pedra, ferro, cristal mágico, ouro.
- Construir custa recursos (validado pelo host).
- Aventureiros e convidados não podem construir.

### Chat de Texto
- Mensagens são exibidas para todos os jogadores na sessão.
- Histórico de até 50 mensagens.
- NPCs podem responder ao chat baseado em sua personalidade.

### Civilizações e Nações
- Jogadores e NPCs podem criar civilizações (máximo 10).
- Cada civilização tem um líder e até 10 membros.
- Civilizações podem declarar alianças ou guerras entre si.
- Gerenciado pelo host.

### Ciclo Dia/Noite
- Ciclo completo em 10 minutos (ajustável).
- Afeta iluminação (luz solar, ambiente, cor do céu).
- NPCs dormem à noite e acordam de manhã.
- Sincronizado pelo host para todos os clientes.

---

## Simulação de Vida Autônoma (NPCs)

Cada NPC no mundo tem:

### Personalidade
- Traços que afetam comportamento: agressividade, curiosidade, sociabilidade, preguiçoso, coragem, honestidade
- Dois NPCs com personalidades diferentes reagem de forma diferente à mesma situação

### Necessidades
- **Fome:** aumenta com o tempo, NPCs procuram comida
- **Sono:** aumenta com o tempo, NPCs dormem à noite
- **Social:** aumenta com o tempo, NPCs procuram conversar com outros
- **Segurança:** aumenta em situações perigosas, NPCs fogem de ameaças
- **Lazer:** aumenta com o tempo, NPCs buscam diversão

### Memória e Relacionamentos
- NPCs lembram de jogadores e outros NPCs
- Relacionamentos variam de inimigo (-1.0) a família (+1.0)
- Interações positivas melhoram o relacionamento; negativas pioram
- NPCs ajudam amigos e evitam inimigos

### Ciclo de Vida
- NPCs nascem, crescem, envelhecem e morrem (permanentemente)
- Idade medida em dias de simulação
- Estágios: criança, adulto, idoso
- NPCs idosos têm chance de morrer de velhice

### Profissão e Status Social
- Profissões: camponês, agricultor, ferreiro, comerciante, guarda, nobre, líder
- Classes sociais: camponês, cidadão, nobre, líder
- Riqueza varia conforme a classe social

### Simulação Contínua
- A simulação roda mesmo quando nenhum jogador está online
- O estado de todos os NPCs é salvo no computador do host
- Quando um jogador retorna, o mundo continua de onde parou

---

## Salvamento e persistência
- O mundo é salvo localmente em `user://world_forge_shared.json` (computador do anfitrião).
- O salvamento inclui: seed, configuração, edições de terreno, estado do mundo, inventário, vida, civilizações, tempo do dia/noite, **estado de todos os NPCs** (personalidade, necessidades, relacionamentos, idade, profissão, localização, memória).
- Dados temporários de sessão ficam em `user://world_forge_session.json`.
- O mundo permanece disponível offline para o criador depois do desenvolvimento multiplayer.

---

## Estrutura de pastas (scripts)

```
scripts/
├── core/
│   ├── game_manager.gd      # Ciclo de vida e integração dos sistemas
│   └── world_state.gd       # Estado compartilhado e serializável do mundo
├── multiplayer/
│   ├── network_manager.gd   # ENetMultiplayerPeer (host/client)
│   ├── session_manager.gd   # Sessões, lista de jogadores, limite 10
│   ├── player_sync.gd       # Sincronização de jogadores remotos + interpolação
│   ├── world_sync.gd        # Sincronização incremental de chunks/edits/eventos
│   └── permissions_manager.gd # Permissões por cargo (Admin/Construtor/Aventureiro/Convidado)
├── gameplay/
│   ├── health_system.gd     # Vida, dano, morte, respawn (jogadores)
│   ├── inventory_system.gd  # Inventário, recursos, drop itens
│   ├── combat_system.gd     # Combate PvP
│   ├── chat_system.gd       # Chat de texto
│   ├── civilization_system.gd # Civilizações/nações
│   └── day_night_cycle.gd   # Ciclo dia/noite
├── simulation/
│   ├── npc_entity.gd            # Entidade base do NPC com vida própria
│   ├── npc_mind.gd              # Sistema de pensamentos e tomada de decisão
│   ├── needs_system.gd          # Necessidades (fome, sono, social, etc.)
│   ├── life_cycle.gd            # Ciclo de vida (idade, nascimento, morte)
│   ├── relationship_system.gd   # Relacionamentos entre entidades
│   └── autonomous_simulation.gd # Loop principal de simulação autônoma
├── world/
│   ├── world_generator.gd   # Geração procedural de terreno (Milestone 02)
│   └── world_streamer.gd    # Streaming de chunks (Milestone 02)
└── persistence/
    └── save_manager.gd      # Salvamento/local (Milestone 02 + estado do mundo + NPCs)
```

---

## Limitações conhecidas (Marco 04)
- Não há servidor dedicado: o computador do anfitrião é o host. Se ele desligar, a sessão encerra.
- Conexão direta pode exigir configuração de portas (port forwarding) ou firewall.
- Não há lista pública de servidores (diretório) implementada — prepare arquiteturalmente, mas requer infraestrutura futura.
- Interpolação de movimento remoto é básica (20 atualizações por segundo).
- A sincronização de objetos construídos está preparada, mas a instânciação visual no cliente é um placeholder.
- Testes de rede exigem duas instâncias do jogo (dois computadores ou duas janelas com IPs diferentes).
- NPCs são simulados localmente no host; clientes veem apenas o resultado (posição, não a IA interna).
- Máximo de 50 NPCs simultâneos (ajustável em `autonomous_simulation.gd`).

---

## Próximas etapas recomendadas
- Implementar relay/diretório público para evitar abertura de portas.
- Sincronizar animações de jogadores remotos e NPCs.
- Sistema de coleta de recursos (minerar, cortar árvores, colher).
- NPCs com rotinas diárias mais complexas (trabalhar, comer, dormir em horários fixos).
- Sistema de herança e famílias de NPCs.
- Economia impulsionada por NPCs (preços variam conforme oferta e demanda).
- Otimizar streaming de chunks para mundos muito extensos.
