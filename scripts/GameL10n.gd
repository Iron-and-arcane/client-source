extends RefCounted

const DIFF_LABELS := {
	"fi": {"easy": "Helppo", "normal": "Normaali", "hard": "Vaikea"},
	"en": {"easy": "Easy", "normal": "Normal", "hard": "Hard"}
}

const DIFF_INFO := {
	"fi": {
		"easy": "Helppo (Vapaa magia): Kaikki kortit ja loitsut käyvät mille tahansa kaistalle ilman värirajaa. Saman värin kaistabonus toimii silti. Botti pelaa rennosti eikä osta kaupasta.",
		"normal": "Normaali (Suositus): Tarvitset vähintään 1 elävän samanvärisen sankarin jollain kaistalla. Omalla kaistalla bonus (-1 mana / +1/+1). Botti tähtää fiksusti ja käy kaupassa.",
		"hard": "Vaikea (Tiukat kaistavärit): Kortti/loitsu vaatii samanvärisen elävän sankarin juuri kyseisellä kaistalla (ristikaistaloitsut yltävät muualle). Botti lukee taisteluennusteen ja ostaa esineitä."
	},
	"en": {
		"easy": "Easy (Free Magic): Play any card or spell on any lane without color limits. Matching-color lane bonus still applies. Casual AI without shop buys.",
		"normal": "Normal (Recommended): Requires at least 1 living matching-color hero on any lane. Same-lane bonus (-1 mana / +1/+1). Smart AI targeting and shop buys.",
		"hard": "Hard (Strict Lane Colors): Cards and spells require a living matching hero on that exact lane (cross-lane spells still reach elsewhere). AI reads combat preview and buys gear."
	}
}

const RELIC_EN := {
	"war_cry": {"name": "War Cry", "desc": "All your units have +1 Attack."},
	"iron_walls": {"name": "Iron Walls", "desc": "Your towers have +10 Max HP (50 HP base)."},
	"gold_chest": {"name": "Gold Chest", "desc": "Start each battle with +12 extra gold for shop."},
	"quick_magic": {"name": "Quick Magic", "desc": "Your first spell each round costs -1 mana (min 1)."},
	"swift_boots": {"name": "Swift Boots", "desc": "Your slain heroes return from Fountain in 1 round."},
	"vampire_fangs": {"name": "Vampire Fangs", "desc": "All your heroes gain Lifelink."},
	"wind_wings": {"name": "Wind Wings", "desc": "Your first deployed hero gains Flying."},
	"trample_claws": {"name": "Trample Claws", "desc": "All your Creeps gain Trample."},
	"master_forge": {"name": "Master Forge", "desc": "All your heroes start with +1 permanent Armor."},
	"time_crystal": {"name": "Time Crystal", "desc": "Draw +2 extra cards at the start of each battle."},
	"tower_cannon": {"name": "Tower Cannon", "desc": "On Round 1, deals 5 damage to enemy middle tower."}
}

const KEYWORD_LABELS := {
	"fi": {
		"divineShield": "Kilpi",
		"firstStrike": "Ensi-isku",
		"deathtouch": "Kuolettava",
		"flying": "Lentävä",
		"lifelink": "Elämänlinkki",
		"trample": "Jyrä",
		"pierce": "Läpäisy"
	},
	"en": {
		"divineShield": "Divine Shield",
		"firstStrike": "First Strike",
		"deathtouch": "Deathtouch",
		"flying": "Flying",
		"lifelink": "Lifelink",
		"trample": "Trample",
		"pierce": "Pierce"
	}
}

const HERO_UPGRADE_EN := {
	"atk2": {"title": "Steel Strike", "desc": "+2 permanent Attack & +1 HP to selected hero"},
	"arm1_hp3": {"title": "Iron Armor", "desc": "+1 Armor & +3 HP to selected hero"},
	"divineShield": {"title": "Divine Shield", "desc": "+1 HP & Divine Shield (blocks the first hit)"},
	"firstStrike": {"title": "Master First Strike", "desc": "+1 HP & First Strike (strikes first in combat)"},
	"lifelink": {"title": "Blood Lifelink", "desc": "+2 HP & Lifelink (heals your tower on damage)"},
	"trample": {"title": "Titan Trample", "desc": "+1 HP & Trample (excess damage hits tower)"},
	"flying": {"title": "Wind Wings", "desc": "+1 HP & Flying (bypasses ground blockers)"}
}

const TREASURE_EN := {
	"Aarteen Sauva": {"name": "Wand of Treasures", "desc": "Treasure: Deal 6 piercing damage to all enemies in lane."},
	"Jumalten Kutsu": {"name": "Call of the Gods", "desc": "Treasure: Summon 2× Loyal Aid (4/1/5 Trample & Shield)."},
	"Aikavääristymä": {"name": "Time Warp", "desc": "Treasure: Draw 3 cards & +2 mana this round."},
	"Kultainen Siunaus": {"name": "Golden Blessing", "desc": "Treasure: Allies in lane gain +3 ATK, +3 HP & Divine Shield."},
	"Muinaissydän": {"name": "Ancient Heart", "desc": "Treasure: Heal lane tower +10 HP & heal heroes +6."},
	"Uskollinen Apuri": {"name": "Loyal Aid", "desc": "Treasure · Trample & Divine Shield."}
}

const SHOP_ITEM_EN := {
	"Short Sword": "+2 Attack",
	"Traveler's Cloak": "+4 Health",
	"Leather Armor": "+1 Armor",
	"Healing Salve": "Consume: Heal hero +6 HP & cleanse debuffs",
	"Potion of Knowledge": "Consume: +2 Max HP & draw 1 card",
	"Demagicking Maul": "+2 Attack & destroy 1 enemy lane improvement",
	"Stonehall Pike": "+2 Attack · gains +1 ATK after each combat",
	"Stonehall Cloak": "+4 Health · gains +2 HP after each combat",
	"Stonehall Plate": "+1 Armor · gains +1 ARM after each combat",
	"Barbed Mail": "+1 Armor & +2 Retaliate",
	"Broadsword": "+4 Attack",
	"Chainmail": "+2 Armor",
	"Fur-lined Mantle": "+8 Health",
	"Blade of the Vigil": "+2 Attack & +2 Cleave",
	"Jasper Daggers": "+2 Attack & Pierce (ignores enemy armor)",
	"Poaching Knife": "+2 Attack · +2g per enemy slain in lane",
	"Red Mist Maul": "+3 Attack & +4 Siege (tower damage)",
	"Rumusque Vestments": "+1 Armor, +3 Health & heal allies in lane +3 HP",
	"Claymore": "+8 Attack",
	"Platemail": "+4 Armor",
	"Hero's Cape": "+16 Health",
	"Ring of Tarrasque": "+4 Health & +5 Regeneration per round",
	"Vesture of the Tyrant": "+3 Armor, Rapid Deploy (1 rd) & +3 Tower Armor",
	"Apotheosis Blade": "+8 Attack, +4 Siege & Deathtouch"
}

const SPELL_EN := {
	"Annihilation": "Condemn all units in this lane",
	"Arcane Assault": "3 damage to tower + draw 1",
	"Arcane Censure": "Drain 1 mana from enemy, +1 to you",
	"At Any Cost": "6 damage to all units in lane",
	"Avernus' Blessing": "+3 permanent Attack",
	"Battlefield Control": "+2 ATK & First Strike this round",
	"Bellow": "Move a Creep to another lane",
	"Better Late Than Never": "Summon a Melee Creep",
	"Bolt of Damocles": "16 damage to enemy tower",
	"Buying Time": "Drain 2 mana from enemy & draw 1",
	"Caught Unprepared": "Stun an enemy hero",
	"Cleansing Rite": "Cleanse, heal +5 & +1 Armor",
	"Clear The Deck": "Your heroes in lane gain +4 Cleave this round",
	"Collateral Damage": "+3 Siege to an ally hero",
	"Combat Training": "+3 ATK & First Strike",
	"Coordinated Assault": "+2 ATK & +2 HP to an ally hero",
	"Corrosive Mist": "Reduce armor of lane units by -2",
	"Crippling Blow": "-3 permanent Attack to an enemy hero",
	"Cunning Plan": "+1 ATK this round & draw 1 card",
	"Curse of Atrophy": "Enemy heroes in lane get -2 ATK",
	"Defensive Bloom": "Summon 2 Walls (0/2/6)",
	"Defensive Stance": "+3 Armor & +2 HP this round",
	"Diabolic Revelation": "Draw 2 cards, deal 1 dmg to allies",
	"Dimensional Portal": "Summon 3 Melee Creeps",
	"Dirty Deeds": "3 tower damage (+3 per enemy improvement)",
	"Divine Intervention": "Make allies in lane immune this round",
	"Divine Purpose": "Immune this round, +2 ARM & +4 HP",
	"Enough Magic!": "Proceed immediately to Combat phase",
	"Fight Through the Pain": "+2 ARM & +2 HP this round",
	"Fog of War": "50% chance to disarm enemies in lane",
	"Foresight": "Draw 2 cards",
	"Friendly Fire": "5 damage to enemy & its neighbors",
	"Gank": "Ally hero & enemy fight (cross-lane)",
	"Grazing Shot": "3 damage to any unit (cross-lane)",
	"Heroic Resolve": "+1 ATK & +4 HP to an ally hero",
	"Hip Fire": "4 damage to an enemy unit",
	"Intimidation": "Move an enemy to another lane",
	"Juke": "Heal +2 HP & +2 ATK this round",
	"Lightning Strike": "6 damage to enemy tower",
	"Lodestone Demolition": "Tower dmg = total enemy armor",
	"Lost in Time": "Drain 4 mana & stun strongest enemy",
	"Murder Plot": "+8 ATK this round",
	"New Orders": "+2 ATK this round",
	"Payday": "Double your gold",
	"Pick Off": "5 damage to any unit (cross-lane)",
	"Pick a Fight": "+2 ATK & +2 HP this round",
	"Poised to Strike": "+4 ATK this round",
	"Raze": "Condemn all enemy improvements in lane",
	"Relentless Pursuit": "2 damage to an enemy in any lane",
	"Remote Detonation": "5 damage opposite empty slot",
	"Restoration Effort": "Heal tower +10 HP",
	"Rising Anger": "+2 ATK & +1 Armor to an ally hero",
	"Rolling Storm": "2 damage to enemy towers in all lanes",
	"Self Sabotage": "6 damage to a random enemy tower",
	"Slay": "Condemn an enemy Creep",
	"Spot Weakness": "+3 ATK, First Strike & draw 1",
	"Spring the Trap": "Summon 2 Centaur Hunters (4/0/8)",
	"Stars Align": "+3 mana this round",
	"Steal Strength": "Enemy -4 ATK & ally +4 ATK",
	"Strafing Run": "2 damage to enemy Creeps in lane",
	"Sucker Punch": "3 damage & stun enemy",
	"The Cover of Night": "+4 ATK & +5 Siege to an ally hero",
	"Thunderstorm": "4 damage to enemies in lane",
	"Time of Triumph": "All ally heroes +4 ATK/ARM/HP/Cleave/Retaliate",
	"Tower Barrage": "2 damage to enemies in lane",
	"Tresdin's Standards": "+2 ATK & +2 ARM to an ally hero",
	"Ventriloquy": "+2 ARM & +2 Retaliate this round",
	"Whispers of Madness": "2 damage & stun enemy",
	"Wrath of Gold": "Spend gold: 3 dmg / 5g to enemies",
	# 47 Signature Spells
	"Blood Rage": "+4 ATK this round & heal +4",
	"Track": "+10 bounty gold on kill",
	"No Accident": "4 damage to a unit",
	"Chain Frost": "3 damage bouncing 5× to neighbors",
	"Mana Drain": "Drain 2 mana from enemy, +2 to you",
	"Heartstopper Aura": "3 piercing dmg to hero's enemy neighbors",
	"Coup de Grace": "Condemn an enemy hero",
	"Assassinate": "10 piercing dmg to any unit (cross-lane)",
	"Forward Charge": "Allies in lane +2 ATK & +2 Siege",
	"Ball Lightning": "3 piercing dmg & +3 ATK to ally hero",
	"Winter's Curse": "Disarm & enemy neighbors strike target",
	"Frostbite": "3 damage + Disarm",
	"Echo Slam": "Damage each enemy equal to enemy count",
	"Compel": "+3 ATK this round & draw 1",
	"Prey on the Weak": "Summon Hound of War per damaged unit",
	"Eclipse": "3 piercing dmg to random enemies × charges",
	"Divided We Stand": "Summon an extra Meepo hero",
	"...And One For Me": "Draw 1 & hero gains +1 ARM / +2 HP",
	"Astral Imprisionment": "Stun enemy or protect ally (+4 HP)",
	"Call the Reserves": "Summon 2 Melee Creeps",
	"Mystic Flare": "12 damage split across target & neighbors",
	"Sow Venom": "Summon 2 Plague Wards (Deathtouch)",
	"Thundergod's Wrath": "4 piercing dmg to all enemy heroes",
	"Aphotic Shield": "Cleanse, heal +4, +2 ARM & Retaliate",
	"Hand of God": "Fully heal allies in lane & make immune",
	"Ion Shell": "+3 permanent Retaliate",
	"Gust": "Stun & disarm enemy heroes in lane",
	"Soul of Spring": "Heal +4 & +2 HP to allies in lane",
	"Defend the Weak": "+2 permanent Armor & +2 HP",
	"Rumusque Blessing": "Allies in lane +3 HP & +2 ATK this round",
	"Empower": "+3 ATK & +3 Cleave",
	"Allseeing One's Favor": "+4 HP, +1 ARM & +2 Regeneration",
	"Act of Defiance": "Stun & disarm an enemy",
	"Iron Branch Protection": "+3 ARM & +2 HP to any lane",
	"Viper Strike": "3 piercing dmg + 2 poison / round",
	"Berserker's Call": "Hero strikes all its enemy neighbors",
	"Primal Roar": "4 damage & stun enemy",
	"Viscous Nasal Goo": "-3 Armor to an enemy",
	"Double Edge": "+8 ATK & -4 ARM this round",
	"Fighting Instinct": "+2 permanent ATK & +1 Armor",
	"Duel": "Ally hero & enemy fight immediately",
	"Rend Armor": "Remove all armor & deal 2 damage",
	"Smash Their Defenses!": "4 damage to tower & draw 1",
	"God's Strength": "+5 permanent ATK to an ally hero",
	"Kraken Shell": "+1 Armor & +2 HP",
	"Whirling Death": "3 dmg & -2 ATK to enemy neighbors",
	"Enrage": "+4 ATK & +4 ARM this round",
	# Treasures
	"Aarteen Sauva": "Treasure: 6 piercing dmg to all enemies in lane",
	"Jumalten Kutsu": "Treasure: Summon 2× Loyal Aid (4/1/5 Shield)",
	"Aikavääristymä": "Treasure: Draw 3 cards & +2 mana",
	"Kultainen Siunaus": "Treasure: Allies in lane +3/+3 & Divine Shield",
	"Muinaissydän": "Treasure: Tower +10 HP & heal heroes +6"
}

const IMPROVEMENT_EN := {
	"Assault Ladders": "Allies deal +2 extra damage to tower",
	"Assured Destruction": "Heroes in lane gain +4 Siege",
	"Bitter Enemies": "After 2 rounds, deals 6 dmg to both towers",
	"Escape Route": "Heals most injured ally hero +3 HP / round",
	"Iron Fog Goldmine": "+3 gold after combat",
	"Keenfolk Turret": "2 piercing dmg to random enemy before action",
	"Path of the Cunning": "After Black card, +1 Siege to random ally",
	"Revtel Investments": "Earns interest (+8g every 2nd round)",
	"Steam Cannon": "4 piercing dmg to strongest enemy before action",
	"The Oath": "Allies +4 ATK (requires Black hero in lane)",
	"The Tyler Estate": "Both players lose 2 mana / round",
	"Trebuchets": "2 piercing dmg to enemy tower each round",
	"Unsupervised Artillery": "4 piercing dmg to tower if unopposed",
	"Aghanim's Sanctum": "+2 mana in lane at round start",
	"Barracks": "Summons an extra Melee Creep each round",
	"Conflagration": "2 damage to all enemies in lane / round",
	"Fractured Timeline": "Drains 1 enemy mana at round start",
	"Glyph of Confusion": "50% chance to stun entering enemy units",
	"Howling Mind": "Both players draw +1 extra card each round",
	"Ignite": "1 piercing dmg to all enemies in lane / round",
	"Messenger Rookery": "Gives strongest ally +2 ATK this round",
	"Path of the Wise": "After Blue card, 1 piercing dmg to an enemy",
	"Watchtower": "Draw +1 card when enemy plays an improvement",
	"Altar of the Mad Moon": "Melee Creeps heal +2 HP each round",
	"Cheating Death": "50% chance to survive at 1 HP (needs Green hero)",
	"Homefield Advantage": "Disarms 1 random enemy for the round",
	"Mist of Avernus": "Allies in lane gain +1 permanent ATK / round",
	"Path of the Dreamer": "After Green card, heal your tower +3 HP",
	"Selemene's Favor": "+2 mana at round start",
	"Unearthed Secrets": "Draw +1 card after combat if your tower took dmg",
	"Verdant Refuge": "Allies in lane gain +1 Armor",
	"Burning Oil": "Your tower deals +2 retaliation damage",
	"Grand Melee": "Heroes gain +2 Cleave (requires Red hero)",
	"Nether Ward": "After enemy spell, 3 dmg to enemy tower",
	"Path of the Bold": "After Red card, +1 ATK to random ally",
	"Steel Reinforcement": "Reduces incoming tower dmg by -1 per hit",
	"Temple of War": "Equipped heroes gain +2 ATK & +1 ARM",
	"The Omexe Arena": "Draw +1 card whenever a hero dies in lane"
}

const HERO_PASSIVE_EN := {
	"Bloodseeker": "Lifelink · Heals to full HP after slaying blocking unit.",
	"Bounty Hunter": "First Strike · 50% chance for +4 ATK at round start.",
	"Debbi the Cunning": "Dagger · +2 damage when striking a hero or tower.",
	"Lich": "Sacrifice · Draws +1 card when deployed.",
	"Lion": "Mana Drain · +1 Mana & 3 piercing dmg opposite on deploy.",
	"Necrophos": "Lifelink · Gains +2 HP & heals +2 when enemy neighbor dies.",
	"Phantom Assassin": "First Strike · +4 damage when striking a hero.",
	"Sniper": "Headshot · Deals 4 damage to an enemy on deploy.",
	"Sorla Khan": "Warmonger · +4 damage when attacking a tower.",
	"Storm Spirit": "Flying · Gains +2 ATK this round per Black card played.",
	"Winter Wyvern": "Flying · Gains +2 ATK if an adjacent slot is empty.",
	"Crystal Maiden": "Arcane Aura · Restores +2 mana whenever you cast a spell.",
	"Earthshaker": "Fissure · Stuns opposing enemies on deploy.",
	"J'Muy the Wise": "Elder Wisdom · Draws +1 card on deploy.",
	"Kanna": "Bringer of Conquest · Summons an extra Melee Creep each round.",
	"Luna": "Flying · 1 piercing dmg at round start & charges Eclipse.",
	"Meepo": "United We Stand · +2 ATK for each other allied Meepo.",
	"Ogre Magi": "Multicast · 25% chance to copy a played Blue spell to hand.",
	"Outworld Devourer": "Flying · 50% chance for +2 mana from Blue cards.",
	"Prellex": "Bringer of the Faithful · Summons a Melee Creep on deploy.",
	"Skywrath Mage": "Concussive Shot · Gives opposing unit -2 Armor on deploy.",
	"Venomancer": "Deathtouch · Summons a Plague Ward (Deathtouch) on deploy.",
	"Zeus": "Static Field · After a Blue spell, 1 piercing dmg to enemy neighbors.",
	"Abaddon": "Lifelink · Heals +4 HP at round start if HP ≤ 4.",
	"Chen": "Holy Persuasion · Summons a Satyr Duelist (3/0/5) on deploy.",
	"Dark Seer": "Surge · +2 ATK to a random ally at round start.",
	"Drow Ranger": "Precision Aura · Other allied units in all lanes have +1 ATK.",
	"Enchantress": "Nature's Attendants · Heals self & neighbors +2 HP each round.",
	"Fahrvhan the Dreamer": "Pack Leadership · Allied neighbors have +1 Armor.",
	"Lycan": "Feral Impulse · Other allies in lane have +2 ATK.",
	"Magnus": "Empower · +2 Cleave & +1 Armor on deploy.",
	"Omniknight": "Purification · Heals most injured ally in lane +3 HP / round.",
	"Rix": "Relentless Rebel · Rapid Deployment: returns next round after death.",
	"Treant Protector": "Branch of Iron · Allied neighbors have +2 Armor.",
	"Viper": "Deathtouch · Units hitting Viper permanently lose 1 ATK.",
	"Axe": "Trample · Strong base stats (7/2/11) & excess damage hits tower.",
	"Beastmaster": "Call of the Wild · Summons a Loyal Beast (3/1/3) on deploy.",
	"Bristleback": "Trample · Gains +2 Armor after killing an opposing hero.",
	"Centaur Warrunner": "Retaliate 2 · Deals 2 damage back to attackers.",
	"Keefe the Bold": "Frontline · Retaliate 1 & +1 ATK in center slots (2–4).",
	"Legion Commander": "Moment of Courage · Retaliate 2.",
	"Mazzie": "Iron Armor · Starts with 3 Armor & Retaliate 1.",
	"Pugna": "Nether Blast · Deals 2 damage to enemy tower at round start.",
	"Sven": "Great Cleave · Cleave 3 (also damages adjacent enemies).",
	"Tidehunter": "Ravage · Stuns enemy neighbors for the round on deploy.",
	"Timbersaw": "Reactive Armor · Gains +1 Armor while facing an enemy.",
	"Ursa": "Fury Swipes · Units hit by Ursa permanently lose 1 Armor."
}

static func spell_desc(lang: String, card_name: String, fi_fallback: String) -> String:
	if lang == "en" and SPELL_EN.has(card_name):
		return str(SPELL_EN[card_name])
	return fi_fallback

static func improvement_desc(lang: String, card_name: String, fi_fallback: String) -> String:
	if lang == "en" and IMPROVEMENT_EN.has(card_name):
		return str(IMPROVEMENT_EN[card_name])
	return fi_fallback

static func hero_passive_desc(lang: String, hero_name: String, fi_fallback: String) -> String:
	if lang == "en" and HERO_PASSIVE_EN.has(hero_name):
		return str(HERO_PASSIVE_EN[hero_name])
	return fi_fallback

static func shop_item_desc(lang: String, item_name: String, fi_fallback: String) -> String:
	if lang == "en" and SHOP_ITEM_EN.has(item_name):
		return str(SHOP_ITEM_EN[item_name])
	return fi_fallback

static func keyword_label(lang: String, kw: String) -> String:
	var tbl: Dictionary = KEYWORD_LABELS.get(lang, KEYWORD_LABELS["fi"])
	return str(tbl.get(kw, kw))

static func hero_level_bonus(lang: String, lvl: int) -> String:
	var perks: Array[String] = []
	if lvl >= 2: perks.append("+1 HP")
	if lvl >= 3: perks.append("+3g start" if lang == "en" else "+3g alkuun")
	if lvl >= 4: perks.append("+1 ATK")
	if lvl >= 5: perks.append("+1 ARM")
	if not perks.is_empty():
		return ", ".join(perks)
	return "Base (Lv.2: +1 HP)" if lang == "en" else "Perustaso (Lv.2: +1 HP)"

static func relic_name(lang: String, rid: String, fi_fallback: String) -> String:
	if lang == "en" and RELIC_EN.has(rid):
		return str((RELIC_EN[rid] as Dictionary).get("name", fi_fallback))
	return fi_fallback

static func relic_desc(lang: String, rid: String, fi_fallback: String) -> String:
	if lang == "en" and RELIC_EN.has(rid):
		return str((RELIC_EN[rid] as Dictionary).get("desc", fi_fallback))
	return fi_fallback

static func treasure_name(lang: String, t_name: String) -> String:
	if lang == "en" and TREASURE_EN.has(t_name):
		return str((TREASURE_EN[t_name] as Dictionary).get("name", t_name))
	return t_name

static func treasure_desc(lang: String, t_name: String, fi_fallback: String) -> String:
	if lang == "en" and TREASURE_EN.has(t_name):
		return str((TREASURE_EN[t_name] as Dictionary).get("desc", fi_fallback))
	return fi_fallback

static func pick(lang: String, fi_txt: String, en_txt: String) -> String:
	return en_txt if lang == "en" else fi_txt

static func diff_label(lang: String, diff: String) -> String:
	var tbl: Dictionary = DIFF_LABELS.get(lang, DIFF_LABELS["fi"])
	return str(tbl.get(diff, tbl.get("normal", "Normal")))

static func diff_desc(lang: String, diff: String) -> String:
	var tbl: Dictionary = DIFF_INFO.get(lang, DIFF_INFO["fi"])
	return str(tbl.get(diff, tbl.get("normal", "")))

static func help_bbcode_en() -> String:
	var txt := ""
	txt += "[b][color=#F5D58A]1. MATCH OBJECTIVE[/color][/b]\n"
	txt += "There are three parallel lanes ([b]L1, L2, L3[/b]). Each lane has a defending Tower ([b]40 HP[/b]). When a Tower falls, an [b]Ancient (80 HP)[/b] rises in its place.\n"
	txt += "• Win the match by destroying [b]2 Towers[/b] or [b]1 Ancient[/b].\n\n"
	txt += "[b][color=#F5D58A]2. ROUND FLOW & HERO DEPLOYMENT (3 → 1 → 1)[/color][/b]\n"
	txt += "• [b]Hero Deployment (L1–L3):[/b] On Round 1 you choose [b]3[/b] of your 5 heroes into center slots. On Round 2 pick 1 from reserve, and on Round 3 the 5th hero deploys.\n"
	txt += "• [b]Abilities & Signature Spells:[/b] Each of the 47 heroes has a unique ability and [b]signature spell[/b] (2 copies in deck per hero = 10/40 cards).\n"
	txt += "• [b]Round Start:[/b] Max Mana grows +1 (up to 10), both sides draw 2 cards, and a free Melee Creep spawns on every lane.\n"
	txt += "• [b]Action Phase:[/b] Players alternate playing Creeps, Spells, and Improvements. Two consecutive passes start Combat.\n"
	txt += "• [b]Combat & Shop:[/b] Lanes resolve L1 → L2 → L3. Afterwards spend gold on hero gear or skip shop (+5 gold).\n\n"
	txt += "[b][color=#F5D58A]3. DIFFICULTIES & COLOR RULES[/color][/b]\n"
	txt += "• [color=#6FD47E][b]Easy (Free Magic):[/b][/color] Play any colored card on any lane without color limits. Lane synergy bonus still works.\n"
	txt += "• [color=#6EB5FF][b]Normal (Recommended):[/b][/color] Requires at least [b]1 living hero of that color on any lane[/b]. Matching lane grants synergy (-1 mana / +1/+1).\n"
	txt += "• [color=#F2746B][b]Hard (Strict Colors):[/b][/color] Classic rule: requires a living matching-color hero [b]on that exact lane[/b] (cross-lane spells still reach elsewhere).\n\n"
	txt += "[b][color=#F5D58A]4. KEYWORDS[/color][/b]\n"
	txt += "• [b]Keywords:[/b] [b]First Strike[/b] strikes first; [b]Deathtouch[/b] kills on any damage; [b]Flying[/b] bypasses non-flyers straight to tower; [b]Lifelink[/b] heals tower; [b]Trample[/b] carries excess damage to tower; [b]Divine Shield[/b] blocks 1st hit.\n\n"
	txt += "[b][color=#F5D58A]5. ADVENTURES, DAILY CHALLENGE & PVP[/color][/b]\n"
	txt += "• Play [b]Adventure (5 or 10 battles)[/b] with Bob's Tavern, Relic Altars, Forges & Bosses to unlock heroes and Relics.\n"
	txt += "• Compete in the [b]Daily Challenge[/b] (same daily team, deck & score leaderboard for everyone) or [b]Quickmatch PvP[/b]!"
	return txt
