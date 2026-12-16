# WORLD FORGE — Regras de Design e Jogabilidade
## Mundo Compartilhado (Milestone 04+) — Simulação de Vida Autônoma

Este documento define as regras do universo. O mundo é uma simulação viva onde NPCs têm pensamentos próprios e evoluem como seres humanos.

---

## 1. TIPO DE MUNDO

### 1.1 Ambientação
- **Gênero:** Final Fantasy estilo — fantasia com tecnologia e magia (magitech)
- **Tom:** Épico, misto de magia e tecnologia
- **Ciclo dia/noite:** Sim (afeta iluminação e comportamento dos NPCs)
- **Estação do ano:** Não (futuro)

### 1.2 Escala
- O mundo é dividido em chunks gerados proceduralmente por seed.
- Chunks carregam/descarregam por distância do jogador.
- **Simulação autônoma: SIM** — NPCs vivem, pensam e evoluem independentemente dos jogadores.

---

## 2. JOGADORES E PERMISSÕES

### 2.1 Cargos (Modo Deus Compartilhado)
| Cargo | Pode explorar | Pode interagir | Pode construir | Pode editar terreno | Comandos admin | Pode atacar PvP |
|-------|:---:|:---:|:---:|:---:|:---:|:---:|
| **Administrador** (host) | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Construtor** | ✅ | ✅ | ✅ (com recursos) | ❌ | ❌ | ✅ |
| **Aventureiro** | ✅ | ✅ | ❌ | ❌ | ❌ | ✅ |
| **Convidado** | ✅ | ❌ | ❌ | ❌ | ❌ | ❌ |

### 2.2 Limite de sessão
- **Máximo de jogadores:** 10 (incluindo o host)
- **Tipo de sessão:** Privada (IP direto) / Pública (preparada, sem diretório ainda)

---

## 3. INTERAÇÃO ENTRE JOGADORES

### 3.1 O que é possível fazer
- [x] Ver outros jogadores (posição, rotação, movimento interpolado)
- [x] Ver nomes dos jogadores acima da cabeça
- [x] Identificar quem é o host (tag [Host])
- [x] Combate PvP entre jogadores
- [x] Chat de texto entre jogadores
- [x] Construir (com custo de recursos)
- [x] Editar terreno (apenas Administrador)
- [x] Interagir com NPCs (conversar, negociar, contratar, atacar)

### 3.2 O que NÃO é permitido
- Convidados não podem modificar o mundo diretamente
- Jogadores não podem destruir construções de outros sem permissão do host
- Dados do cliente nunca são confiados cegamente (host valida tudo)

---

## 4. MECÂNICAS DE JOGABILIDADE

### 4.1 Exploração
- Movimento: WASD + Mouse (câmera 3ª pessoa)
- Pular, correr
- Ciclo dia/noite afeta iluminação do mundo

### 4.2 Construção
- **Custo de recursos:** Sim — construir custa recursos coletados no mundo
- Ferramentas: colocar blocos, estruturas pré-fabricadas
- Onde construir: em zonas permitidas pelo cargo

### 4.3 Modo Criador (Deus)
- Ativado com TAB
- Clique esquerdo: elevar terreno
- Clique direito: abaixar terreno
- Apenas Administrador pode usar em multijogador

### 4.4 Combate PvP
- Jogadores podem causar dano uns aos outros
- Host valida todo dano aplicado

### 4.5 Morte e Respawn (Jogadores)
- Quando um jogador morre: reaparece em ponto seguro
- **Perde itens** ao morrer (drop no chão)
- Itens podem ser recuperados se alguém pegar antes

### 4.6 Civilizações e Nações
- Jogadores podem formar civilizações/nações
- Reis, cidades, guerras, alianças entre nações
- NPCs também podem pertencer a civilizações
- Gerenciado pelo host (autoridade final)

### 4.7 Chat de Texto
- Chat entre jogadores na mesma sessão
- NPCs podem participar do chat (respostas automáticas baseadas em personalidade)

---

## 5. SIMULAÇÃO DE VIDA AUTÔNOMA (NPCs)

### 5.1 NPCs têm vida própria
- Cada NPC possui **personalidade** (traços: agressivo, pacífico, curioso, preguiçoso, etc.)
- Cada NPC possui **necessidades**: fome, sono, socialização, segurança, lazer
- Cada NPC possui **objetivos** individuais (encontrar comida, construir uma casa, fazer amigos, ganhar poder)
- Cada NPC possui **memória** (lembra de jogadores, outros NPCs, eventos passados)
- NPCs envelhecem: nascem, crescem, envelhecem e morrem

### 5.2 Tomada de decisão
- NPCs tomam decisões baseadas em suas necessidades e personalidade
- Um NPC com fome alta procurará comida
- Um NPC com sono baixo procurará um lugar para dormir
- Um NPC solitário procurará interagir com outros
- Decisões são afetadas pelo ciclo dia/noite (dormem à noite)

### 5.3 Relacionamentos
- NPCs formam relacionamentos entre si (amizade, inimizade, família, romance)
- NPCs formam relacionamentos com jogadores (confiança, medo, respeito, ódio)
- Relacionamentos afetam o comportamento (NPCs ajudam amigos, evitam inimigos)

### 5.4 Evolução
- NPCs aprendem com experiências
- NPCs podem mudar de profissão (agricultor, ferreiro, comerciante, guerreiro, líder)
- NPCs podem subir de status social (camponês → cidadão → nobre → líder)
- Civilizações de NPCs crescem e se expandem sozinhas

### 5.5 Simulação contínua
- A simulação roda mesmo quando nenhum jogador está online
- O estado é salvo no computador do host
- Quando um jogador retorna, o mundo continua de onde parou

---

## 6. PERSISTÊNCIA E SALVAMENTO

### 6.1 O que fica salvo
- Seed do mundo
- Edições de terreno
- Construções colocadas
- Posição e inventário dos jogadores
- **Estado de todos os NPCs** (personalidade, necessidades, relacionamentos, idade, profissão, localização)
- Eventos importantes do mundo
- Civilizações (jogadores e NPCs)
- Tempo do dia/noite

### 6.2 Onde salva
- Computador do anfitrião (local)
- Arquivo: `user://world_forge_shared.json`

### 6.3 Mundo offline
- O anfitrião pode jogar sozinho sem rede
- O mundo continua disponível depois de fechar e reabrir
- Simulação autônoma CONTINUA offline (NPCs vivem suas vidas)

---

## 7. REGRAS TÉCNICAS (Não negociáveis)

- O host é a autoridade final (host-authoritative)
- Nenhum cliente confia em dados de outro cliente
- Máximo 10 jogadores por sessão
- Quando o host sai, a sessão encerra para todos
- Não depende de servidores externos ou IA
- Funciona totalmente offline para o criador
- NPCs são simulados localmente no host (não exigem IA externa)

---

## ✏️ SUAS DECISÕES (Registradas)

- GÊNERO/AMBIENTAÇÃO: Final Fantasy estilo — tecnologia e magia
- CICLO DIA/NOITE: Sim (afeta NPCs)
- MÁXIMO JOGADORES: 10
- CONSTRUÇÃO COM RECURSOS: Sim
- PVP COMBATE: Sim
- CIVILIZAÇÕES/NAÇÕES: Sim (incluindo NPCs)
- CHAT DE TEXTO: Sim (jogadores + NPCs)
- MORTE JOGADOR: Reaparece, perde itens
- MORTE NPC: Permanente (nenhum NPC reaparece automaticamente)
- SIMULAÇÃO AUTÔNOMA NPC: Sim (vida própria, pensamentos, evolução)
- SIMULAÇÃO OFFLINE: Sim (NPCs continuam vivendo sem jogadores)

---

Próximo passo: implementar os sistemas de simulação de NPCs (personalidade, necessidades, ciclo de vida, relacionamentos, IA autônoma).
