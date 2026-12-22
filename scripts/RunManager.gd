extends RefCounted
class_name RunManager

const GameL10n := preload("res://scripts/GameL10n.gd")

const BOSS_PROFILES := {
	"zeus_storm": {
		"title": "Myrskyn Herra (Zeus)",
		"fi": "Parittomien kierrosten alussa 2 läpäisevää vahinkoa satunnaiseen yksikköösi.",
		"heroes": ["Zeus", "Crystal Maiden", "Luna", "Storm Spirit", "Skywrath Mage"]
	},
	"kanna_swarm": {
		"title": "Lauman Äiti (Kanna)",
		"fi": "Aloittaa keskikaistalla ylimääräisellä Melee Creepillä ja kutsuu lisäjoukon k.2.",
		"heroes": ["Kanna", "Prellex", "Venomancer", "Lycan", "Treant Protector"]
	},
	"sorla_siege": {
		"title": "Piirityspäällikkö (Sorla)",
		"fi": "Kaikilla vihollisyksiköillä on +1 Siege taistelussa (osuessaan estettyynkin).",
		"heroes": ["Sorla Khan", "Axe", "Bristleback", "Legion Commander", "Sven"]
	},
	"bounty_gold": {
		"title": "Kultakeisari (Bounty Hunter)",
		"fi": "Aloittaa 30 kullalla kauppaan ja saa +1 aloituskortin.",
		"heroes": ["Bounty Hunter", "Phantom Assassin", "Sniper", "Lich", "Lion"]
	},
	"axe_legion": {
		"title": "Verilegioona (Axe)",
		"fi": "Kaikki vihollissankarit aloittavat +1 ATK ja +1 Panssarilla.",
		"heroes": ["Axe", "Centaur Warrunner", "Ursa", "Magnus", "Tidehunter"]
	},
	"veno_plague": {
		"title": "Ruttohaltija (Venomancer)",
		"fi": "Kutsuu 1 Plague Wardin (Kuolettava) satunnaiseen kaistaan heti kierroksella 1.",
		"heroes": ["Venomancer", "Viper", "Necrophos", "Abaddon", "Pugna"]
	}
}

static func create_new_run(engine: MatchEngine, meta: MetaProgress, heroes: Array[String], difficulty: String, length_stops: int, start_relic_id: String, rng: RandomNumberGenerator, custom_start_deck: Array = []) -> Dictionary:
	var base_deck_names: Array = []
	if not custom_start_deck.is_empty():
		for cn in custom_start_deck:
			base_deck_names.append(str(cn))
	else:
		engine.start_match(heroes, difficulty, {"allowedPoolNames": meta.unlocked_cards})
		for c in engine.state["players"][1]["deck"]:
			base_deck_names.append(str(c["name"]))
		for c in engine.state["players"][1]["hand"]:
			base_deck_names.append(str(c["name"]))

	var graph: Dictionary = _build_branching_map(length_stops, rng)
	var layers: Array = graph["layers"]
	var nodes_by_id: Dictionary = graph["nodesById"]
	var relics: Array = []
	if not start_relic_id.is_empty():
		relics.append(start_relic_id)

	var upg := {}
	for hn in heroes:
		upg[hn] = {"atk": 0, "arm": 0, "hp": 0, "keywords": []}

	return {
		"active": true,
		"length": length_stops,
		"step": 0,
		"difficulty": difficulty,
		"heroes": heroes.duplicate(),
		"deckCards": base_deck_names,
		"benchedCards": [],
		"goldedCards": [],
		"relics": relics,
		"heroUpgrades": upg,
		"bonusTowerHp": 0,
		"bonusGold": 0,
		"layers": layers,
		"nodesById": nodes_by_id,
		"visitedIds": [],
		"availableNextIds": ["L0_C0"],
		"selectedNextId": "L0_C0",
		"pendingReward": "",
		"finished": false,
		"won": false
	}

static func _make_node(id: String, layer: int, col: int, kind: String, title: String, desc: String, reward: String, enemy_hp: int, boss_id: String, next_ids: Array) -> Dictionary:
	return {
		"id": id,
		"layer": layer,
		"col": col,
		"kind": kind,
		"title": title,
		"desc": desc,
		"reward": reward,
		"enemyHp": enemy_hp,
		"bossId": boss_id,
		"nextIds": next_ids
	}

static func _build_branching_map(length_stops: int, rng: RandomNumberGenerator) -> Dictionary:
	var boss_keys := BOSS_PROFILES.keys()
	var mid_boss: String = str(boss_keys[rng.randi_range(0, boss_keys.size() - 1)])
	var end_boss: String = str(boss_keys[rng.randi_range(0, boss_keys.size() - 1)])
	var alt_boss: String = str(boss_keys[(boss_keys.find(mid_boss) + 2) % boss_keys.size()])
	if boss_keys.size() > 1 and end_boss == mid_boss:
		end_boss = str(boss_keys[(boss_keys.find(mid_boss) + 1) % boss_keys.size()])

	var layers: Array = []
	if length_stops <= 5:
		# 5 taistelua + krouvi, alttari, takomo, aarre ja lähde välissä (8 kerrosta)
		layers = [
			[_make_node("L0_C0", 0, 0, "battle", "Taistelu 1/5 · Etuvartio", "Alkukahakka · 26 HP", "card", 26, "", ["L1_C0", "L1_C1"])],
			[
				_make_node("L1_C0", 1, 0, "tavern", "Bobin Krouvi", "Kultaa, monista tai karsi", "tavern", 0, "", ["L2_C0", "L2_C1"]),
				_make_node("L1_C1", 1, 1, "altar", "Muinaisalttari", "Valitse 1/3 Reliikki", "relic", 0, "", ["L2_C0", "L2_C1"])
			],
			[
				_make_node("L2_C0", 2, 0, "battle", "Taistelu 2/5 · Partio", "30 HP · Kortti & Kehitys", "card_and_upgrade", 30, "", ["L3_C0", "L3_C1"]),
				_make_node("L2_C1", 2, 1, "battle", "Taistelu 2/5 · Eliittivartio", "33 HP · Reliikki", "relic", 33, "", ["L3_C0", "L3_C1"])
			],
			[
				_make_node("L3_C0", 3, 0, "forge", "Sankaritakomo", "Kehitä sankaria", "hero_upgrade", 0, "", ["L4_C0"]),
				_make_node("L3_C1", 3, 1, "treasure", "Aarrekätkö", "Aktiivinen Aarre pakkaan", "treasure", 0, "", ["L4_C0"])
			],
			[_make_node("L4_C0", 4, 0, "boss", "Taistelu 3/5 · Välipomo", "%s · 36 HP" % str(BOSS_PROFILES[mid_boss]["title"]), "mid_boss", 36, mid_boss, ["L5_C0", "L5_C1"])],
			[
				_make_node("L5_C0", 5, 0, "tavern", "Bobin Krouvi", "2 Krouvipalvelua", "tavern", 0, "", ["L6_C0", "L6_C1"]),
				_make_node("L5_C1", 5, 1, "shrine", "Voiman Lähde", "Tornit +5 HP & Aarre", "shrine_treasure", 0, "", ["L6_C0", "L6_C1"])
			],
			[
				_make_node("L6_C0", 6, 0, "battle", "Taistelu 4/5 · Kenraalin Kaarti", "40 HP · Harv. kortti & +8g", "card_and_gold", 40, "", ["L7_C0"]),
				_make_node("L6_C1", 6, 1, "battle", "Taistelu 4/5 · Tiedustelijat", "37 HP · Aarre & Kehitys", "treasure_and_upgrade", 37, "", ["L7_C0"])
			],
			[_make_node("L7_C0", 7, 0, "boss", "Taistelu 5/5 · Loppupomo", "%s · 44 HP" % str(BOSS_PROFILES[end_boss]["title"]), "final_victory", 44, end_boss, [])]
		]
	else:
		# 10 taistelua + krouveja, alttareita, takomoja, aarteita ja lähteitä välissä (16 kerrosta)
		layers = [
			[_make_node("L0_C0", 0, 0, "battle", "Taistelu 1/10 · Etuvartio", "Alkukahakka · 25 HP", "card", 25, "", ["L1_C0", "L1_C1"])],
			[
				_make_node("L1_C0", 1, 0, "altar", "Muinaisalttari", "Valitse Reliikki", "relic", 0, "", ["L2_C0", "L2_C1"]),
				_make_node("L1_C1", 1, 1, "forge", "Sankaritakomo", "Kehitä sankaria", "hero_upgrade", 0, "", ["L2_C0", "L2_C1"])
			],
			[
				_make_node("L2_C0", 2, 0, "battle", "Taistelu 2/10 · Metsäpartio", "28 HP · Kortti & Kehitys", "card_and_upgrade", 28, "", ["L3_C0", "L3_C1"]),
				_make_node("L2_C1", 2, 1, "battle", "Taistelu 2/10 · Ryöstöjoukko", "30 HP · Harv. kortti & +8g", "card_and_gold", 30, "", ["L3_C0", "L3_C1"])
			],
			[
				_make_node("L3_C0", 3, 0, "tavern", "Bobin Krouvi", "2 Krouvipalvelua", "tavern", 0, "", ["L4_C0", "L4_C1"]),
				_make_node("L3_C1", 3, 1, "treasure", "Aarrekätkö", "Aktiivinen Aarre", "treasure", 0, "", ["L4_C0", "L4_C1"])
			],
			[
				_make_node("L4_C0", 4, 0, "battle", "Taistelu 3/10 · Eliittivartio", "32 HP · Palkinto: Reliikki", "relic", 32, "", ["L5_C0", "L5_C1"]),
				_make_node("L4_C1", 4, 1, "battle", "Taistelu 3/10 · Sotajoukko", "34 HP · Aarre & Kehitys", "treasure_and_upgrade", 34, "", ["L5_C0", "L5_C1"])
			],
			[
				_make_node("L5_C0", 5, 0, "shrine", "Voiman Lähde", "Tornit +5 HP & Kehitys", "shrine_upgrade", 0, "", ["L6_C0", "L6_C1"]),
				_make_node("L5_C1", 5, 1, "forge", "Sankaritakomo", "Kehitä sankaria", "hero_upgrade", 0, "", ["L6_C0", "L6_C1"])
			],
			[
				_make_node("L6_C0", 6, 0, "battle", "Taistelu 4/10 · Etujoukko", "35 HP · Kortti & Kehitys", "card_and_upgrade", 35, "", ["L7_C0"]),
				_make_node("L6_C1", 6, 1, "battle", "Taistelu 4/10 · Vartiotorni", "36 HP · Harv. kortti / karsi", "card_or_trim", 36, "", ["L7_C0"])
			],
			[_make_node("L7_C0", 7, 0, "boss", "Taistelu 5/10 · Välipomo", "%s · 38 HP" % str(BOSS_PROFILES[mid_boss]["title"]), "mid_boss", 38, mid_boss, ["L8_C0", "L8_C1", "L8_C2"])],
			[
				_make_node("L8_C0", 8, 0, "tavern", "Bobin Krouvi", "2 Krouvipalvelua", "tavern", 0, "", ["L9_C0", "L9_C1"]),
				_make_node("L8_C1", 8, 1, "altar", "Suuri Alttari", "Valitse Reliikki", "relic", 0, "", ["L9_C0", "L9_C1"]),
				_make_node("L8_C2", 8, 2, "treasure", "Muinaisarkku", "Aktiivinen Aarre", "treasure", 0, "", ["L9_C1"])
			],
			[
				_make_node("L9_C0", 9, 0, "battle", "Taistelu 6/10 · Varuskunta", "39 HP · Kortti & Kehitys", "card_and_upgrade", 39, "", ["L10_C0", "L10_C1"]),
				_make_node("L9_C1", 9, 1, "battle", "Taistelu 6/10 · Mustat Ritarit", "41 HP · Aarre & Kehitys", "treasure_and_upgrade", 41, "", ["L10_C0", "L10_C1"])
			],
			[
				_make_node("L10_C0", 10, 0, "shrine", "Aarre & Lähde", "Tornit +5 HP & Aarre", "shrine_treasure", 0, "", ["L11_C0", "L11_C1"]),
				_make_node("L10_C1", 10, 1, "tavern", "Krouvin Sivuhuone", "2 Krouvipalvelua", "tavern", 0, "", ["L11_C0", "L11_C1"])
			],
			[
				_make_node("L11_C0", 11, 0, "battle", "Taistelu 7/10 · Piiritysjoukko", "42 HP · Harv. kortti & +8g", "card_and_gold", 42, "", ["L12_C0", "L12_C1"]),
				_make_node("L11_C1", 11, 1, "battle", "Taistelu 7/10 · Verivartio", "43 HP · Reliikki", "relic", 43, "", ["L12_C0", "L12_C1"])
			],
			[
				_make_node("L12_C0", 12, 0, "battle", "Taistelu 8/10 · Komentaja", "44 HP · Aarre & Kehitys", "treasure_and_upgrade", 44, "", ["L13_C0", "L13_C1"]),
				_make_node("L12_C1", 12, 1, "battle", "Taistelu 8/10 · Tuhon Partio", "42 HP · Kortti & Kehitys", "card_and_upgrade", 42, "", ["L13_C1", "L13_C2"])
			],
			[
				_make_node("L13_C0", 13, 0, "tavern", "Viimeinen Krouvi", "2 Krouvipalvelua", "tavern", 0, "", ["L14_C0"]),
				_make_node("L13_C1", 13, 1, "forge", "Mestarin Takomo", "Kehitä sankaria", "hero_upgrade", 0, "", ["L14_C0", "L14_C1"]),
				_make_node("L13_C2", 13, 2, "shrine", "Pyhä Lähde", "Tornit +5 HP & Aarre", "shrine_treasure", 0, "", ["L14_C1"])
			],
			[
				_make_node("L14_C0", 14, 0, "battle", "Taistelu 9/10 · Kenraalin Kaarti", "45 HP · Harv. kortti & +8g", "card_and_gold", 45, alt_boss, ["L15_C0"]),
				_make_node("L14_C1", 14, 1, "battle", "Taistelu 9/10 · Kuninkaan Kaarti", "43 HP · Aarre & Kehitys", "treasure_and_upgrade", 43, "", ["L15_C0"])
			],
			[_make_node("L15_C0", 15, 0, "boss", "Taistelu 10/10 · Loppupomo", "%s · 48 HP" % str(BOSS_PROFILES[end_boss]["title"]), "final_victory", 48, end_boss, [])]
		]

	var nodes_by_id := {}
	for lay in layers:
		for n in lay:
			var nd: Dictionary = n
			nodes_by_id[str(nd["id"])] = nd
	return {"layers": layers, "nodesById": nodes_by_id}

static func get_active_node(run_state: Dictionary) -> Dictionary:
	var nbid: Dictionary = run_state.get("nodesById", {})
	var sel_id: String = str(run_state.get("selectedNextId", ""))
	if not sel_id.is_empty() and nbid.has(sel_id):
		return nbid[sel_id]
	var nodes: Array = run_state.get("nodes", [])
	var step_idx: int = int(run_state.get("step", 0))
	if step_idx >= 0 and step_idx < nodes.size():
		return nodes[step_idx]
	return {}

static func select_next_node(run_state: Dictionary, node_id: String) -> bool:
	var avail: Array = run_state.get("availableNextIds", [])
	if not avail.has(node_id):
		return false
	run_state["selectedNextId"] = node_id
	return true

static func advance_after_node_completed(run_state: Dictionary) -> void:
	var cur: Dictionary = get_active_node(run_state)
	var cur_id: String = str(cur.get("id", ""))
	if not cur_id.is_empty():
		var vis: Array = run_state.get("visitedIds", [])
		if not vis.has(cur_id):
			vis.append(cur_id)
		run_state["visitedIds"] = vis
		var nexts: Array = cur.get("nextIds", [])
		run_state["availableNextIds"] = nexts.duplicate()
		run_state["selectedNextId"] = str(nexts[0]) if not nexts.is_empty() else ""
	run_state["step"] = int(run_state.get("step", 0)) + 1

static func start_node_battle(run_state: Dictionary, engine: MatchEngine, meta: MetaProgress) -> void:
	var node: Dictionary = get_active_node(run_state)
	if node.is_empty():
		return
	var heroes: Array[String] = []
	for h in run_state.get("heroes", []):
		heroes.append(str(h))
	var relics: Array[String] = []
	for r in run_state.get("relics", []):
		relics.append(str(r))

	var boss_id: String = str(node.get("bossId", ""))
	var boss_heroes: Array[String] = []
	var boss_title: String = ""
	if not boss_id.is_empty() and BOSS_PROFILES.has(boss_id):
		var bp: Dictionary = BOSS_PROFILES[boss_id]
		boss_title = str(bp.get("title", ""))
		for bh in bp.get("heroes", []):
			boss_heroes.append(str(bh))

	var p_hp: int = 40 + int(run_state.get("bonusTowerHp", 0))
	if relics.has("iron_walls"):
		p_hp += 10
	var p_gold: int = 15 + int(run_state.get("bonusGold", 0))
	if relics.has("gold_chest"):
		p_gold += 12

	var diff: String = str(run_state.get("difficulty", "normal"))
	var base_hp: int = int(node.get("enemyHp", 35))
	var layers: Array = run_state.get("layers", [])
	var total_layers: int = maxi(1, layers.size() if not layers.is_empty() else int(run_state.get("length", 10)))
	var cur_layer: int = int(node.get("layer", int(run_state.get("step", 0))))
	var progress: float = clampf(float(cur_layer) / float(maxi(1, total_layers - 1)), 0.0, 1.0)
	var is_boss: bool = (str(node.get("kind", "")) == "boss")

	var e_hp: int = base_hp
	var e_gold: int = 30 if boss_id == "bounty_gold" else 15
	var enemy_hero_bonus := {"atk": 0, "arm": 0, "hp": 0}
	var enemy_creep_bonus := {"atk": 0, "hp": 0}

	if diff == "easy":
		e_hp = maxi(24, base_hp - 3)
		if progress >= 0.75:
			enemy_hero_bonus = {"atk": 1, "arm": 0, "hp": 2}
		e_gold += (6 if is_boss else 0)
	elif diff == "hard":
		e_hp = base_hp + 6 + int(round(progress * 12.0)) + (6 if is_boss else 0)
		if progress < 0.25:
			enemy_hero_bonus = {"atk": 1, "arm": 0, "hp": 2}
			enemy_creep_bonus = {"atk": 0, "hp": 1}
		elif progress < 0.60:
			enemy_hero_bonus = {"atk": 2, "arm": 1, "hp": 4}
			enemy_creep_bonus = {"atk": 1, "hp": 2}
		else:
			enemy_hero_bonus = {"atk": 3 + (1 if is_boss else 0), "arm": 1 + (1 if progress >= 0.88 else 0), "hp": 6 + (2 if is_boss else 0)}
			enemy_creep_bonus = {"atk": 1, "hp": 3}
		e_gold += int(round(progress * 18.0)) + (10 if is_boss else 0)
	else:
		# Normal: clear progression so later stops challenge upgraded player decks & heroes
		e_hp = base_hp + int(round(progress * 10.0)) + (5 if is_boss else 0)
		if progress < 0.20:
			enemy_hero_bonus = {"atk": 0, "arm": 0, "hp": 1}
		elif progress < 0.55:
			enemy_hero_bonus = {"atk": 1, "arm": 1 if is_boss else 0, "hp": 2 + (2 if is_boss else 0)}
			enemy_creep_bonus = {"atk": 0, "hp": 1}
		elif progress < 0.85:
			enemy_hero_bonus = {"atk": 2, "arm": 1, "hp": 4}
			enemy_creep_bonus = {"atk": 1, "hp": 2}
		else:
			enemy_hero_bonus = {"atk": 3, "arm": 1, "hp": 6 + (1 if is_boss else 0)}
			enemy_creep_bonus = {"atk": 1, "hp": 3}
		e_gold += int(round(progress * 15.0)) + (8 if is_boss else 0)

	var deck_copy: Array = []
	for cn in run_state.get("deckCards", []):
		deck_copy.append(str(cn))

	engine.start_match(heroes, diff, {
		"customDeckCards": deck_copy,
		"goldedCards": run_state.get("goldedCards", []),
		"playerRelics": relics,
		"heroUpgrades": run_state.get("heroUpgrades", {}),
		"heroLevels": meta.all_hero_levels_map(heroes),
		"enemyHeroBonus": enemy_hero_bonus,
		"enemyCreepBonus": enemy_creep_bonus,
		"playerTowerHp": p_hp,
		"enemyTowerHp": e_hp,
		"playerStartGold": p_gold,
		"enemyStartGold": e_gold,
		"bossId": boss_id,
		"bossHeroes": boss_heroes,
		"bossTitle": boss_title
	})

static func roll_treasure_choices(owned_deck: Array, rng: RandomNumberGenerator) -> Array[String]:
	var fresh: Array[String] = []
	var all_t: Array[String] = []
	for tn in MatchEngine.TREASURE_CARDS.keys():
		var ts: String = str(tn)
		all_t.append(ts)
		if not owned_deck.has(ts):
			fresh.append(ts)
	var src: Array[String] = fresh if fresh.size() >= 3 else all_t
	var out: Array[String] = []
	var tries: int = 0
	while out.size() < 3 and tries < 40 and not src.is_empty():
		tries += 1
		var cand: String = src[rng.randi_range(0, src.size() - 1)]
		if not out.has(cand):
			out.append(cand)
	return out

static func roll_card_choices(engine: MatchEngine, meta: MetaProgress, heroes: Array[String], rare_only: bool, rng: RandomNumberGenerator) -> Array[String]:
	var hero_cols := {}
	for hn in heroes:
		var hc: Dictionary = engine.cards_by_name.get(hn, {})
		if hc.has("color"):
			hero_cols[str(hc["color"])] = true

	var pool_match: Array[String] = []
	var pool_any: Array[String] = []
	for nm in engine.cards_by_name.keys():
		if MatchEngine.TREASURE_CARDS.has(nm):
			continue
		var c: Dictionary = engine.cards_by_name[nm]
		var ct: String = str(c.get("type", ""))
		var ok: bool = false
		if ct == "Creep" and engine.is_creep_supported(c):
			ok = true
		elif ct == "Spell" and MatchEngine.SPELL_EFFECTS.has(nm):
			ok = true
		elif ct == "Improvement" and MatchEngine.IMPROVEMENT_EFFECTS.has(nm):
			ok = true
		if not ok:
			continue
		if rare_only and engine.base_mana_cost(c) < 4 and not engine.is_signature_spell(nm):
			continue
		if not rare_only and not meta.unlocked_cards.has(nm) and not engine.is_signature_spell(nm) and rng.randf() < 0.4:
			pass
		pool_any.append(nm)
		if hero_cols.has(str(c.get("color", "None"))):
			pool_match.append(nm)

	var source: Array[String] = pool_match if pool_match.size() >= 3 else pool_any
	var out: Array[String] = []
	var tries: int = 0
	while out.size() < 3 and tries < 80 and not source.is_empty():
		tries += 1
		var cand: String = source[rng.randi_range(0, source.size() - 1)]
		if not out.has(cand):
			out.append(cand)
	return out

static func roll_relic_choices(meta: MetaProgress, owned_relics: Array, rng: RandomNumberGenerator) -> Array[String]:
	var cands: Array[String] = []
	for rid in meta.unlocked_relics:
		if not owned_relics.has(rid):
			cands.append(rid)
	if cands.is_empty():
		for rid in MetaProgress.RELICS.keys():
			if not owned_relics.has(str(rid)):
				cands.append(str(rid))
	var out: Array[String] = []
	while out.size() < 3 and not cands.is_empty():
		var idx: int = rng.randi_range(0, cands.size() - 1)
		out.append(cands[idx])
		cands.remove_at(idx)
	return out

static func roll_hero_upgrade_options(rng: RandomNumberGenerator = null) -> Array[Dictionary]:
	var kws := [
		{"kw": "divineShield", "title": "Jumalallinen Kilpi", "fi": "+1 HP & Kilpi (estää ensimmäisen osuman)"},
		{"kw": "firstStrike", "title": "Mestarin Ensi-isku", "fi": "+1 HP & Ensi-isku (lyö ensin taistelussa)"},
		{"kw": "lifelink", "title": "Veren Elämänlinkki", "fi": "+2 HP & Elämänlinkki (parantaa torniasi vahingolla)"},
		{"kw": "trample", "title": "Titaanien Jyrä", "fi": "+1 HP & Jyrä (ylijäämä osuu torniin)"},
		{"kw": "flying", "title": "Tuulen Siivet", "fi": "+1 HP & Lentävä (ohittaa maapuolustuksen)"}
	]
	var kw_pick: Dictionary = kws[rng.randi_range(0, kws.size() - 1)] if rng else kws[0]
	var kw_hp: int = 2 if str(kw_pick["kw"]) == "lifelink" else 1
	var kw_id: String = str(kw_pick["kw"])
	var kw_en: Dictionary = GameL10n.HERO_UPGRADE_EN.get(kw_id, {})
	var atk_en: Dictionary = GameL10n.HERO_UPGRADE_EN.get("atk2", {})
	var arm_en: Dictionary = GameL10n.HERO_UPGRADE_EN.get("arm1_hp3", {})
	return [
		{"id": "atk2", "title": "Teräksinen Isku", "en_title": str(atk_en.get("title", "Steel Strike")), "fi": "+2 pysyvä Attack & +1 HP valitulle sankarille", "en": str(atk_en.get("desc", "")), "atk": 2, "arm": 0, "hp": 1, "kw": ""},
		{"id": "arm1_hp3", "title": "Rautahaarniska", "en_title": str(arm_en.get("title", "Iron Armor")), "fi": "+1 Panssari & +3 HP valitulle sankarille", "en": str(arm_en.get("desc", "")), "atk": 0, "arm": 1, "hp": 3, "kw": ""},
		{"id": "kw_pick", "title": str(kw_pick["title"]), "en_title": str(kw_en.get("title", kw_pick["title"])), "fi": str(kw_pick["fi"]), "en": str(kw_en.get("desc", kw_pick["fi"])), "atk": 0, "arm": 0, "hp": kw_hp, "kw": kw_id}
	]
