extends RefCounted
class_name MetaProgress

const DEFAULT_SAVE_PATH := "user://artifact_progress.json"
const BETA_UNLOCK_ALL_HEROES: bool = true

const STARTER_HEROES: Array[String] = [
	"Axe", "Keefe the Bold",
	"Drow Ranger", "Fahrvhan the Dreamer",
	"Crystal Maiden", "Prellex",
	"Debbi the Cunning", "Bounty Hunter"
]

const STARTER_GENERAL_CARDS: Array[String] = [
	# Creeps (solid starter core across all 4 colors)
	"Bronze Legionnaire", "Ogre Conscript", "Smeevil Armsmaster", "Hellbear Crippler", "Keenfolk Golem",
	"Prowler Vanguard", "Satyr Duelist", "Savage Wolf", "Selfish Cleric", "Smeevil Blacksmith", "Roseleaf Druid",
	"Relentless Zombie", "Satyr Magician", "Troll Soothsayer",
	"Oglodi Catapult", "Oglodi Vandal", "Untested Grunt", "Zombie", "Assassin's Apprentice", "Tyler Estate Censor",
	# Spells
	"Combat Training", "Poised to Strike", "Fight Through the Pain", "Sucker Punch", "Rising Anger",
	"Avernus' Blessing", "Defensive Stance", "Restoration Effort", "Juke", "Stars Align",
	"Arcane Assault", "Foresight", "Lightning Strike", "Tower Barrage", "Better Late Than Never", "Strafing Run",
	"Grazing Shot", "Pick Off", "Slay", "Hip Fire", "Relentless Pursuit",
	# Improvements
	"Path of the Bold", "Burning Oil",
	"Path of the Dreamer", "Mist of Avernus",
	"Path of the Wise", "Ignite",
	"Path of the Cunning", "Trebuchets"
]

const STARTER_RELICS: Array[String] = [
	"war_cry", "iron_walls", "gold_chest", "quick_magic", "swift_boots"
]

const RELICS := {
	"war_cry": {"name": "Sotakutsu", "color": "Red", "fi": "Kaikilla omilla yksiköilläsi on +1 Attack."},
	"iron_walls": {"name": "Rautamuurit", "color": "Green", "fi": "Omilla torneillasi on +10 Max HP (50 HP peruspelissä)."},
	"gold_chest": {"name": "Kultakirstu", "color": "Yellow", "fi": "Aloitat jokaisen taistelun +12 lisäkullalla kauppaa varten."},
	"quick_magic": {"name": "Kiireinen Taika", "color": "Blue", "fi": "Ensimmäinen loitsusi joka kierros maksaa -1 manaa (väh. 1)."},
	"swift_boots": {"name": "Nopeat Saappaat", "color": "Black", "fi": "Kuolleet sankarisi palaavat Fountainista 1 kierroksessa."},
	"vampire_fangs": {"name": "Vampyyrihampaat", "color": "Black", "fi": "Kaikki omat sankarisi saavat Elämänlinkin (Lifelink)."},
	"wind_wings": {"name": "Tuulensiivet", "color": "Blue", "fi": "Ensimmäinen taisteluun sijoitettu sankarisi saa Lentävän."},
	"trample_claws": {"name": "Tuhokynnet", "color": "Green", "fi": "Kaikki omat Creepisi saavat Jyrän (Trample)."},
	"master_forge": {"name": "Mestaritakomo", "color": "Red", "fi": "Kaikki omat sankarit aloittavat +1 pysyvällä Panssarilla."},
	"time_crystal": {"name": "Ajan Kristalli", "color": "Blue", "fi": "Nostat joka taistelun alussa +2 lisäkorttia käteen."},
	"tower_cannon": {"name": "Tornitykki", "color": "Black", "fi": "Kierroksella 1 ampuu 5 vahinkoa vihollisen keskitorniin."}
}

const XP_LEVELS := [0, 30, 80, 160, 280]

var save_path: String = DEFAULT_SAVE_PATH
var unlocked_heroes: Array[String] = []
var unlocked_cards: Array[String] = []
var unlocked_relics: Array[String] = []
var hero_xp: Dictionary = {}
var runs_completed: int = 0
var battles_won: int = 0
var progress_to_hero: int = 0
var active_run: Dictionary = {}
var saved_decks: Array = []
var active_deck_slot: int = -1
var tutorial_done: bool = false
var completed_puzzles: Array[String] = []
var updated_ts: int = 0
var on_saved_callback: Callable = Callable()

func _init(custom_path: String = "") -> void:
	if not custom_path.is_empty():
		save_path = custom_path
	_reset_defaults()
	load_from_disk()

func _reset_defaults() -> void:
	unlocked_heroes = STARTER_HEROES.duplicate()
	unlocked_cards = STARTER_GENERAL_CARDS.duplicate()
	unlocked_relics = STARTER_RELICS.duplicate()
	hero_xp = {}
	runs_completed = 0
	battles_won = 0
	progress_to_hero = 0
	active_run = {}
	saved_decks = [
		{"name": "Oma Pakka 1", "cards": []},
		{"name": "Oma Pakka 2", "cards": []},
		{"name": "Oma Pakka 3", "cards": []}
	]
	active_deck_slot = -1
	tutorial_done = false
	completed_puzzles.clear()
	updated_ts = 0

func to_save_dict() -> Dictionary:
	return {
		"version": 3,
		"unlockedHeroes": unlocked_heroes,
		"unlockedCards": unlocked_cards,
		"unlockedRelics": unlocked_relics,
		"heroXp": hero_xp,
		"runsCompleted": runs_completed,
		"battlesWon": battles_won,
		"progressToHero": progress_to_hero,
		"activeRun": active_run,
		"savedDecks": saved_decks,
		"activeDeckSlot": active_deck_slot,
		"tutorialDone": tutorial_done,
		"completedPuzzles": completed_puzzles,
		"updatedTs": updated_ts
	}

func save_to_disk(sync_cloud: bool = true) -> void:
	if updated_ts <= 0 or sync_cloud:
		updated_ts = int(Time.get_unix_time_from_system())
	var payload := to_save_dict()
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()
	if sync_cloud and on_saved_callback.is_valid():
		on_saved_callback.call()

func load_from_disk() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return
	apply_save_dict(parsed)

func should_accept_cloud(cloud: Dictionary) -> bool:
	if cloud.is_empty():
		return false
	var c_ts: int = int(cloud.get("updatedTs", 0))
	var c_score: int = int(cloud.get("battlesWon", 0)) + int(cloud.get("runsCompleted", 0)) * 5 + (cloud.get("unlockedHeroes", []) as Array).size()
	var l_score: int = battles_won + runs_completed * 5 + unlocked_heroes.size()
	if updated_ts <= 0 and l_score <= STARTER_HEROES.size():
		return true
	if c_ts > updated_ts:
		return true
	if c_ts == updated_ts and c_score > l_score:
		return true
	return false

func apply_save_dict(d: Dictionary) -> void:
	unlocked_heroes.clear()
	for h in d.get("unlockedHeroes", STARTER_HEROES):
		var hn: String = str(h)
		if not unlocked_heroes.has(hn):
			unlocked_heroes.append(hn)
	for sh in STARTER_HEROES:
		if not unlocked_heroes.has(sh):
			unlocked_heroes.append(sh)

	unlocked_cards.clear()
	for c in d.get("unlockedCards", STARTER_GENERAL_CARDS):
		var cn: String = str(c)
		if not unlocked_cards.has(cn):
			unlocked_cards.append(cn)
	for sc in STARTER_GENERAL_CARDS:
		if not unlocked_cards.has(sc):
			unlocked_cards.append(sc)

	unlocked_relics.clear()
	for r in d.get("unlockedRelics", STARTER_RELICS):
		var rn: String = str(r)
		if RELICS.has(rn) and not unlocked_relics.has(rn):
			unlocked_relics.append(rn)
	for sr in STARTER_RELICS:
		if not unlocked_relics.has(sr):
			unlocked_relics.append(sr)

	var xp_in = d.get("heroXp", {})
	if xp_in is Dictionary:
		hero_xp = xp_in.duplicate(true)
	runs_completed = int(d.get("runsCompleted", 0))
	battles_won = int(d.get("battlesWon", 0))
	progress_to_hero = int(d.get("progressToHero", 0))
	var ar = d.get("activeRun", {})
	active_run = ar.duplicate(true) if ar is Dictionary else {}
	var sd = d.get("savedDecks", [])
	if sd is Array and sd.size() >= 3:
		saved_decks = sd.duplicate(true)
	active_deck_slot = int(d.get("activeDeckSlot", -1))
	tutorial_done = bool(d.get("tutorialDone", false))
	completed_puzzles.clear()
	for pid in d.get("completedPuzzles", []):
		var ps: String = str(pid)
		if not ps.is_empty() and not completed_puzzles.has(ps):
			completed_puzzles.append(ps)
	updated_ts = int(d.get("updatedTs", 0))

func get_saved_deck_cards(slot_idx: int) -> Array[String]:
	var out: Array[String] = []
	if slot_idx < 0 or slot_idx >= saved_decks.size():
		return out
	var sd: Dictionary = saved_decks[slot_idx]
	for cn in sd.get("cards", []):
		out.append(str(cn))
	return out

func set_saved_deck_cards(slot_idx: int, cards_list: Array[String]) -> void:
	while saved_decks.size() <= slot_idx:
		saved_decks.append({"name": "Oma Pakka %d" % (saved_decks.size() + 1), "cards": []})
	var sd: Dictionary = saved_decks[slot_idx]
	sd["cards"] = cards_list.duplicate()
	saved_decks[slot_idx] = sd
	save_to_disk()

func build_full_deck_for_heroes(engine: MatchEngine, heroes: Array[String], custom_non_sig: Array[String], rng: RandomNumberGenerator) -> Array[String]:
	var full: Array[String] = []
	for hn in heroes:
		var sig: String = engine.hero_signature_name(hn)
		if not sig.is_empty() and engine.cards_by_name.has(sig):
			full.append(sig)
			full.append(sig)
	for cn in custom_non_sig:
		if full.size() >= 40:
			break
		if engine.cards_by_name.has(cn):
			full.append(cn)
	if full.size() < 40:
		var filled := autofill_custom_cards(engine, heroes, custom_non_sig, rng)
		full.clear()
		for hn in heroes:
			var sig: String = engine.hero_signature_name(hn)
			if not sig.is_empty() and engine.cards_by_name.has(sig):
				full.append(sig)
				full.append(sig)
		for cn in filled:
			if full.size() >= 40:
				break
			full.append(cn)
	return full

func autofill_custom_cards(engine: MatchEngine, heroes: Array[String], existing_non_sig: Array[String], rng: RandomNumberGenerator) -> Array[String]:
	var out: Array[String] = []
	for cn in existing_non_sig:
		if out.size() < 30:
			out.append(cn)
	var hero_cols := {}
	for hn in heroes:
		var hc: Dictionary = engine.cards_by_name.get(hn, {})
		if hc.has("color"):
			hero_cols[str(hc["color"])] = true
	var pool: Array[String] = []
	for cn in unlocked_cards:
		if not engine.cards_by_name.has(cn):
			continue
		var c: Dictionary = engine.cards_by_name[cn]
		var col: String = str(c.get("color", "None"))
		if col == "None" or hero_cols.has(col):
			var ct: String = str(c.get("type", ""))
			if (ct == "Creep" and engine.is_creep_supported(c)) or (ct == "Spell" and MatchEngine.SPELL_EFFECTS.has(cn) and not engine.is_signature_spell(cn)) or (ct == "Improvement" and MatchEngine.IMPROVEMENT_EFFECTS.has(cn)):
				pool.append(cn)
	if pool.is_empty():
		pool.append("Bronze Legionnaire")
	var counts := {}
	for cn in out:
		counts[cn] = int(counts.get(cn, 0)) + 1
	var guard: int = 0
	while out.size() < 30 and guard < 400:
		guard += 1
		var cand: String = pool[rng.randi_range(0, pool.size() - 1)]
		var max_dup: int = 2 if guard < 250 else 3
		if int(counts.get(cand, 0)) < max_dup:
			out.append(cand)
			counts[cand] = int(counts.get(cand, 0)) + 1
	return out

func is_hero_unlocked(hero_name: String) -> bool:
	if BETA_UNLOCK_ALL_HEROES:
		return not hero_name.is_empty()
	return unlocked_heroes.has(hero_name)

func unlock_hero(hero_name: String) -> bool:
	if hero_name.is_empty() or unlocked_heroes.has(hero_name):
		return false
	unlocked_heroes.append(hero_name)
	save_to_disk()
	return true

func get_locked_heroes(all_heroes: Array[Dictionary]) -> Array[String]:
	if BETA_UNLOCK_ALL_HEROES:
		return []
	var locked: Array[String] = []
	for h in all_heroes:
		var hn: String = str(h.get("name", ""))
		if not hn.is_empty() and not unlocked_heroes.has(hn):
			locked.append(hn)
	return locked

func get_hero_xp(hero_name: String) -> int:
	return int(hero_xp.get(hero_name, 0))

func get_hero_level(hero_name: String) -> int:
	var xp: int = get_hero_xp(hero_name)
	var lvl: int = 1
	for i in range(1, XP_LEVELS.size()):
		if xp >= int(XP_LEVELS[i]):
			lvl = i + 1
	return lvl

func hero_level_bonus_fi(lvl: int) -> String:
	var perks: Array[String] = []
	if lvl >= 2: perks.append("+1 HP")
	if lvl >= 3: perks.append("+3g alkuun")
	if lvl >= 4: perks.append("+1 ATK")
	if lvl >= 5: perks.append("+1 ARM")
	return ", ".join(perks) if not perks.is_empty() else "Perustaso (Lv.2: +1 HP)"

func add_xp_for_team(hero_names: Array[String], amount: int) -> Array[String]:
	var leveled_up: Array[String] = []
	for hn in hero_names:
		var old_lvl: int = get_hero_level(hn)
		hero_xp[hn] = get_hero_xp(hn) + amount
		var new_lvl: int = get_hero_level(hn)
		if new_lvl > old_lvl:
			leveled_up.append("%s Lv.%d" % [hn, new_lvl])
	save_to_disk()
	return leveled_up

func unlock_random_cards(engine: MatchEngine, count: int, rng: RandomNumberGenerator) -> Array[String]:
	var candidates: Array[String] = []
	for nm in engine.cards_by_name.keys():
		if unlocked_cards.has(nm):
			continue
		var c: Dictionary = engine.cards_by_name[nm]
		var ct: String = str(c.get("type", ""))
		if ct == "Creep" and engine.is_creep_supported(c):
			candidates.append(nm)
		elif ct == "Spell" and MatchEngine.SPELL_EFFECTS.has(nm) and not engine.is_signature_spell(nm):
			candidates.append(nm)
		elif ct == "Improvement" and MatchEngine.IMPROVEMENT_EFFECTS.has(nm):
			candidates.append(nm)

	var newly: Array[String] = []
	for _i in range(count):
		if candidates.is_empty():
			break
		var idx: int = rng.randi_range(0, candidates.size() - 1)
		var picked: String = candidates[idx]
		candidates.remove_at(idx)
		unlocked_cards.append(picked)
		newly.append(picked)
	if not newly.is_empty():
		save_to_disk()
	return newly

func unlock_next_relic(rng: RandomNumberGenerator) -> String:
	var locked_r: Array[String] = []
	for rid in RELICS.keys():
		if not unlocked_relics.has(str(rid)):
			locked_r.append(str(rid))
	if locked_r.is_empty():
		return ""
	var chosen: String = locked_r[rng.randi_range(0, locked_r.size() - 1)]
	unlocked_relics.append(chosen)
	save_to_disk()
	return chosen

func all_hero_levels_map(hero_names: Array[String]) -> Dictionary:
	var out := {}
	for hn in hero_names:
		out[hn] = get_hero_level(hn)
	return out
