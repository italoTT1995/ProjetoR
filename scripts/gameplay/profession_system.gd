extends Node
class_name ProfessionSystem

## Sistema de Profissões e Maestrias Livres (Estilo Flyff + Livre)
## 6 Profissões Base → Árvores de Maestria → Perks Ativos/Passivos
## Funciona para Jogadores E NPCs

# Sinais
signal profession_changed(entity_id: int, new_profession: String)
signal mastery_unlocked(entity_id: int, mastery_id: String)
signal mastery_leveled_up(entity_id: int, mastery_id: String, new_level: int)
signal mastery_xp_gained(entity_id: int, mastery_id: String, amount: float)

# =====================================================================
# DEFINIÇÃO DAS PROFISSÕES BASE (6 total)
# =====================================================================

const BASE_PROFESSIONS: Dictionary = {
	"guerreiro": {
		"name": "Guerreiro",
		"description": "Mestre do combate corpo a corpo, resistência e liderança tática.",
		"icon": "⚔️",
		"primary_stats": ["strength", "vitality", "leadership"],
		"starting_masteries": ["espada_escudo", "duas_maos", "tanque"],
		"mastery_branches": {
			"espada_escudo": {
				"name": "Espada & Escudo",
				"description": "Defesa impenetrável e contra-ataques precisos.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "parry", "name": "Aparar", "type": "active", "cooldown": 8.0, "desc": "Bloqueia o próximo ataque e contra-ataca."},
					{"level": 15, "id": "shield_bash", "name": "Golpe de Escudo", "type": "active", "cooldown": 12.0, "desc": "Atordoa inimigos à frente."},
					{"level": 30, "id": "bulwark", "name": "Bastião", "type": "passive", "desc": "+25% bloqueio, +15% vida."},
					{"level": 50, "id": "guardian_aura", "name": "Aura do Guardião", "type": "passive", "desc": "Aliados próximos ganham +10% defesa."},
					{"level": 75, "id": "iron_wall", "name": "Muralha de Ferro", "type": "active", "cooldown": 60.0, "desc": "Imune a dano por 5s, taunt em área."},
					{"level": 100, "id": "legendary_guardian", "name": "Guardião Lendário", "type": "passive", "desc": "Reflete 20% do dano recebido."}
				]
			},
			"duas_maos": {
				"name": "Armas de Duas Mãos",
				"description": "Dano massivo, alcance e execução.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "cleave", "name": "Cleave", "type": "active", "cooldown": 10.0, "desc": "Golpe em cone à frente."},
					{"level": 15, "id": "executioner", "name": "Executor", "type": "passive", "desc": "+30% dano contra inimigos abaixo de 30% vida."},
					{"level": 30, "id": "whirlwind", "name": "Redemoinho", "type": "active", "cooldown": 20.0, "desc": "Gira arma causando dano em 360°."},
					{"level": 50, "id": "berserker_rage", "name": "Fúria Berserker", "type": "active", "cooldown": 45.0, "desc": "+50% dano, -30% defesa por 15s."},
					{"level": 75, "id": "seismic_slam", "name": "Impacto Sísmico", "type": "active", "cooldown": 40.0, "desc": "Salta e esmaga o chão, derruba inimigos."},
					{"level": 100, "id": "titan_slayer", "name": "Matador de Titãs", "type": "passive", "desc": "Ataques ignoram 40% da armadura."}
				]
			},
			"tanque": {
				"name": "Tanque / Guardião",
				"description": "Protege aliados, controla campo de batalha.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "taunt", "name": "Provocar", "type": "active", "cooldown": 15.0, "desc": "Força inimigos a atacar você."},
					{"level": 15, "id": "damage_share", "name": "Compartilhar Dano", "type": "passive", "desc": "Redireciona 15% do dano de aliados para você."},
					{"level": 30, "id": "intervene", "name": "Intervir", "type": "active", "cooldown": 30.0, "desc": "Teleporta para aliado e bloqueia próximo ataque."},
					{"level": 50, "id": "last_stand", "name": "Último Suspiro", "type": "active", "cooldown": 120.0, "desc": "Imune à morte por 8s, cura 50% vida."},
					{"level": 75, "id": "fortress", "name": "Fortaleza", "type": "passive", "desc": "Imune a knockdown/stun, +50% vida."},
					{"level": 100, "id": "immortal_vanguard", "name": "Vanguarda Imortal", "type": "passive", "desc": "Ao morrer, revive com 100% vida (1x/dia)."}
				]
			}
		}
	},
	"mago": {
		"name": "Mago",
		"description": "Manipulador de mana, elementos e tecnologia arcana.",
		"icon": "🔮",
		"primary_stats": ["intelligence", "willpower", "mana"],
		"starting_masteries": ["fogo", "gelo", "arcano"],
		"mastery_branches": {
			"fogo": {
				"name": "Piromancia",
				"description": "Dano em área, queimação contínua, explosões.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "fireball", "name": "Bola de Fogo", "type": "active", "cooldown": 6.0, "desc": "Projétil explosivo, queima alvos."},
					{"level": 15, "id": "burning_ground", "name": "Solo Ardente", "type": "active", "cooldown": 18.0, "desc": "Cria zona de fogo que queima quem pisar."},
					{"level": 30, "id": "pyroclasm", "name": "Piroclasto", "type": "active", "cooldown": 25.0, "desc": "Meteoros caem em área grande."},
					{"level": 50, "id": "living_flame", "name": "Chama Viva", "type": "passive", "desc": "Feitiços de fogo curam você em 5% do dano."},
					{"level": 75, "id": "inferno", "name": "Inferno", "type": "active", "cooldown": 60.0, "desc": "Tempestade de fogo persistente por 10s."},
					{"level": 100, "id": "phoenix_rebirth", "name": "Renascimento da Fênix", "type": "passive", "desc": "Ao morrer, explode em fogo e revive (1x/hora)."}
				]
			},
			"gelo": {
				"name": "Criomancia",
				"description": "Controle, lentidão, raízes, escudos de gelo.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "frost_bolt", "name": "Setalho de Gelo", "type": "active", "cooldown": 5.0, "desc": "Projétil que desacelera 50%."},
					{"level": 15, "id": "ice_block", "name": "Bloco de Gelo", "type": "active", "cooldown": 20.0, "desc": "Imune a dano, imóvel, cura 20% vida."},
					{"level": 30, "id": "blizzard", "name": "Nevasca", "type": "active", "cooldown": 30.0, "desc": "Área congela e raiza inimigos."},
					{"level": 50, "id": "permafrost", "name": "Permafrost", "type": "passive", "desc": "Inimigos lentos recebem +30% dano de gelo."},
					{"level": 75, "id": "absolute_zero", "name": "Zero Absoluto", "type": "active", "cooldown": 90.0, "desc": "Congela todos em área grande por 4s."},
					{"level": 100, "id": "eternal_winter", "name": "Inverno Eterno", "type": "passive", "desc": "Sua presença reduz velocidade inimiga em 20%."}
				]
			},
			"arcano": {
				"name": "Arcano / Tecnomagia",
				"description": "Manipulação de mana pura, teleporte, buffs, tecnologia.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "mana_shield", "name": "Escudo de Mana", "type": "active", "cooldown": 10.0, "desc": "Absorve dano com mana."},
					{"level": 15, "id": "blink", "name": "Pisca", "type": "active", "cooldown": 12.0, "desc": "Teleporte curto instantâneo."},
					{"level": 30, "id": "arcane_intellect", "name": "Intelecto Arcano", "type": "passive", "desc": "+30% mana, +15% regeneração."},
					{"level": 50, "id": "spell_steal", "name": "Roubar Feitiço", "type": "active", "cooldown": 25.0, "desc": "Copia último feitiço inimigo usado."},
					{"level": 75, "id": "time_warp", "name": "Dobra Temporal", "type": "active", "cooldown": 120.0, "desc": "Acelera aliados, desacelera inimigos por 10s."},
					{"level": 100, "id": "archmage", "name": "Arquimago", "type": "passive", "desc": "Feitiços não têm cooldown por 5s a cada 60s."}
				]
			}
		}
	},
	"artesao": {
		"name": "Artesão",
		"description": "Criador de itens, aprimorador, engenheiro de magitech.",
		"icon": "🔨",
		"primary_stats": ["dexterity", "intelligence", "craftsmanship"],
		"starting_masteries": ["ferreiro", "encantador", "engenheiro"],
		"mastery_branches": {
			"ferreiro": {
				"name": "Ferreiro / Armoraria",
				"description": "Armas, armaduras, reparo, qualidade superior.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "quick_repair", "name": "Reparo Rápido", "type": "active", "cooldown": 30.0, "desc": "Restaura 50% durabilidade do equipamento."},
					{"level": 15, "id": "masterwork", "name": "Obra-Prima", "type": "passive", "desc": "Itens crafteados têm +10% stats base."},
					{"level": 30, "id": "reforge", "name": "Reforgar", "type": "active", "cooldown": 300.0, "desc": "Re-rola stats aleatórios de um item."},
					{"level": 50, "id": "indestructible", "name": "Indestrutível", "type": "passive", "desc": "Equipamentos não perdem durabilidade."},
					{"level": 75, "id": "legendary_smith", "name": "Ferreiro Lendário", "type": "passive", "desc": "Pode craftear itens Lendários (Tier 6)."},
					{"level": 100, "id": "soul_forge", "name": "Forja da Alma", "type": "active", "cooldown": 3600.0, "desc": "Cria item único ligado à sua alma."}
				]
			},
			"encantador": {
				"name": "Encantador / Runas",
				"description": "Encantamentos, sockets, gemas, efeitos elementais.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "basic_enchant", "name": "Encantar Básico", "type": "active", "cooldown": 60.0, "desc": "Adiciona +1 a +3 num stat aleatório."},
					{"level": 15, "id": "socket_master", "name": "Mestre dos Sockets", "type": "passive", "desc": "+1 socket máximo em itens."},
					{"level": 30, "id": "elemental_imbue", "name": "Imbuir Elemental", "type": "active", "cooldown": 120.0, "desc": "Adiciona dano elemental a arma (1h)."},
					{"level": 50, "id": "rune_carving", "name": "Entalhe de Runas", "type": "passive", "desc": "Runas têm 50% mais efeito."},
					{"level": 75, "id": "awakening", "name": "Despertar", "type": "active", "cooldown": 600.0, "desc": "Desperta poder oculto de item Lendário."},
					{"level": 100, "id": "eternal_enchant", "name": "Encantamento Eterno", "type": "passive", "desc": "Encantamentos nunca falham nem degradam."}
				]
			},
			"engenheiro": {
				"name": "Engenheiro Magitech",
				"description": "Construtos, autômatos, veículos, tecnologia voadora.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "deploy_turret", "name": "Implantar Torreta", "type": "active", "cooldown": 30.0, "desc": "Torreta automática atira por 60s."},
					{"level": 15, "id": "mechanic", "name": "Mecânico", "type": "passive", "desc": "Repara construtos 3x mais rápido."},
					{"level": 30, "id": "golem_craft", "name": "Criação de Golem", "type": "active", "cooldown": 300.0, "desc": "Invoca golem seguidor por 10min."},
					{"level": 50, "id": "flight_tech", "name": "Tecnologia de Voo", "type": "passive", "desc": "Cria vassouras/pranchas/asas melhores."},
					{"level": 75, "id": "mech_suit", "name": "Armadura Meca", "type": "active", "cooldown": 300.0, "desc": "Entra em meca: +100% stats, voo, por 2min."},
					{"level": 100, "id": "factory_overlord", "name": "Senhor da Fábrica", "type": "passive", "desc": "Até 5 construtos ativos simultâneos."}
				]
			}
		}
	},
	"explorador": {
		"name": "Explorador",
		"description": "Viajante, coletor, sobrevivente, mestre do voo e montarias.",
		"icon": "🧭",
		"primary_stats": ["agility", "perception", "survival"],
		"starting_masteries": ["voo", "coleta", "sobrevivencia"],
		"mastery_branches": {
			"voo": {
				"name": "Mestre do Voo",
				"description": "Velocidade aérea, manobras, combate no ar, stamina.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "swift_flight", "name": "Voo Veloz", "type": "passive", "desc": "+30% velocidade de voo."},
					{"level": 15, "id": "aerial_dodge", "name": "Esquiva Aérea", "type": "active", "cooldown": 8.0, "desc": "Dash no ar em qualquer direção."},
					{"level": 30, "id": "sky_dancer", "name": "Dançarino do Céu", "type": "passive", "desc": "Pode atacar enquanto voa sem penalidade."},
					{"level": 50, "id": "wind_walker", "name": "Andarilho dos Ventos", "type": "active", "cooldown": 60.0, "desc": "Vento impulsiona: +100% velocidade por 10s."},
					{"level": 75, "id": "aerial_supremacy", "name": "Supremacia Aérea", "type": "passive", "desc": "+50% dano no ar, inimigos no ar recebem 2x dano."},
					{"level": 100, "id": "lord_of_skies", "name": "Senhor dos Céus", "type": "passive", "desc": "Stamina de voo infinita, imune a queda."}
				]
			},
			"coleta": {
				"name": "Coletor Supremo",
				"description": "Rendimento máximo, recursos raros, detecção.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "double_yield", "name": "Rendimento Duplo", "type": "passive", "desc": "25% chance de drop duplo ao coletar."},
					{"level": 15, "id": "rare_sense", "name": "Sentido Raro", "type": "passive", "desc": "Vê recursos raros no minimapa (50m)."},
					{"level": 30, "id": "swift_gather", "name": "Coleta Rápida", "type": "passive", "desc": "Coleta 50% mais rápido."},
					{"level": 50, "id": "master_harvester", "name": "Colheiteiro Mestre", "type": "passive", "desc": "Sempre obtém qualidade máxima."},
					{"level": 75, "id": "nature_blessing", "name": "Bênção da Natureza", "type": "active", "cooldown": 300.0, "desc": "Área rica em recursos por 5min."},
					{"level": 100, "id": "world_gatherer", "name": "Coletor do Mundo", "type": "passive", "desc": "Pode coletar qualquer coisa, mesmo sem ferramenta."}
				]
			},
			"sobrevivencia": {
				"name": "Sobrevivente",
				"description": "Resistência a ambientes, cura, acampamento, rastreamento.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "campfire", "name": "Fogueira", "type": "active", "cooldown": 60.0, "desc": "Cria fogueira: cura + regenera stamina."},
					{"level": 15, "id": "iron_stomach", "name": "Estômago de Ferro", "type": "passive", "desc": "Imune a veneno, come qualquer coisa."},
					{"level": 30, "id": "tracker", "name": "Rastreador", "type": "passive", "desc": "Vê pegadas recentes de jogadores/NPCs/mobs."},
					{"level": 50, "id": "wilderness_healer", "name": "Curandeiro Selvagem", "type": "active", "cooldown": 120.0, "desc": "Cura área grande, remove debuffs."},
					{"level": 75, "id": "adaptation", "name": "Adaptação", "type": "passive", "desc": "Imune a efeitos de clima extremo."},
					{"level": 100, "id": "one_with_wild", "name": "Um com a Natureza", "type": "passive", "desc": "Animais não atacam, pode domesticar bestas."}
				]
			}
		}
	},
	"comerciante": {
		"name": "Comerciante",
		"description": "Negociador, economista, mestre de mercado, caravanas.",
		"icon": "💰",
		"primary_stats": ["charisma", "intelligence", "luck"],
		"starting_masteries": ["negociacao", "caravana", "economia"],
		"mastery_branches": {
			"negociacao": {
				"name": "Negociação",
				"description": "Preços melhores, persuasão, contratos, leilões.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "haggle", "name": "Regatear", "type": "active", "cooldown": 30.0, "desc": "Próxima compra/venda: -20%/+20% preço."},
					{"level": 15, "id": "silver_tongue", "name": "Língua de Prata", "type": "passive", "desc": "NPCs compram por 15% mais, vendem por 15% menos."},
					{"level": 30, "id": "contract_master", "name": "Mestre dos Contratos", "type": "active", "cooldown": 300.0, "desc": "Cria contrato vinculativo entre jogadores."},
					{"level": 50, "id": "market_insight", "name": "Visão de Mercado", "type": "passive", "desc": "Vê histórico de preços de qualquer item."},
					{"level": 75, "id": "monopoly", "name": "Monopólio", "type": "active", "cooldown": 3600.0, "desc": "Controla preço de um item na região por 1h."},
					{"level": 100, "id": "trade_prince", "name": "Príncipe do Comércio", "type": "passive", "desc": "Taxa de mercado 0%, acesso a itens exclusivos."}
				]
			},
			"caravana": {
				"name": "Mestre de Caravanas",
				"description": "Transporte, escolta, rotas comerciais, armazenamento móvel.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "pack_mule", "name": "Mula de Carga", "type": "passive", "desc": "+100 slots de inventário."},
					{"level": 15, "id": "swift_cart", "name": "Carroça Veloz", "type": "active", "cooldown": 60.0, "desc": "Invoca carroça: +50% velocidade, +200 slots."},
					{"level": 30, "id": "guard_contract", "name": "Contrato de Guarda", "type": "active", "cooldown": 300.0, "desc": "Contrata NPCs guarda para escolta."},
					{"level": 50, "id": "trade_route", "name": "Rota Comercial", "type": "passive", "desc": "Rota passiva gera ouro/hora."},
					{"level": 75, "id": "fleet_master", "name": "Mestre de Frota", "type": "active", "cooldown": 1800.0, "desc": "Invoca frota de caravanas NPCs."},
					{"level": 100, "id": "caravan_king", "name": "Rei das Caravanas", "type": "passive", "desc": "Todas as caravanas aliadas ganham buffs globais."}
				]
			},
			"economia": {
				"name": "Economista",
				"description": "Investimento, banco, manipulação de mercado, moedas.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "interest", "name": "Juros", "type": "passive", "desc": "Ouro no banco rende 1%/dia."},
					{"level": 15, "id": "investment", "name": "Investimento", "type": "active", "cooldown": 86400.0, "desc": "Investe em cidade: retorna 2x em 7 dias."},
					{"level": 30, "id": "currency_exchange", "name": "Câmbio", "type": "active", "cooldown": 3600.0, "desc": "Converte moedas com taxa favorável."},
					{"level": 50, "id": "market_manipulation", "name": "Manipulação", "type": "active", "cooldown": 7200.0, "desc": "Cria escassez/fartura artificial de item."},
					{"level": 75, "id": "bank_owner", "name": "Dono do Banco", "type": "passive", "desc": "Ganha % de todas transações na região."},
					{"level": 100, "id": "economic_overlord", "name": "Senhor Econômico", "type": "passive", "desc": "Controla taxa de inflação global do servidor."}
				]
			}
		}
	},
	"lider": {
		"name": "Líder",
		"description": "Comandante, diplomata, fundador de civilizações, inspirador.",
		"icon": "👑",
		"primary_stats": ["leadership", "charisma", "wisdom"],
		"starting_masteries": ["comando", "diplomacia", "inspiracao"],
		"mastery_branches": {
			"comando": {
				"name": "Comando Tático",
				"description": "Ordens, formações, buffs de grupo, logística de guerra.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "rally", "name": "Convocar", "type": "active", "cooldown": 60.0, "desc": "Aliados próximos: +20% stats por 30s."},
					{"level": 15, "id": "formation", "name": "Formação", "type": "active", "cooldown": 120.0, "desc": "Cria formação: parede, cunha, círculo."},
					{"level": 30, "id": "logistics", "name": "Logística", "type": "passive", "desc": "Exército consome 50% menos suprimentos."},
					{"level": 50, "id": "war_cry", "name": "Grito de Guerra", "type": "active", "cooldown": 180.0, "desc": "Área grande: aliados imunes a medo, +30% dano."},
					{"level": 75, "id": "strategic_genius", "name": "Gênio Estratégico", "type": "passive", "desc": "Vê movimento inimigo no mapa (nevoeiro)."},
					{"level": 100, "id": "warlord", "name": "Senhor da Guerra", "type": "passive", "desc": "Comanda até 100 NPCs simultâneos."}
				]
			},
			"diplomacia": {
				"name": "Diplomacia",
				"description": "Tratados, alianças, paz, espionagem, influência.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "peace_treaty", "name": "Tratado de Paz", "type": "active", "cooldown": 300.0, "desc": "Impede PvP entre civs por 30min."},
					{"level": 15, "id": "alliance_broker", "name": "Corretor de Alianças", "type": "passive", "desc": "Alianças formam 50% mais rápido."},
					{"level": 30, "id": "spy_network", "name": "Rede de Espiões", "type": "active", "cooldown": 3600.0, "desc": "Vê logs de chat/ações de civ inimiga."},
					{"level": 50, "id": "cultural_exchange", "name": "Intercâmbio", "type": "passive", "desc": "Aliados compartilham 10% XP."},
					{"level": 75, "id": "world_parliament", "name": "Parlamento Mundial", "type": "active", "cooldown": 86400.0, "desc": "Convoca votação global de lei temporária."},
					{"level": 100, "id": "archon", "name": "Arconte", "type": "passive", "desc": "Voto conta como 3. Imune a traição."}
				]
			},
			"inspiracao": {
				"name": "Inspiração / Carisma",
				"description": "Buffs passivos, lealdade, recrutamento, legado.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "inspiring_presence", "name": "Presença Inspiradora", "type": "passive", "desc": "Aliados regeneram 2% vida/mana/s."},
					{"level": 15, "id": "loyalty", "name": "Lealdade", "type": "passive", "desc": "NPCs nunca desertam, +50% moral."},
					{"level": 30, "id": "recruit", "name": "Recrutar", "type": "active", "cooldown": 3600.0, "desc": "Converte NPC neutro em seguidor."},
					{"level": 50, "id": "legacy", "name": "Legado", "type": "passive", "desc": "Seus seguidores herdão 10% seus stats."},
					{"level": 75, "id": "beacon_of_hope", "name": "Farol de Esperança", "type": "active", "cooldown": 600.0, "desc": "Ressuscita aliados caídos em área grande."},
					{"level": 100, "id": "living_legend", "name": "Lenda Viva", "type": "passive", "desc": "Sua presença dá +1 nível em todas maestrias aos aliados."}
				]
			}
		}
	},

	# =====================================================================
	# NOVAS PROFISSÕES (8 adicionais = 14 total)
	# =====================================================================

	"alquimista": {
		"name": "Alquimista",
		"description": "Mestre de poções, elixires, transmutação, venenos e materiais mágicos.",
		"icon": "🧪",
		"primary_stats": ["intelligence", "dexterity", "alchemy"],
		"starting_masteries": ["pocoes", "transmutacao", "venenos"],
		"mastery_branches": {
			"pocoes": {
				"name": "Mestre de Poções",
				"description": "Cura, buffs, resistências, poções de combate.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "quick_brew", "name": "Preparo Rápido", "type": "passive", "desc": "Poções craftadas 50% mais rápido."},
					{"level": 15, "id": "potent_brew", "name": "Poção Potente", "type": "passive", "desc": "+25% efeito em todas poções."},
					{"level": 30, "id": "elixir_master", "name": "Mestre dos Elixires", "type": "active", "cooldown": 120.0, "desc": "Cria elixir que restaura 100% vida/mana."},
					{"level": 50, "id": "auto_potion", "name": "Auto-Poção", "type": "passive", "desc": "Usa poção automaticamente ao cair abaixo de 30% vida."},
					{"level": 75, "id": "panacea", "name": "Panaceia", "type": "active", "cooldown": 300.0, "desc": "Cura todas doenças, venenos, maldições em área."},
					{"level": 100, "id": "immortal_draught", "name": "Poção da Imortalidade", "type": "passive", "desc": "Uma vez por hora, evita a morte e cura 100%."}
				]
			},
			"transmutacao": {
				"name": "Transmutação",
				"description": "Transforma materiais, cria itens raros, essências.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "basic_transmute", "name": "Transmutar Básico", "type": "active", "cooldown": 60.0, "desc": "Transforma 10x material comum em 1x incomum."},
					{"level": 15, "id": "essence_extraction", "name": "Extração de Essência", "type": "active", "cooldown": 180.0, "desc": "Extrai essência mágica de itens encantados."},
					{"level": 30, "id": "mass_transmute", "name": "Transmutação em Massa", "type": "passive", "desc": "Transmuta pilhas inteiras de uma vez."},
					{"level": 50, "id": "true_transmute", "name": "Transmutação Verdadeira", "type": "active", "cooldown": 600.0, "desc": "Transforma qualquer material em qualquer outro (1:1)."},
					{"level": 75, "id": "philosophers_stone", "name": "Pedra Filosofal", "type": "passive", "desc": "Transmutações não falham, custo reduzido 50%."},
					{"level": 100, "id": "equivalent_exchange", "name": "Troca Equivalente", "type": "active", "cooldown": 3600.0, "desc": "Recria qualquer item destruído nas últimas 24h."}
				]
			},
			"venenos": {
				"name": "Venenos & Ácidos",
				"description": "Debuffs letais, armas envenenadas, controle de área.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "poison_weapon", "name": "Arma Envenenada", "type": "active", "cooldown": 30.0, "desc": "Próximos 5 ataques aplicam veneno (DoT)."},
					{"level": 15, "id": "acid_spray", "name": "Jato Ácido", "type": "active", "cooldown": 20.0, "desc": "Cone de ácido: dano + reduz armadura 30%."},
					{"level": 30, "id": "toxic_cloud", "name": "Nuvem Tóxica", "type": "active", "cooldown": 45.0, "desc": "Área venenosa: 50% cura recebida, DoT forte."},
					{"level": 50, "id": "venom_immunity", "name": "Imunidade Venenosa", "type": "passive", "desc": "Imune a veneno, reflete 50% DoT ao atacante."},
					{"level": 75, "id": "neurotoxin", "name": "Neurotoxina", "type": "active", "cooldown": 60.0, "desc": "Paralisa alvo por 3s, depois confusão 5s."},
					{"level": 100, "id": "plague_lord", "name": "Senhor da Praga", "type": "passive", "desc": "Inimigos mortos por seu veneno espalham praga."}
				]
			}
		}
	},

	"cacador": {
		"name": "Caçador",
		"description": "Mestre do arco, armadilhas, rastreamento, bestas e montarias.",
		"icon": "🏹",
		"primary_stats": ["agility", "perception", "survival"],
		"starting_masteries": ["arco", "armadilhas", "bestas"],
		"mastery_branches": {
			"arco": {
				"name": "Arcaria Suprema",
				"description": "Precisão, alcance, tiros especiais, cadência.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "steady_aim", "name": "Mira Firme", "type": "passive", "desc": "+30% precisão, +20% alcance."},
					{"level": 15, "id": "multishot", "name": "Tiro Múltiplo", "type": "active", "cooldown": 15.0, "desc": "Dispara 3 flechas em leque."},
					{"level": 30, "id": "piercing_shot", "name": "Tiro Perfurante", "type": "active", "cooldown": 20.0, "desc": "Atravessa inimigos, ignora 50% armadura."},
					{"level": 50, "id": "rain_of_arrows", "name": "Chuva de Flechas", "type": "active", "cooldown": 40.0, "desc": "Área grande: flechas caem do céu por 5s."},
					{"level": 75, "id": "true_shot", "name": "Tiro Verdadeiro", "type": "passive", "desc": "Críticos causam 3x dano, não erram."},
					{"level": 100, "id": "arrow_of_fate", "name": "Flecha do Destino", "type": "active", "cooldown": 120.0, "desc": "Um tiro: executa alvo abaixo de 20% vida."}
				]
			},
			"armadilhas": {
				"name": "Armadilhas & Emboscadas",
				"description": "Controle de área, dano atrasado, utilidade tática.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "snare_trap", "name": "Laço", "type": "active", "cooldown": 20.0, "desc": "Imobiliza primeiro inimigo que pisar (5s)."},
					{"level": 15, "id": "explosive_trap", "name": "Arm. Explosiva", "type": "active", "cooldown": 30.0, "desc": "Dano em área + derruba."},
					{"level": 30, "id": "freeze_trap", "name": "Arm. Congelante", "type": "active", "cooldown": 25.0, "desc": "Congela inimigos na área por 4s."},
					{"level": 50, "id": "trap_mastery", "name": "Mestre Armadilhas", "type": "passive", "desc": "Armadilhas invisíveis, +2 armadilhas ativas."},
					{"level": 75, "id": "death_trap", "name": "Arm. Mortal", "type": "active", "cooldown": 60.0, "desc": "Executa alvo abaixo de 15% vida na área."},
					{"level": 100, "id": "trap_field", "name": "Campo Minado", "type": "active", "cooldown": 180.0, "desc": "Planta 10 armadilhas aleatórias em área grande."}
				]
			},
			"bestas": {
				"name": "Mestre de Bestas",
				"description": "Domar, comandar, evoluir companheiros animais/mágicos.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "tame_beast", "name": "Domar Besta", "type": "active", "cooldown": 300.0, "desc": "Tenta domar besta selvagem (HP < 30%)."},
					{"level": 15, "id": "pack_leader", "name": "Líder da Matilha", "type": "passive", "desc": "Pode ter 2 bestas ativas simultâneas."},
					{"level": 30, "id": "beast_bond", "name": "Vínculo Bestial", "type": "passive", "desc": "Besta ganha 50% dos seus stats."},
					{"level": 50, "id": "feral_rage", "name": "Fúria Feral", "type": "active", "cooldown": 60.0, "desc": "Besta entra em fúria: +100% dano, 15s."},
					{"level": 75, "id": "chimera_tamer", "name": "Domador de Quimeras", "type": "passive", "desc": "Pode domar bestas lendárias/mágicas."},
					{"level": 100, "id": "beast_lord", "name": "Senhor das Bestas", "type": "passive", "desc": "Até 5 bestas, todas compartilham seus perks."}
				]
			}
		}
	},

	"sacerdote": {
		"name": "Sacerdote",
		"description": "Cura, buffs, proteção, luz, exorcismo, julgamento divino.",
		"icon": "✨",
		"primary_stats": ["wisdom", "charisma", "faith"],
		"starting_masteries": ["cura", "protecao", "julgamento"],
		"mastery_branches": {
			"cura": {
				"name": "Cura Divina",
				"description": "Restauração em massa, cura instantânea, ressurreição.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "heal", "name": "Curar", "type": "active", "cooldown": 8.0, "desc": "Cura alvo único: 30% vida máxima."},
					{"level": 15, "id": "prayer", "name": "Prece", "type": "active", "cooldown": 30.0, "desc": "Cura área: 20% vida máxima por 10s."},
					{"level": 30, "id": "mass_resurrection", "name": "Ressurreição em Massa", "type": "active", "cooldown": 300.0, "desc": "Revive todos aliados caídos em área (50% vida)."},
					{"level": 50, "id": "divine_grace", "name": "Graça Divina", "type": "passive", "desc": "Curas têm 25% chance de curar o dobro."},
					{"level": 75, "id": "miracle", "name": "Milagre", "type": "active", "cooldown": 600.0, "desc": "Cura total, remove todos debuffs, imunidade 10s."},
					{"level": 100, "id": "saint", "name": "Santidade", "type": "passive", "desc": "Aura permanente: aliados regeneram 5% vida/s."}
				]
			},
			"protecao": {
				"name": "Proteção Sagrada",
				"description": "Escudos, imunidades, limpeza, santuário.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "shield_of_faith", "name": "Escudo da Fé", "type": "active", "cooldown": 20.0, "desc": "Absorve dano igual a 50% vida máxima (10s)."},
					{"level": 15, "id": "cleanse", "name": "Purificar", "type": "active", "cooldown": 15.0, "desc": "Remove todos debuffs de alvo."},
					{"level": 30, "id": "sanctuary", "name": "Santuário", "type": "active", "cooldown": 60.0, "desc": "Zona sagrada: inimigos não entram, aliados +50% defesa."},
					{"level": 50, "id": "divine_aegis", "name": "Egide Divina", "type": "passive", "desc": "Escudos têm 2x duração e força."},
					{"level": 75, "id": "guardian_angel", "name": "Anjo da Guarda", "type": "active", "cooldown": 120.0, "desc": "Próxima morte de aliado é evitada, cura 100%."},
					{"level": 100, "id": "divine_bastion", "name": "Bastião Divino", "type": "passive", "desc": "Você e aliados imunes a CC enquanto acima de 50% vida."}
				]
			},
			"julgamento": {
				"name": "Julgamento / Luz",
				"description": "Dano sagrado, controle de mortos-vivos, execução.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "smite", "name": "Castigar", "type": "active", "cooldown": 10.0, "desc": "Dano sagrado: 2x contra mortos-vivos/demônios."},
					{"level": 15, "id": "holy_fire", "name": "Fogo Sagrado", "type": "active", "cooldown": 25.0, "desc": "Área queima inimigos maus, cura aliados."},
					{"level": 30, "id": "turn_undead", "name": "Expulsar Mortos", "type": "active", "cooldown": 45.0, "desc": "Foge mortos-vivos/demônios em área grande."},
					{"level": 50, "id": "judgment", "name": "Julgamento", "type": "active", "cooldown": 60.0, "desc": "Executa alvo mau abaixo de 25% vida."},
					{"level": 75, "id": "divine_retribution", "name": "Retribuição", "type": "passive", "desc": "Atacantes recebem dano sagrado = 30% do dano causado."},
					{"level": 100, "id": "wrath_of_light", "name": "Ira da Luz", "type": "active", "cooldown": 180.0, "desc": "Coluna de luz: dano massivo, purifica área."}
				]
			}
		}
	},

	"assassino": {
		"name": "Assassino",
		"description": "Furtividade, crítico, veneno, mobilidade, execução silenciosa.",
		"icon": "🗡️",
		"primary_stats": ["agility", "dexterity", "stealth"],
		"starting_masteries": ["furtividade", "execucao", "veneno"],
		"mastery_branches": {
			"furtividade": {
				"name": "Mestre das Sombras",
				"description": "Invisibilidade, silêncio, movimento silencioso, emboscada.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "stealth", "name": "Furtividade", "type": "active", "cooldown": 20.0, "desc": "Invisível por 10s. Quebra ao atacar."},
					{"level": 15, "id": "silent_step", "name": "Passo Silencioso", "type": "passive", "desc": "Movimento não faz som, não deixa rastros."},
					{"level": 30, "id": "shadow_walk", "name": "Andar nas Sombras", "type": "active", "cooldown": 30.0, "desc": "Teleporte curto entre sombras (20m)."},
					{"level": 50, "id": "perfect_stealth", "name": "Furtividade Perfeita", "type": "passive", "desc": "Não quebra invisibilidade ao atacar (1x/10s)."},
					{"level": 75, "id": "shadow_meld", "name": "Fusão Sombria", "type": "active", "cooldown": 60.0, "desc": "Torna-se intangível e invisível por 5s."},
					{"level": 100, "id": "one_with_shadow", "name": "Um com a Sombra", "type": "passive", "desc": "Permanentemente furtivo fora de combate."}
				]
			},
			"execucao": {
				"name": "Arte da Execução",
				"description": "Críticos massivos, finalização, dano explosivo.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "backstab", "name": "Golpe pelas Costas", "type": "active", "cooldown": 12.0, "desc": "Atrás do alvo: 300% dano, garante crítico."},
					{"level": 15, "id": "assassinate", "name": "Assassinar", "type": "active", "cooldown": 30.0, "desc": "Executa alvo abaixo de 20% vida instantaneamente."},
					{"level": 30, "id": "death_mark", "name": "Marca da Morte", "type": "active", "cooldown": 40.0, "desc": "Marca alvo: próximo crítico = execução se < 35%."},
					{"level": 50, "id": "killing_spree", "name": "Fúria Assassina", "type": "active", "cooldown": 60.0, "desc": "5 golpes instantâneos em alvos próximos."},
					{"level": 75, "id": "executioner", "name": "Executor", "type": "passive", "desc": "Críticos ignoram armadura, +100% dano crítico."},
					{"level": 100, "id": "reaper", "name": "Ceifador", "type": "active", "cooldown": 120.0, "desc": "Área: executa todos inimigos abaixo de 15% vida."}
				]
			},
			"veneno": {
				"name": "Venenos Letais",
				"description": "DoT extremo, venenos de combate, envenenamento de área.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "deadly_poison", "name": "Veneno Mortal", "type": "passive", "desc": "Ataques aplicam DoT forte (5% vida/s por 10s)."},
					{"level": 15, "id": "poisoned_blade", "name": "Lâmina Envenenada", "type": "active", "cooldown": 20.0, "desc": "Próximos 3 ataques: veneno instantâneo (15% vida)."},
					{"level": 30, "id": "venom_spray", "name": "Jato de Veneno", "type": "active", "cooldown": 25.0, "desc": "Cone: envenena todos, reduz cura 75%."},
					{"level": 50, "id": "neurotoxin", "name": "Neurotoxina", "type": "active", "cooldown": 45.0, "desc": "Paralisa + silencia + DoT massivo (8s)."},
					{"level": 75, "id": "plague_bearer", "name": "Portador da Praga", "type": "passive", "desc": "Vítimas de seu veneno espalham para aliados."},
					{"level": 100, "id": "touch_of_death", "name": "Toque da Morte", "type": "active", "cooldown": 180.0, "desc": "Toque: 50% vida máxima como dano puro, cura você."}
				]
			}
		}
	},

	"invocador": {
		"name": "Invocador",
		"description": "Evoca criaturas, espíritos, elementais, mortos-vivos, contratos.",
		"icon": "👻",
		"primary_stats": ["intelligence", "willpower", "summoning"],
		"starting_masteries": ["elementais", "espiritos", "necromancia"],
		"mastery_branches": {
			"elementais": {
				"name": "Elementais",
				"description": "Fogo, água, terra, ar - servos puros da natureza.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "summon_fire", "name": "Elemental de Fogo", "type": "active", "cooldown": 60.0, "desc": "Invoca elemental: dano em área, queima."},
					{"level": 15, "id": "summon_water", "name": "Elemental de Água", "type": "active", "cooldown": 60.0, "desc": "Invoca elemental: cura, limpa, desacelera."},
					{"level": 30, "id": "summon_earth", "name": "Elemental de Terra", "type": "active", "cooldown": 90.0, "desc": "Invoca elemental: tanque, taunt, parede."},
					{"level": 50, "id": "summon_air", "name": "Elemental de Ar", "type": "active", "cooldown": 60.0, "desc": "Invoca elemental: velocidade, esquiva, knockback."},
					{"level": 75, "id": "elemental_lord", "name": "Senhor Elemental", "type": "passive", "desc": "Até 4 elementais ativos, +50% stats."},
					{"level": 100, "id": "primal_avatar", "name": "Avatar Primal", "type": "active", "cooldown": 300.0, "desc": "Funde com elementais: imune a elementos, 2x stats 2min."}
				]
			},
			"espiritos": {
				"name": "Espíritos Ancestrais",
				"description": "Guias, protetores, sábios, buffs de grupo, visão.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "spirit_guide", "name": "Guia Espiritual", "type": "active", "cooldown": 120.0, "desc": "Invoca espírito: +20% XP/loot grupo 30min."},
					{"level": 15, "id": "spirit_shield", "name": "Escudo Espiritual", "type": "active", "cooldown": 45.0, "desc": "Espírito protege alvo: absorve 100% dano 8s."},
					{"level": 30, "id": "ancestral_wisdom", "name": "Sabedoria Ancestral", "type": "passive", "desc": "Grupo ganha +15% mana/regeneração."},
					{"level": 50, "id": "spirit_walk", "name": "Caminhada Espiritual", "type": "active", "cooldown": 60.0, "desc": "Forma espiritual: atravessa paredes, vê invisíveis."},
					{"level": 75, "id": "spirit_army", "name": "Exército Espiritual", "type": "active", "cooldown": 300.0, "desc": "Invoca 10 espíritos guerreiros por 2min."},
					{"level": 100, "id": "ancestor_avatar", "name": "Avatar Ancestral", "type": "active", "cooldown": 600.0, "desc": "Canaliza ancestral: todos skills sem CD 30s."}
				]
			},
			"necromancia": {
				"name": "Necromancia",
				"description": "Mortos-vivos, drenar vida, praga, lichdom.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "raise_skeleton", "name": "Erguer Esqueleto", "type": "active", "cooldown": 30.0, "desc": "Cria esqueleto de cadáver (até 3)."},
					{"level": 15, "id": "life_drain", "name": "Drenar Vida", "type": "active", "cooldown": 15.0, "desc": "Canalizado: cura você = dano causado."},
					{"level": 30, "id": "corpse_explosion", "name": "Explosão Cadavérica", "type": "active", "cooldown": 25.0, "desc": "Explode cadáver: dano em área = 50% HP máx."},
					{"level": 50, "id": "raise_abomination", "name": "Erguer Abominação", "type": "active", "cooldown": 180.0, "desc": "Cria abominação gigante (tanque + dano)."},
					{"level": 75, "id": "lich_form", "name": "Forma de Lich", "type": "active", "cooldown": 300.0, "desc": "Torna-se Lich: imune a frio/veneno, mana infinita 2min."},
					{"level": 100, "id": "death_lord", "name": "Senhor da Morte", "type": "passive", "desc": "Mata: ergue servo. Até 20 mortos-vivos ativos."}
				]
			}
		}
	},

	"bardo": {
		"name": "Bardo",
		"description": "Música, buffs, controle mental, carisma, lore, diplomacia.",
		"icon": "🎵",
		"primary_stats": ["charisma", "dexterity", "performance"],
		"starting_masteries": ["canto", "instrumento", "lore"],
		"mastery_branches": {
			"canto": {
				"name": "Canto de Poder",
				"description": "Buffs em área, cura, coragem, regeneração.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "inspiring_song", "name": "Canção Inspiradora", "type": "active", "cooldown": 30.0, "desc": "Aliados: +25% dano, +15% velocidade 30s."},
					{"level": 15, "id": "healing_hymn", "name": "Hino Curativo", "type": "active", "cooldown": 45.0, "desc": "Cura área: 15% vida/s por 20s."},
					{"level": 30, "id": "ballad_courage", "name": "Balada da Coragem", "type": "passive", "desc": "Aliados imunes a medo, +20% armadura."},
					{"level": 50, "id": "song_of_victory", "name": "Canção da Vitória", "type": "active", "cooldown": 120.0, "desc": "Após matar chefe: grupo +50% stats 5min."},
					{"level": 75, "id": "requiem", "name": "Réquiem", "type": "active", "cooldown": 180.0, "desc": "Inimigos: -50% stats, medo. Aliados: cura total."},
					{"level": 100, "id": "world_voice", "name": "Voz do Mundo", "type": "passive", "desc": "Suas músicas afetam zona inteira (chunk)."}
				]
			},
			"instrumento": {
				"name": "Mestre Instrumental",
				"description": "Controle mental, ilusões, som como arma, utilidade.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "lullaby", "name": "Canção de Ninar", "type": "active", "cooldown": 30.0, "desc": "Adormece inimigos em cone (10s)."},
					{"level": 15, "id": "discord", "name": "Discórdia", "type": "active", "cooldown": 40.0, "desc": "Inimigos atacam uns aos outros (confusão 8s)."},
					{"level": 30, "id": "sonic_blast", "name": "Explosão Sônica", "type": "active", "cooldown": 25.0, "desc": "Onda de som: dano + surdez + knockback."},
					{"level": 50, "id": "illusion", "name": "Ilusão", "type": "active", "cooldown": 60.0, "desc": "Cria cópias ilusórias do grupo (confunde IA)."},
					{"level": 75, "id": "silence", "name": "Silêncio", "type": "active", "cooldown": 45.0, "desc": "Zona de silêncio: sem skills/magia 10s."},
					{"level": 100, "id": "symphony_destruction", "name": "Sinfonia da Destruição", "type": "active", "cooldown": 300.0, "desc": "Dano massivo em área enorme, derruba estruturas."}
				]
			},
			"lore": {
				"name": "Guardião do Lore",
				"description": "Conhecimento, identificação, mapas, segredos, diplomacia.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "identify", "name": "Identificar", "type": "active", "cooldown": 10.0, "desc": "Revela todos stats/fracos de alvo."},
					{"level": 15, "id": "map_maker", "name": "Cartógrafo", "type": "passive", "desc": "Auto-mapeia chunks visitados, marca recursos."},
					{"level": 30, "id": "ancient_tongue", "name": "Língua Antiga", "type": "passive", "desc": "Lê/runas antigas, fala com qualquer NPC."},
					{"level": 50, "id": "secret_keeper", "name": "Guardião de Segredos", "type": "active", "cooldown": 3600.0, "desc": "Revela localização de masmorra/tesouro lendário."},
					{"level": 75, "id": "diplomat", "name": "Diplomata", "type": "passive", "desc": "+50% reputação ganha, acesso a facções secretas."},
					{"level": 100, "id": "living_library", "name": "Biblioteca Viva", "type": "passive", "desc": "Sabe localização de tudo no mundo (recursos, NPCs, bosses)."}
				]
			}
		}
	},

	"tecnomante": {
		"name": "Tecnomante",
		"description": "Tecnologia avançada, IA, drones, cibernética, hacking, realidade virtual.",
		"icon": "🤖",
		"primary_stats": ["intelligence", "dexterity", "tech"],
		"starting_masteries": ["drones", "cibernetica", "hacking"],
		"mastery_branches": {
			"drones": {
				"name": "Enxame de Drones",
				"description": "Drones de combate, suporte, reconhecimento, construção.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "combat_drone", "name": "Drone de Combate", "type": "active", "cooldown": 45.0, "desc": "Invoca drone: atira alvos (duração 60s)."},
					{"level": 15, "id": "heal_drone", "name": "Drone Médico", "type": "active", "cooldown": 60.0, "desc": "Invoca drone: cura aliados próximos."},
					{"level": 30, "id": "scout_drone", "name": "Drone Batedor", "type": "active", "cooldown": 30.0, "desc": "Invoca drone: revela mapa, marca inimigos."},
					{"level": 50, "id": "builder_drone", "name": "Drone Construtor", "type": "active", "cooldown": 120.0, "desc": "Invoca drone: repara/constroi estruturas auto."},
					{"level": 75, "id": "drone_swarm", "name": "Enxame", "type": "passive", "desc": "Até 6 drones ativos, compartilham alvos."},
					{"level": 100, "id": "drone_carrier", "name": "Porta-Drones", "type": "active", "cooldown": 300.0, "desc": "Invoca nave-mãe: spawn drones infinitos 5min."}
				]
			},
			"cibernetica": {
				"name": "Cibernética & Implantes",
				"description": "Auto-aperfeiçoamento, membros mecânicos, interface neural.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "cyber_arm", "name": "Braço Cibernético", "type": "passive", "desc": "+30% força, pode quebrar rochas com mãos."},
					{"level": 15, "id": "cyber_eye", "name": "Olho Cibernético", "type": "passive", "desc": "Visão noturna, zoom, vê através de paredes (5m)."},
					{"level": 30, "id": "neural_link", "name": "Link Neural", "type": "active", "cooldown": 60.0, "desc": "Conecta a máquinas: controla tecnologia inimiga."},
					{"level": 50, "id": "full_conversion", "name": "Conversão Total", "type": "passive", "desc": "Corpo 80% máquina: +100% stats, imune a veneno/doença."},
					{"level": 75, "id": "overclock", "name": "Overclock", "type": "active", "cooldown": 120.0, "desc": "+200% velocidade/ataque 15s, depois exaustão."},
					{"level": 100, "id": "transhuman", "name": "Transumano", "type": "passive", "desc": "Não envelhece, backup de mente (revive em base)."}
				]
			},
			"hacking": {
				"name": "Hacking & Realidade Virtual",
				"description": "Invasão, controle de sistemas, malware, realidade aumentada.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "hack_terminal", "name": "Invadir Terminal", "type": "active", "cooldown": 30.0, "desc": "Controla portas, torres, cofres tecnológicos."},
					{"level": 15, "id": "malware", "name": "Malware", "type": "active", "cooldown": 45.0, "desc": "Injeta vírus: inimigos tecnológicos viram aliados."},
					{"level": 30, "id": "firewall", "name": "Firewall", "type": "passive", "desc": "Imune a hack, reflete malware ao atacante."},
					{"level": 50, "id": "vr_construct", "name": "Constructo VR", "type": "active", "cooldown": 60.0, "desc": "Cria objetos reais do mundo virtual (temp.)."},
					{"level": 75, "id": "system_admin", "name": "Admin do Sistema", "type": "active", "cooldown": 300.0, "desc": "Controle total de tecnologia na zona (2min)."},
					{"level": 100, "id": "reality_hacker", "name": "Hacker da Realidade", "type": "passive", "desc": "Reescreve propriedades de itens/inimigos (1x/min)."}
				]
			}
		}
	},

	"guardiao_runico": {
		"name": "Guardião Rúnico",
		"description": "Híbrido magia + corpo a corpo, runas, wards, teleporte, proteção.",
		"icon": "🛡️✨",
		"primary_stats": ["strength", "intelligence", "runecraft"],
		"starting_masteries": ["runas_combate", "wards", "teleporte"],
		"mastery_branches": {
			"runas_combate": {
				"name": "Runas de Combate",
				"description": "Armas rúnicas, golpes elementais, explosões rúnicas.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "runic_blade", "name": "Lâmina Rúnica", "type": "active", "cooldown": 10.0, "desc": "Arma brilha: +50% dano elemental (fogo/gelo/raio) 20s."},
					{"level": 15, "id": "runic_blast", "name": "Explosão Rúnica", "type": "active", "cooldown": 15.0, "desc": "Golpe no chão: onda de runas explode em área."},
					{"level": 30, "id": "spell_sword", "name": "Espada Feiticeira", "type": "passive", "desc": "Ataques normais aplicam efeito runico aleatório."},
					{"level": 50, "id": "runic_storm", "name": "Tempestade Rúnica", "type": "active", "cooldown": 45.0, "desc": "Chuva de runas: dano massivo em área grande."},
					{"level": 75, "id": "runemaster", "name": "Mestre das Runas", "type": "passive", "desc": "Runas não têm CD, efeitos dobrados."},
					{"level": 100, "id": "living_rune", "name": "Runa Viva", "type": "active", "cooldown": 180.0, "desc": "Torna-se runa pura: invulnerável, voa, 2x dano 15s."}
				]
			},
			"wards": {
				"name": "Wards & Selos",
				"description": "Proteção de área, selos de contenção, armadilhas mágicas.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "ward_protection", "name": "Ward Protetor", "type": "active", "cooldown": 30.0, "desc": "Círculo: aliados +50% defesa, inimigos -30% velocidade."},
					{"level": 15, "id": "seal_magic", "name": "Selar Magia", "type": "active", "cooldown": 20.0, "desc": "Silencia magia em área (10s)."},
					{"level": 30, "id": "binding_ward", "name": "Ward Vinculante", "type": "active", "cooldown": 40.0, "desc": "Raíza e silencia inimigos em área (8s)."},
					{"level": 50, "id": "ward_network", "name": "Rede de Wards", "type": "passive", "desc": "Wards conectam: compartilham buffs, 3x alcance."},
					{"level": 75, "id": "absolute_ward", "name": "Ward Absoluto", "type": "active", "cooldown": 120.0, "desc": "Zona impenetrável: nada entra/sai 15s."},
					{"level": 100, "id": "world_ward", "name": "Ward Mundial", "type": "active", "cooldown": 3600.0, "desc": "Protege chunk inteiro de invasão/destruição 1h."}
				]
			},
			"teleporte": {
				"name": "Teleporte & Dimensional",
				"description": "Blink, portais, retorno, dobra espacial, refúgio.",
				"max_level": 100,
				"perks": [
					{"level": 5, "id": "blink", "name": "Pisca", "type": "active", "cooldown": 12.0, "desc": "Teleporte instantâneo 20m à frente."},
					{"level": 15, "id": "recall", "name": "Retorno", "type": "active", "cooldown": 300.0, "desc": "Teleporta para base/ponto seguro instantaneamente."},
					{"level": 30, "id": "portal", "name": "Portal", "type": "active", "cooldown": 60.0, "desc": "Cria portal bidirecional (2 min, 50m)."},
					{"level": 50, "id": "dimension_door", "name": "Porta Dimensional", "type": "active", "cooldown": 120.0, "desc": "Portal para qualquer waypoint conhecido."},
					{"level": 75, "id": "phase_shift", "name": "Mudança de Fase", "type": "active", "cooldown": 45.0, "desc": "Entra dimensão bolso: invulnerável, move livre 5s."},
					{"level": 100, "id": "omnipresence", "name": "Onisciência Espacial", "type": "passive", "desc": "Teleporte livre sem CD (1s entre uses), vê tudo no chunk."}
				]
			}
		}
	}
}

# =====================================================================
# ESTADO DO SISTEMA
# =====================================================================

# entity_id -> {profession, masteries: {mastery_id: level, xp}, unlocked_perks: []}
var entity_professions: Dictionary = {}

# Referências
var network: NetworkManager
var session: SessionManager
var skill_mastery: SkillMastery  # será criado na etapa 2

func _ready() -> void:
	if network != null:
		network.peer_connected.connect(_on_entity_connected)
		network.peer_disconnected.connect(_on_entity_disconnected)

# =====================================================================
# API PÚBLICA
# =====================================================================

## Inicializa profissão para uma entidade (jogador ou NPC).
func init_entity(entity_id: int, profession: String = "", is_npc: bool = false) -> void:
	var key := str(entity_id)
	if entity_professions.has(key):
		return

	var chosen_profession := profession
	if chosen_profession == "":
		# Escolhe aleatória se não especificada
		var profs := BASE_PROFESSIONS.keys()
		chosen_profession := profs[randi() % profs.size()]

	if not BASE_PROFESSIONS.has(chosen_profession):
		chosen_profession = "guerreiro"

	var masteries := {}
	var starting := BASE_PROFESSIONS[chosen_profession].starting_masteries
	for m_id in starting:
		masteries[m_id] = {"level": 1, "xp": 0.0}

	entity_professions[key] = {
		"profession": chosen_profession,
		"masteries": masteries,
		"unlocked_perks": [],
		"profession_xp": 0.0,
		"profession_level": 1
	}

	profession_changed.emit(entity_id, chosen_profession)
	print("ProfessionSystem: Entidade %d iniciou como %s" % [entity_id, chosen_profession])

## Muda a profissão base (reseta maestrias da antiga, mantém XP total).
func change_profession(entity_id: int, new_profession: String) -> bool:
	var key := str(entity_id)
	if not entity_professions.has(key) or not BASE_PROFESSIONS.has(new_profession):
		return false

	var data := entity_professions[key]
	var old_prof := data.profession

	# Mantém XP total da profissão para conversão futura
	data.profession = new_profession
	data.masteries = {}
	data.unlocked_perks = []

	var starting := BASE_PROFESSIONS[new_profession].starting_masteries
	for m_id in starting:
		data.masteries[m_id] = {"level": 1, "xp": 0.0}

	profession_changed.emit(entity_id, new_profession)
	print("ProfessionSystem: Entidade %d mudou de %s para %s" % [entity_id, old_prof, new_profession])
	return true

## Retorna a profissão atual da entidade.
func get_profession(entity_id: int) -> String:
	var data := entity_professions.get(str(entity_id))
	return data.profession if data else ""

## Ganha XP em uma maestria específica.
func gain_mastery_xp(entity_id: int, mastery_id: String, amount: float) -> void:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return

	var data := entity_professions[key]
	if not data.masteries.has(mastery_id):
		# Desbloqueia maestria se não tiver (cross-profession permitido em nível alto)
		if _can_unlock_mastery(entity_id, mastery_id):
			data.masteries[mastery_id] = {"level": 1, "xp": 0.0}
			mastery_unlocked.emit(entity_id, mastery_id)
		else:
			return

	var mastery := data.masteries[mastery_id]
	var old_level := mastery.level
	mastery.xp += amount

	# Calcula level baseado em XP (curva exponencial)
	var new_level := _xp_to_level(mastery.xp)
	new_level = clamp(new_level, 1, _get_max_level(mastery_id))

	if new_level > old_level:
		mastery.level = new_level
		mastery_leveled_up.emit(entity_id, mastery_id, new_level)
		_check_perk_unlocks(entity_id, mastery_id, old_level, new_level)

	mastery_xp_gained.emit(entity_id, mastery_id, amount)

	# Também dá XP na profissão base
	data.profession_xp += amount * 0.1
	data.profession_level = _xp_to_level(data.profession_xp)

## Verifica se pode desbloquear uma maestria (cross-profession).
func _can_unlock_mastery(entity_id: int, mastery_id: String) -> bool:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return false

	var data := entity_professions[key]
	var prof_data := BASE_PROFESSIONS[data.profession]

	# Se é da mesma profissão, permite (verifica pela key da branch)
	if prof_data.mastery_branches.has(mastery_id):
		return true

	# Cross-profession: permite se profissão level >= 50
	return data.profession_level >= 50

## Retorna level atual de uma maestria.
func get_mastery_level(entity_id: int, mastery_id: String) -> int:
	var data := entity_professions.get(str(entity_id))
	if not data or not data.masteries.has(mastery_id):
		return 0
	return data.masteries[mastery_id].level

## Retorna todas as maestrias da entidade.
func get_all_masteries(entity_id: int) -> Dictionary:
	var data := entity_professions.get(str(entity_id))
	return data.masteries.duplicate() if data else {}

## Retorna perks desbloqueados.
func get_unlocked_perks(entity_id: int) -> Array:
	var data := entity_professions.get(str(entity_id))
	return data.unlocked_perks.duplicate() if data else []

## Verifica se tem um perk específico.
func has_perk(entity_id: int, perk_id: String) -> bool:
	var perks := get_unlocked_perks(entity_id)
	return perk_id in perks

## Retorna dados completos da profissão para UI.
func get_profession_data(entity_id: int) -> Dictionary:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return {}

	var data := entity_professions[key]
	var prof_info := BASE_PROFESSIONS[data.profession].duplicate()

	# Adiciona progresso atual
	prof_info["current_level"] = data.profession_level
	prof_info["current_xp"] = data.profession_xp
	prof_info["masteries_progress"] = data.masteries.duplicate()
	prof_info["unlocked_perks"] = data.unlocked_perks.duplicate()

	return prof_info

# =====================================================================
# INTERNOS
# =====================================================================

func _xp_to_level(xp: float) -> int:
	# Curva: level = floor(sqrt(xp / 100)) + 1
	# Level 1: 0 XP, Level 10: ~900 XP, Level 50: ~240k XP, Level 100: ~990k XP
	return int(sqrt(xp / 100.0)) + 1

func _get_max_level(mastery_id: String) -> int:
	# Procura em todas profissões
	for prof in BASE_PROFESSIONS.values():
		for branch in prof.mastery_branches.values():
			if mastery_id in [p.id for p in branch.perks]:
				return branch.max_level
	return 100

func _check_perk_unlocks(entity_id: int, mastery_id: String, old_level: int, new_level: int) -> void:
	var key := str(entity_id)
	if not entity_professions.has(key):
		return

	# Procura o perk na definição
	var perk_data := _find_perk_definition(mastery_id)
	if not perk_data:
		return

	for perk in perk_data:
		if perk.level > old_level and perk.level <= new_level:
			entity_professions[key].unlocked_perks.append(perk.id)
			print("ProfessionSystem: Entidade %d desbloqueou perk %s (%s)" % [entity_id, perk.id, perk.name])

func _find_perk_definition(mastery_id: String) -> Array:
	for prof in BASE_PROFESSIONS.values():
		for branch_key in prof.mastery_branches.keys():
			var branch := prof.mastery_branches[branch_key]
			# Verifica se mastery_id corresponde a esta branch (pelo key)
			if branch_key == mastery_id:
				return branch.perks
	return []

# Serialização para save
func get_save_data() -> Dictionary:
	var save := {}
	for key in entity_professions.keys():
		save[key] = entity_professions[key].duplicate()
	return save

func load_save_data(data: Dictionary) -> void:
	entity_professions = data.duplicate()

# Callbacks
func _on_entity_connected(peer_id: int) -> void:
	# Jogadores são inicializados pelo main.gd
	pass

func _on_entity_disconnected(peer_id: int) -> void:
	# Mantém dados para save
	pass

# =====================================================================
# HELPERS PARA NPCs ESCOLHEREM PROFISSÃO INTELIGENTEMENTE
# =====================================================================

## Sugere profissão baseada em personalidade/necessidades do NPC.
func suggest_profession_for_npc(personality: Dictionary, needs: Dictionary) -> String:
	var scores := {}

	# Guerreiro: alta agressividade, coragem
	scores["guerreiro"] = personality.aggressiveness * 0.6 + personality.bravery * 0.4

	# Mago: alta curiosidade, inteligência
	scores["mago"] = personality.curiosity * 0.7 + (1.0 - personality.laziness) * 0.3

	# Artesão: baixa preguiça, alta curiosidade
	scores["artesao"] = (1.0 - personality.laziness) * 0.5 + personality.curiosity * 0.5

	# Explorador: alta curiosidade, sociabilidade
	scores["explorador"] = personality.curiosity * 0.6 + personality.sociability * 0.4

	# Comerciante: alta sociabilidade, honestidade
	scores["comerciante"] = personality.sociability * 0.6 + personality.honesty * 0.4

	# Líder: alta sociabilidade, coragem, baixa agressividade
	scores["lider"] = personality.sociability * 0.4 + personality.bravery * 0.3 + (1.0 - personality.aggressiveness) * 0.3

	# Alquimista: curiosidade + não preguiçoso + inteligência
	scores["alquimista"] = personality.curiosity * 0.5 + (1.0 - personality.laziness) * 0.3 + 0.2

	# Caçador: agressividade + curiosidade + percepção
	scores["cacador"] = personality.aggressiveness * 0.4 + personality.curiosity * 0.4 + personality.bravery * 0.2

	# Sacerdote: honestidade + sociabilidade + baixa agressividade
	scores["sacerdote"] = personality.honesty * 0.5 + personality.sociability * 0.3 + (1.0 - personality.aggressiveness) * 0.2

	# Assassino: agressividade + curiosidade + baixa honestidade
	scores["assassino"] = personality.aggressiveness * 0.5 + personality.curiosity * 0.3 + (1.0 - personality.honesty) * 0.2

	# Invocador: curiosidade + coragem + vontade
	scores["invocador"] = personality.curiosity * 0.4 + personality.bravery * 0.4 + 0.2

	# Bardo: sociabilidade + curiosidade + carisma
	scores["bardo"] = personality.sociability * 0.5 + personality.curiosity * 0.3 + personality.honesty * 0.2

	# Tecnomante: curiosidade + não preguiçoso + inteligência
	scores["tecnomante"] = personality.curiosity * 0.5 + (1.0 - personality.laziness) * 0.3 + 0.2

	# Guardião Rúnico: coragem + curiosidade + honestidade
	scores["guardiao_runico"] = personality.bravery * 0.4 + personality.curiosity * 0.3 + personality.honesty * 0.3

	# Retorna a maior pontuação
	var best := "guerreiro"
	var best_score := -1.0
	for prof in scores.keys():
		if scores[prof] > best_score:
			best_score = scores[prof]
			best = prof

	return best