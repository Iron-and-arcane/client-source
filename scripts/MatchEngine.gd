extends RefCounted
class_name MatchEngine

const L10n := preload("res://scripts/GameL10n.gd")

# Hybrid Foundry + MTG rules engine:
# - Flexible color casting (any lane if matching hero is alive on board) + Lane Synergy (-1 mana / +1/+1)
# - MTG Keywords: First Strike, Deathtouch, Flying, Lifelink, Trample
# - Live Combat Preview ("Oracle Eye")

const TREASURE_CARDS := {
	"Aarteen Sauva": {"name": "Aarteen Sauva", "type": "Spell", "color": "None", "mana": 3, "isTreasure": true, "art": "annihilation.png", "fi": "Aarre: 6 läpäisevää vahinkoa kaikille kaistan vihollisille."},
	"Jumalten Kutsu": {"name": "Jumalten Kutsu", "type": "Spell", "color": "None", "mana": 4, "isTreasure": true, "art": "assault_ladders.png", "fi": "Aarre: Kutsuu 2× Uskollinen Apuri (4/1/5 Jyrä & Kilpi)."},
	"Aikavääristymä": {"name": "Aikavääristymä", "type": "Spell", "color": "None", "mana": 2, "isTreasure": true, "art": "aghanims_sanctum.png", "fi": "Aarre: Nosta 3 korttia & +2 manaa tälle kierrokselle."},
	"Kultainen Siunaus": {"name": "Kultainen Siunaus", "type": "Spell", "color": "None", "mana": 2, "isTreasure": true, "art": "apotheosis_blade.png", "fi": "Aarre: Kaistan omille +3 ATK, +3 HP & Jumalallinen Kilpi."},
	"Muinaissydän": {"name": "Muinaissydän", "type": "Spell", "color": "None", "mana": 1, "isTreasure": true, "art": "altar_of_the_mad_moon.png", "fi": "Aarre: Paranna kaistan tornia +10 HP & paranna sankarit +6."},
	"Uskollinen Apuri": {"name": "Uskollinen Apuri", "type": "Creep", "color": "None", "mana": 2, "attack": 4, "armor": 1, "health": 5, "isTreasure": true, "art": "barbed_mail.png", "text": "Aarre · Jyrä & Jumalallinen Kilpi."}
}

const SPELL_EFFECTS := {
	# General (non-signature) spells across colors
	"Annihilation": {"kind": "condemnAll", "crossLane": false, "cost": 6, "fi": "Tuhoa kaistan kaikki yksiköt"},
	"Arcane Assault": {"kind": "towerDraw", "amount": 3, "draw": 1, "cost": 2, "fi": "3 torniin + nosta 1"},
	"Arcane Censure": {"kind": "manaDrain", "amount": 1, "cost": 3, "fi": "Vie viholliselta 1 mana, sinulle +1"},
	"At Any Cost": {"kind": "damageAll", "amount": 6, "scope": "laneAll", "crossLane": false, "cost": 3, "fi": "6 vahinkoa kaikille kaistalla"},
	"Avernus' Blessing": {"kind": "buff", "target": "allyUnit", "attack": 3, "cost": 3, "fi": "+3 pysyvä ATK"},
	"Battlefield Control": {"kind": "buff", "target": "allyUnit", "tempAttack": 2, "grantFirstStrike": true, "cost": 1, "fi": "+2 ATK & Ensi-isku kierrokseksi"},
	"Bellow": {"kind": "moveRandomLane", "target": "anyCreep", "cost": 2, "fi": "Siirtää Creepin toiselle kaistalle"},
	"Better Late Than Never": {"kind": "summon", "unit": "Melee Creep", "count": 1, "cost": 2, "fi": "Kutsu Melee Creep"},
	"Bolt of Damocles": {"kind": "towerDamage", "amount": 16, "cost": 7, "fi": "16 vahinkoa torniin"},
	"Buying Time": {"kind": "lockHand", "amount": 2, "draw": 1, "cost": 3, "fi": "Vie viholliselta 2 manaa & nosta 1"},
	"Caught Unprepared": {"kind": "damage", "amount": 1, "target": "enemyHero", "stun": true, "cost": 4, "fi": "Tainnuta vihollissankari"},
	"Cleansing Rite": {"kind": "buff", "target": "allyUnit", "cleanse": true, "heal": 5, "armor": 1, "cost": 3, "fi": "Puhdista, paranna +5 & +1 ARM"},
	"Clear The Deck": {"kind": "buffAlliesLane", "heroesOnly": true, "cleaveTemp": 4, "cost": 4, "fi": "Omille sankareille +4 Halkaisu kierrokseksi"},
	"Collateral Damage": {"kind": "buff", "target": "allyHero", "siege": 3, "cost": 4, "fi": "+3 Siege sankarille"},
	"Combat Training": {"kind": "buff", "target": "allyHero", "attack": 3, "grantFirstStrike": true, "cost": 2, "fi": "+3 ATK & Ensi-isku"},
	"Coordinated Assault": {"kind": "buff", "target": "allyHero", "attack": 2, "health": 2, "cost": 4, "fi": "+2 ATK & +2 HP sankarille"},
	"Corrosive Mist": {"kind": "corrosiveMist", "cost": 5, "fi": "Heikentää kaistan yksiköiden panssaria -2"},
	"Crippling Blow": {"kind": "buff", "target": "enemyHero", "attack": -3, "cost": 3, "fi": "-3 pysyvä ATK vihollissankarille"},
	"Cunning Plan": {"kind": "drawBuff", "draw": 1, "target": "allyUnit", "tempAttack": 1, "cost": 2, "fi": "+1 ATK & nosta 1 kortti"},
	"Curse of Atrophy": {"kind": "debuffEnemiesLane", "amount": 2, "cost": 5, "fi": "Kaistan vihollissankareille -2 ATK"},
	"Defensive Bloom": {"kind": "summon", "unit": "Roseleaf Wall", "count": 2, "cost": 3, "fi": "Kutsu 2 muuria (0/2/6)"},
	"Defensive Stance": {"kind": "buff", "target": "allyUnit", "armor": 3, "health": 2, "temporary": true, "cost": 1, "fi": "+3 Panssari & +2 HP"},
	"Diabolic Revelation": {"kind": "drawDamageAllies", "draw": 2, "amount": 1, "cost": 1, "fi": "Nosta 2, 1 vah. omille"},
	"Dimensional Portal": {"kind": "summon", "unit": "Melee Creep", "count": 3, "cost": 4, "fi": "Kutsu 3 Melee Creepiä"},
	"Dirty Deeds": {"kind": "dirtyDeeds", "cost": 3, "fi": "3 tornivahinkoa (+3 / vihollisen parannus)"},
	"Divine Intervention": {"kind": "buffAlliesLane", "immune": true, "cost": 5, "fi": "Suojaa kaistan omat vahingolta kierrokseksi"},
	"Divine Purpose": {"kind": "buff", "target": "allyUnit", "immune": true, "armor": 2, "health": 4, "cost": 7, "fi": "Suojaa kierrokseksi +2 ARM / +4 HP"},
	"Enough Magic!": {"kind": "enoughMagic", "cost": 5, "fi": "Siirtyy heti taisteluvaiheeseen"},
	"Fight Through the Pain": {"kind": "buff", "target": "allyHero", "armor": 2, "health": 2, "temporary": true, "cost": 1, "fi": "+2 ARM & +2 HP kierrokseksi"},
	"Fog of War": {"kind": "fogOfWar", "cost": 4, "fi": "50 % mahd. aseistariisua kaistan viholliset"},
	"Foresight": {"kind": "draw", "count": 2, "cost": 3, "fi": "Nosta 2 korttia"},
	"Friendly Fire": {"kind": "friendlyFire", "target": "enemyUnit", "amount": 5, "cost": 5, "fi": "5 vah. viholliseen & naapuriin"},
	"Gank": {"kind": "duel", "target": "enemyUnit", "crossLane": true, "cost": 4, "fi": "Oma sankari & vihollinen taistelevat"},
	"Grazing Shot": {"kind": "damage", "amount": 3, "target": "anyUnit", "crossLane": true, "cost": 1, "fi": "3 vah. mihin vain"},
	"Heroic Resolve": {"kind": "buff", "target": "allyHero", "attack": 1, "health": 4, "cost": 2, "fi": "+1 ATK & +4 HP sankarille"},
	"Hip Fire": {"kind": "damage", "amount": 4, "target": "enemyUnit", "cost": 4, "fi": "4 vahinkoa viholliseen"},
	"Intimidation": {"kind": "moveRandomLane", "target": "enemyUnit", "cost": 4, "fi": "Siirtää vihollisen toiselle kaistalle"},
	"Juke": {"kind": "buff", "target": "allyUnit", "heal": 2, "tempAttack": 2, "temporary": true, "cost": 1, "fi": "Paranna +2 HP & +2 ATK kierrokseksi"},
	"Lightning Strike": {"kind": "towerDamage", "amount": 6, "cost": 2, "fi": "6 vahinkoa torniin"},
	"Lodestone Demolition": {"kind": "lodestone", "cost": 3, "fi": "Tornivahinko = vihollisten panssari"},
	"Lost in Time": {"kind": "lockHand", "amount": 4, "stunStrongest": true, "cost": 6, "fi": "Vie 4 manaa & tainnuta vahvin vihollinen"},
	"Murder Plot": {"kind": "buff", "target": "allyHero", "tempAttack": 8, "temporary": true, "cost": 4, "fi": "+8 ATK kierrokseksi"},
	"New Orders": {"kind": "buff", "target": "allyUnit", "tempAttack": 2, "temporary": true, "cost": 1, "fi": "+2 ATK tälle kierrokselle"},
	"Payday": {"kind": "gainGold", "doubleGold": true, "cost": 3, "fi": "Tuplaa kultasi"},
	"Pick Off": {"kind": "damage", "amount": 5, "target": "anyUnit", "crossLane": true, "cost": 3, "fi": "5 vah. mihin vain"},
	"Pick a Fight": {"kind": "buff", "target": "allyHero", "tempAttack": 2, "health": 2, "temporary": true, "cost": 2, "fi": "+2 ATK & +2 HP kierrokseksi"},
	"Poised to Strike": {"kind": "buff", "target": "allyHero", "tempAttack": 4, "temporary": true, "cost": 1, "fi": "+4 ATK kierrokseksi"},
	"Raze": {"kind": "raze", "cost": 5, "fi": "Tuhoaa kaikki vihollisen kaistaparannukset"},
	"Relentless Pursuit": {"kind": "damage", "amount": 2, "target": "enemyUnit", "crossLane": true, "cost": 1, "fi": "2 vahinkoa mihin kaistaan vain"},
	"Remote Detonation": {"kind": "remoteDetonation", "amount": 5, "cost": 5, "fi": "5 vah. tyhjää paikkaa vastapäätä"},
	"Restoration Effort": {"kind": "towerHeal", "amount": 10, "cost": 2, "fi": "Paranna tornia +10 HP"},
	"Rising Anger": {"kind": "buff", "target": "allyHero", "attack": 2, "armor": 1, "cost": 2, "fi": "+2 ATK & +1 ARM sankarille"},
	"Rolling Storm": {"kind": "rollingStorm", "amount": 2, "cost": 3, "fi": "2 vah. vihollistorneihin kaikilla kaistoilla"},
	"Self Sabotage": {"kind": "sabotage", "amount": 6, "cost": 4, "fi": "6 vah. satunnaiseen vihollistorniin"},
	"Slay": {"kind": "condemnTarget", "target": "enemyCreep", "cost": 3, "fi": "Tuhoa vihollisen Creep"},
	"Spot Weakness": {"kind": "drawBuff", "draw": 1, "target": "allyHero", "tempAttack": 3, "grantFirstStrike": true, "cost": 3, "fi": "+3 ATK, Ensi-isku & nosta 1"},
	"Spring the Trap": {"kind": "summon", "unit": "Centaur Hunter", "count": 2, "cost": 6, "fi": "Kutsu 2 Centaur Hunteria (4/0/8)"},
	"Stars Align": {"kind": "gainMana", "amount": 3, "cost": 1, "fi": "+3 manaa tälle kierrokselle"},
	"Steal Strength": {"kind": "stealStrength", "target": "enemyUnit", "amount": 4, "cost": 3, "fi": "Viholliselle -4 ATK & omalle +4 ATK"},
	"Strafing Run": {"kind": "damageAll", "amount": 2, "scope": "enemyCreeps", "cost": 1, "fi": "2 vah. kaistan vihollis-Creepeihin"},
	"Sucker Punch": {"kind": "damage", "amount": 3, "target": "enemyUnit", "stun": true, "cost": 3, "fi": "3 vah. & Tainnuta vihollinen"},
	"The Cover of Night": {"kind": "buff", "target": "allyHero", "attack": 4, "siege": 5, "cost": 6, "fi": "+4 ATK & +5 Siege sankarille"},
	"Thunderstorm": {"kind": "damageAll", "amount": 4, "scope": "enemies", "cost": 4, "fi": "4 vah. kaistan vihollisiin"},
	"Time of Triumph": {"kind": "timeOfTriumph", "cost": 8, "fi": "Kaikille omille sankareille +4 ATK/ARM/HP/Cleave/Retaliate"},
	"Tower Barrage": {"kind": "damageAll", "amount": 2, "scope": "enemies", "cost": 2, "fi": "2 vah. kaistan vihollisiin"},
	"Tresdin's Standards": {"kind": "buff", "target": "allyHero", "attack": 2, "armor": 2, "cost": 4, "fi": "+2 ATK & +2 ARM sankarille"},
	"Ventriloquy": {"kind": "buff", "target": "allyUnit", "armor": 2, "retaliateTemp": 2, "temporary": true, "cost": 1, "fi": "+2 ARM & Vastaisku 2 kierrokseksi"},
	"Whispers of Madness": {"kind": "damage", "amount": 2, "target": "enemyUnit", "stun": true, "cost": 2, "fi": "2 vah. & Tainnuta vihollinen"},
	"Wrath of Gold": {"kind": "wrathGold", "cost": 3, "fi": "Kuluttaa kultaa: 3 vah. / 5g vihollisiin"},

	# 47 Hero-Exclusive Signature Spells (only included when that Hero is drafted)
	"Blood Rage": {"kind": "buff", "target": "allyUnit", "tempAttack": 4, "heal": 4, "temporary": true, "cost": 3, "fi": "+4 ATK kierrokseksi & paranna +4"},
	"Track": {"kind": "track", "target": "enemyHero", "bounty": 10, "cost": 2, "fi": "+10 kultapalkkio taposta"},
	"No Accident": {"kind": "damage", "amount": 4, "target": "anyUnit", "cost": 2, "fi": "4 vahinkoa yksikköön"},
	"Chain Frost": {"kind": "chainFrost", "target": "enemyUnit", "amount": 3, "bounces": 4, "cost": 6, "fi": "3 vahinkoa × 5 kohteeseen & naapureihin"},
	"Mana Drain": {"kind": "manaDrain", "amount": 2, "cost": 2, "fi": "Vie viholliselta 2 manaa, sinulle +2"},
	"Heartstopper Aura": {"kind": "aoeNeighbors", "target": "allyHero", "amount": 3, "piercing": true, "cost": 4, "fi": "3 läpäisevää sankarin vihollisnaapureihin"},
	"Coup de Grace": {"kind": "condemnTarget", "target": "enemyHero", "cost": 6, "fi": "Tuhoa vihollissankari"},
	"Assassinate": {"kind": "damage", "amount": 10, "piercing": true, "target": "anyUnit", "crossLane": true, "cost": 5, "fi": "10 läpäisevää mihin vain"},
	"Forward Charge": {"kind": "buffAlliesLane", "tempAttack": 2, "siege": 2, "cost": 3, "fi": "Kaistan omille +2 ATK & +2 Siege"},
	"Ball Lightning": {"kind": "ballLightning", "target": "enemyUnit", "amount": 3, "crossLane": true, "cost": 3, "fi": "3 läpäisevää & omalle sankarille +3 ATK"},
	"Winter's Curse": {"kind": "wintersCurse", "target": "enemyUnit", "cost": 5, "fi": "Aseistariisuu + vihollisnaapurit lyövät kohdetta"},

	"Frostbite": {"kind": "damage", "amount": 3, "target": "anyUnit", "disarm": true, "cost": 2, "fi": "3 vah. + Aseistariisunta"},
	"Echo Slam": {"kind": "echoSlam", "cost": 6, "fi": "Vahingoittaa jokaista vihollista vihollisten määrällä"},
	"Compel": {"kind": "drawBuff", "draw": 1, "target": "allyUnit", "tempAttack": 3, "cost": 2, "fi": "Omalle +3 ATK kierrokseksi & nosta 1"},
	"Prey on the Weak": {"kind": "preyWeak", "cost": 4, "fi": "Kutsuu Hound of Warin jokaista haavoittunutta kohti"},
	"Eclipse": {"kind": "eclipse", "cost": 5, "fi": "3 läpäisevää satunnaisiin vihollisiin × lataukset"},
	"Divided We Stand": {"kind": "summon", "unit": "Meepo", "count": 1, "cost": 4, "fi": "Kutsuu lisä-Meeposankarin"},
	"...And One For Me": {"kind": "drawBuff", "draw": 1, "target": "allyHero", "armor": 1, "health": 2, "cost": 3, "fi": "Nosta 1 & sankarille +1 ARM / +2 HP"},
	"Astral Imprisionment": {"kind": "astral", "target": "anyUnit", "cost": 3, "fi": "Tainnuttaa vihollisen tai suojaa omaa (+4 HP)"},
	"Call the Reserves": {"kind": "summon", "unit": "Melee Creep", "count": 2, "cost": 4, "fi": "Kutsu 2 Melee Creepiä"},
	"Mystic Flare": {"kind": "mysticFlare", "target": "enemyUnit", "amount": 12, "cost": 6, "fi": "12 vah. jaettuna kohteelle & naapureille"},
	"Sow Venom": {"kind": "summon", "unit": "Plague Ward", "count": 2, "cost": 4, "fi": "Kutsu 2 Plague Wardia (Kuolettava)"},
	"Thundergod's Wrath": {"kind": "damageAll", "amount": 4, "scope": "enemyHeroes", "piercing": true, "crossLane": true, "cost": 6, "fi": "4 läpäisevää kaikille vihollissankareille"},

	"Aphotic Shield": {"kind": "buff", "target": "allyUnit", "heal": 4, "armor": 2, "retaliateTemp": 2, "temporary": true, "cleanse": true, "cost": 2, "fi": "Puhdista, paranna +4, +2 ARM & Vastaisku"},
	"Hand of God": {"kind": "handOfGod", "cost": 6, "fi": "Paranna kaistan omat täyteen & suojaa kierrokseksi"},
	"Ion Shell": {"kind": "buff", "target": "allyUnit", "retaliate": 3, "cost": 3, "fi": "+3 pysyvä Vastaisku (Retaliate)"},
	"Gust": {"kind": "gust", "cost": 4, "fi": "Tainnuttaa & aseistariisuu kaistan vihollissankarit"},
	"Soul of Spring": {"kind": "buffAlliesLane", "heal": 4, "health": 2, "cost": 3, "fi": "Paranna +4 & +2 HP kaistan omille"},
	"Defend the Weak": {"kind": "buff", "target": "allyUnit", "armor": 2, "health": 2, "cost": 2, "fi": "+2 pysyvä Panssari & +2 HP"},
	"Rumusque Blessing": {"kind": "buffAlliesLane", "health": 3, "tempAttack": 2, "cost": 3, "fi": "Kaistan omille +3 HP & +2 ATK kierrokseksi"},
	"Empower": {"kind": "buff", "target": "allyUnit", "attack": 3, "cleave": 3, "cost": 4, "fi": "+3 ATK & +3 Halkaisu (Cleave)"},
	"Allseeing One's Favor": {"kind": "buff", "target": "allyHero", "health": 4, "armor": 1, "regen": 2, "cost": 4, "fi": "+4 HP, +1 ARM & +2 Regeneraatio"},
	"Act of Defiance": {"kind": "damage", "amount": 1, "target": "enemyUnit", "stun": true, "disarm": true, "cost": 4, "fi": "Tainnuttaa & aseistariisuu vihollisen"},
	"Iron Branch Protection": {"kind": "buff", "target": "allyUnit", "crossLane": true, "armor": 3, "health": 2, "temporary": true, "cost": 2, "fi": "+3 ARM & +2 HP mihin kaistaan vain"},
	"Viper Strike": {"kind": "viperStrike", "target": "enemyUnit", "amount": 3, "cost": 3, "fi": "3 läpäisevää + 2 myrkkyvahinkoa / kierros"},

	"Berserker's Call": {"kind": "berserkersCall", "target": "allyHero", "cost": 5, "fi": "Sankari lyö kaikkia vihollisnaapureitaan"},
	"Primal Roar": {"kind": "damage", "amount": 4, "target": "enemyUnit", "stun": true, "cost": 5, "fi": "4 vahinkoa & tainnuta vihollinen"},
	"Viscous Nasal Goo": {"kind": "buff", "target": "enemyUnit", "armor": -3, "cost": 2, "fi": "-3 Panssaria viholliselle"},
	"Double Edge": {"kind": "buff", "target": "allyHero", "tempAttack": 8, "armor": -4, "temporary": true, "cost": 1, "fi": "+8 ATK & -4 ARM kierrokseksi"},
	"Fighting Instinct": {"kind": "buff", "target": "allyHero", "attack": 2, "armor": 1, "cost": 3, "fi": "+2 pysyvä ATK & +1 Panssari"},
	"Duel": {"kind": "duel", "target": "enemyUnit", "cost": 2, "fi": "Oma sankari ja vihollinen taistelevat heti"},
	"Rend Armor": {"kind": "rendArmor", "target": "enemyUnit", "cost": 3, "fi": "Poistaa kaiken panssarin & 2 vahinkoa"},
	"Smash Their Defenses!": {"kind": "towerDraw", "amount": 4, "draw": 1, "cost": 3, "fi": "4 vahinkoa torniin & nosta 1"},
	"God's Strength": {"kind": "buff", "target": "allyHero", "attack": 5, "cost": 5, "fi": "+5 pysyvä ATK sankarille"},
	"Kraken Shell": {"kind": "buff", "target": "allyHero", "armor": 1, "health": 2, "cost": 1, "fi": "+1 Panssari & +2 HP"},
	"Whirling Death": {"kind": "whirlingDeath", "target": "allyHero", "amount": 3, "cost": 2, "fi": "3 vah. & -2 ATK vihollisnaapureille"},
	"Enrage": {"kind": "buff", "target": "allyHero", "tempAttack": 4, "armor": 4, "temporary": true, "cost": 3, "fi": "+4 ATK & +4 ARM kierrokseksi"},
	# Active Dungeon Run Treasure Spells
	"Aarteen Sauva": {"kind": "damageAll", "amount": 6, "piercing": true, "scope": "enemyLane", "cost": 3, "fi": "Aarre: 6 läpäisevää kaikille kaistan vihollisille"},
	"Jumalten Kutsu": {"kind": "summon", "unit": "Uskollinen Apuri", "count": 2, "cost": 4, "fi": "Aarre: Kutsu 2× Uskollinen Apuri (4/1/5 Kilpi)"},
	"Aikavääristymä": {"kind": "treasureTimeWarp", "draw": 3, "mana": 2, "cost": 2, "fi": "Aarre: Nosta 3 korttia & +2 manaa"},
	"Kultainen Siunaus": {"kind": "buffAlliesLane", "attack": 3, "health": 3, "grantDivineShield": true, "cost": 2, "fi": "Aarre: Kaistan omille +3/+3 & Kilpi"},
	"Muinaissydän": {"kind": "treasureHeart", "towerHeal": 10, "unitHeal": 6, "cost": 1, "fi": "Aarre: Tornille +10 HP & omille +6 parannus"}
}

const IMPROVEMENT_EFFECTS := {
	"Assault Ladders": {"fi": "Omille +2 tornivahinkoa iskiessään torniin"},
	"Assured Destruction": {"fi": "Kaistan sankareille +4 Siege"},
	"Bitter Enemies": {"fi": "2 kierroksen päästä 6 vahinkoa molempiin torneihin"},
	"Escape Route": {"fi": "Parantaa kaistan haavoittuneinta omaa sankaria +3 HP / kierros"},
	"Iron Fog Goldmine": {"fi": "+3 kultaa taistelun jälkeen"},
	"Keenfolk Turret": {"fi": "2 läpäisevää satunnaiseen viholliseen ennen toimintaa"},
	"Path of the Cunning": {"fi": "Mustan kortin jälkeen +1 Siege satunnaiselle omalle"},
	"Revtel Investments": {"fi": "Kerryttää korkoa (+8g joka 2. kierros)"},
	"Steam Cannon": {"fi": "4 läpäisevää vahvimpaan viholliseen ennen toimintaa"},
	"The Oath": {"fi": "Omilla +4 ATK (vaatii mustan sankarin kaistalla)"},
	"The Tyler Estate": {"fi": "Molemmat pelaajat saavat -2 manaa / kierros"},
	"Trebuchets": {"fi": "2 läpäisevää vihollistorniin joka kierros"},
	"Unsupervised Artillery": {"fi": "4 läpäisevää torniin, jos ei avointa vihollista"},
	"Aghanim's Sanctum": {"fi": "+2 manaa kaistan kierroksen alussa"},
	"Barracks": {"fi": "Kutsuu ylimääräisen Melee Creepin joka kierros"},
	"Conflagration": {"fi": "2 vahinkoa kaikille kaistan vihollisille / kierros"},
	"Fractured Timeline": {"fi": "Vie vastustajalta 1 manan kierroksen alussa"},
	"Glyph of Confusion": {"fi": "Tainnuttaa kentälle tulevan vihollisen (50 % mahd.)"},
	"Howling Mind": {"fi": "Kumpikin pelaaja nostaa +1 lisäkortin joka kierros"},
	"Ignite": {"fi": "1 läpäisevää kaikille kaistan vihollisille / kierros"},
	"Messenger Rookery": {"fi": "Antaa vahvimmalle omalle +2 ATK kierrokseksi"},
	"Path of the Wise": {"fi": "Sinisen kortin jälkeen 1 läpäisevää viholliseen"},
	"Watchtower": {"fi": "Nosta +1 kortti, kun vastustaja pelaa parannuksen"},
	"Altar of the Mad Moon": {"fi": "Melee Creepit paranevat +2 HP joka kierros"},
	"Cheating Death": {"fi": "50 % mahd. jäädä 1 HP:hen kuollessa (vaatii vihreän sankarin)"},
	"Homefield Advantage": {"fi": "Aseistariisuu 1 satunnaisen vihollisen kierrokseksi"},
	"Mist of Avernus": {"fi": "Antaa kaistan omille +1 pysyvän ATK joka kierros"},
	"Path of the Dreamer": {"fi": "Vihreän kortin jälkeen parantaa torniasi +3 HP"},
	"Selemene's Favor": {"fi": "+2 manaa kierroksen alussa"},
	"Unearthed Secrets": {"fi": "Nosta +1 kortti taistelun jälkeen, jos tornisi otti osumaa"},
	"Verdant Refuge": {"fi": "Kaistan omille +1 Panssari"},
	"Burning Oil": {"fi": "Tornisi iskee +2 vahinkoa takaisin"},
	"Grand Melee": {"fi": "Sankareille +2 Halkaisu (vaatii punaisen sankarin)"},
	"Nether Ward": {"fi": "Vastustajan loitsun jälkeen 3 vahinkoa vihollistorniin"},
	"Path of the Bold": {"fi": "Punaisen kortin jälkeen +1 ATK satunnaiselle omalle"},
	"Steel Reinforcement": {"fi": "Vähentää omaan torniin tulevaa vahinkoa -1 / osuma"},
	"Temple of War": {"fi": "Varustetuille sankareille +2 ATK & +1 ARM"},
	"The Omexe Arena": {"fi": "Nosta +1 kortti aina kun sankari kuolee kaistalla"}
}

const HERO_SIGNATURE := {
	"Bloodseeker": "Blood Rage",
	"Bounty Hunter": "Track",
	"Debbi the Cunning": "No Accident",
	"Lich": "Chain Frost",
	"Lion": "Mana Drain",
	"Necrophos": "Heartstopper Aura",
	"Phantom Assassin": "Coup de Grace",
	"Sniper": "Assassinate",
	"Sorla Khan": "Forward Charge",
	"Storm Spirit": "Ball Lightning",
	"Winter Wyvern": "Winter's Curse",
	"Crystal Maiden": "Frostbite",
	"Earthshaker": "Echo Slam",
	"J'Muy the Wise": "Compel",
	"Kanna": "Prey on the Weak",
	"Luna": "Eclipse",
	"Meepo": "Divided We Stand",
	"Ogre Magi": "...And One For Me",
	"Outworld Devourer": "Astral Imprisionment",
	"Prellex": "Call the Reserves",
	"Skywrath Mage": "Mystic Flare",
	"Venomancer": "Sow Venom",
	"Zeus": "Thundergod's Wrath",
	"Abaddon": "Aphotic Shield",
	"Chen": "Hand of God",
	"Dark Seer": "Ion Shell",
	"Drow Ranger": "Gust",
	"Enchantress": "Soul of Spring",
	"Fahrvhan the Dreamer": "Defend the Weak",
	"Lycan": "Rumusque Blessing",
	"Magnus": "Empower",
	"Omniknight": "Allseeing One's Favor",
	"Rix": "Act of Defiance",
	"Treant Protector": "Iron Branch Protection",
	"Viper": "Viper Strike",
	"Axe": "Berserker's Call",
	"Beastmaster": "Primal Roar",
	"Bristleback": "Viscous Nasal Goo",
	"Centaur Warrunner": "Double Edge",
	"Keefe the Bold": "Fighting Instinct",
	"Legion Commander": "Duel",
	"Mazzie": "Rend Armor",
	"Pugna": "Smash Their Defenses!",
	"Sven": "God's Strength",
	"Tidehunter": "Kraken Shell",
	"Timbersaw": "Whirling Death",
	"Ursa": "Enrage"
}

const HERO_PASSIVE_FI := {
	"Bloodseeker": "Elämänlinkki · Parantuu täysiin HP:hin tapettuaan edessä olevan yksikön.",
	"Bounty Hunter": "Ensi-isku · Kierroksen alussa 50 % mahdollisuus +4 ATK.",
	"Debbi the Cunning": "Tikari · +2 vahinkoa iskiessään sankaria tai tornia.",
	"Lich": "Uhraus · Kentälle tullessaan nostaa +1 kortin.",
	"Lion": "Manavarkaus · Kentälle tullessaan +1 Mana & 3 läpäisevää vastapäähän.",
	"Necrophos": "Elämänlinkki · +2 HP & parannus +2 aina kun viereinen vihollinen kuolee.",
	"Phantom Assassin": "Ensi-isku · +4 vahinkoa iskiessään sankaria.",
	"Sniper": "Täsmälaukaus · Kentälle tullessaan ampuu 4 vahinkoa viholliseen.",
	"Sorla Khan": "Sotapäällikkö · +4 vahinkoa iskiessään tornia.",
	"Storm Spirit": "Lentävä · Saa +2 ATK kierrokseksi jokaisesta mustasta kortista.",
	"Winter Wyvern": "Lentävä · Saa +2 ATK jos vieressä on vapaata tilaa.",
	"Crystal Maiden": "Arkaaninen aura · Palauttaa +2 manaa aina kun pelaat loitsun.",
	"Earthshaker": "Maanhalkeama · Tainnuttaa kentälle tullessaan vastapäiset viholliset.",
	"J'Muy the Wise": "Vanhinten viisaus · Kentälle tullessaan nostaa +1 kortin.",
	"Kanna": "Valloituksen airut · Kutsuu ylimääräisen Melee Creepin joka kierros.",
	"Luna": "Lentävä · Tekee 1 läpäisevän kierroksen alussa & lataa Eclipseä.",
	"Meepo": "Yhdessä vahva · Saa +2 ATK jokaista muuta omaa Meepoa kohti.",
	"Ogre Magi": "Monikerta · 25 % mahdollisuus kopioida pelattu sininen loitsu käteen.",
	"Outworld Devourer": "Lentävä · 50 % mahdollisuus +2 manaa sinisestä kortista.",
	"Prellex": "Uskollisten airut · Kentälle tullessaan kutsuu Melee Creepin.",
	"Skywrath Mage": "Täräys · Antaa saapuessaan vastapäiselle -2 Panssaria kierrokseksi.",
	"Venomancer": "Kuolettava · Kentälle tullessaan kutsuu Plague Wardin (Kuolettava).",
	"Zeus": "Staattinen kenttä · Sinisen loitsun jälkeen 1 läpäisevää viereisiin vihollisiin.",
	"Abaddon": "Elämänlinkki · Parantuu +4 HP kierroksen alussa jos HP ≤ 4.",
	"Chen": "Pyhä suostuttelu · Kutsuu saapuessaan Satyr Duelistin (3/0/5).",
	"Dark Seer": "Syöksy · Kierroksen alussa +2 ATK satunnaiselle liittolaiselle.",
	"Drow Ranger": "Tarkkuusaura · Muilla omilla yksiköillä kaikilla kaistoilla +1 ATK.",
	"Enchantress": "Luonnon hoitajat · Parantaa itseään & naapureita +2 HP joka kierros.",
	"Fahrvhan the Dreamer": "Lauman johtaja · Viereisillä liittolaisilla +1 Panssari.",
	"Lycan": "Villivaisto · Muilla kaistan liittolaisilla +2 ATK.",
	"Magnus": "Voimistaminen · Halkaisu +2 (Cleave) & +1 Panssari saapuessaan.",
	"Omniknight": "Puhdistus · Parantaa kaistan haavoittuneinta liittolaista +3 HP / kierros.",
	"Rix": "Sitkeä kapinallinen · Nopea paluu: palaa kuoltuaan jo ensi kierroksella.",
	"Treant Protector": "Rautaoksat · Viereisillä liittolaisilla +2 Panssari.",
	"Viper": "Kuolettava · Viperiin osunut yksikkö saa pysyvästi -1 ATK.",
	"Axe": "Jyrä · Vahvat perusstatit (7/2/11) & ylivuotovahinko torniin.",
	"Beastmaster": "Villieläimen kutsu · Kutsuu saapuessaan Loyal Beastin (3/1/3).",
	"Bristleback": "Jyrä · Saa +2 Panssaria tapettuaan vastapäisen sankarin.",
	"Centaur Warrunner": "Vastaisku 2 · Lyö 2 vahinkoa takaisin hyökkääjään.",
	"Keefe the Bold": "Eturintama · Vastaisku 1 & +1 ATK keskipaikoilla (2–4).",
	"Legion Commander": "Rohkeuden hetki · Vastaisku 2 (Retaliate).",
	"Mazzie": "Rautapanssari · Aloittaa 3 Panssarilla & Vastaisku 1.",
	"Pugna": "Nether Blast · Kierroksen alussa 2 vahinkoa vihollistorniin.",
	"Sven": "Suuri halkaisu · Halkaisu 3 (lyö myös viereisiin vihollisiin).",
	"Tidehunter": "Ravage · Tainnuttaa saapuessaan naapuriviholliset kierrokseksi.",
	"Timbersaw": "Reaktiopanssari · Saa +1 Panssaria kun vihollinen on edessä.",
	"Ursa": "Raivoiskut · Ursan iskemä yksikkö saa pysyvästi -1 Panssaria."
}

const SUPPORTED_CREEPS := {
	"Assassin's Apprentice": true, "Assassin's Shadow": true, "Champion of the Ancient": true,
	"Cursed Satyr": true, "Disciple of Nevermore": true, "Emissary of the Quorum": true,
	"Hellbear Crippler": true, "Incarnation of Selemene": true, "Keenfolk Golem": true,
	"Legion Standard Bearer": true, "Loyal Beast": true, "Mercenary Exiles": true,
	"Oglodi Catapult": true, "Oglodi Vandal": true, "Ogre Corpse Tosser": true,
	"Pit Fighter of Quoidge": true, "Plague Ward": true, "Prowler Vanguard": true,
	"Rampaging Hellbear": true, "Ravenhook": true, "Ravenous Mass": true,
	"Rebel Decoy": true, "Rebel Instigator": true, "Red Mist Pillager": true,
	"Relentless Zombie": true, "Revtel Convoy": true, "Roseleaf Druid": true,
	"Roseleaf Rejuvenator": true, "Roseleaf Villagers": true, "Roseleaf Wall": true,
	"Satyr Duelist": true, "Satyr Magician": true, "Savage Wolf": true,
	"Selfish Cleric": true, "Sister of the Veil": true, "Smeevil Armsmaster": true,
	"Smeevil Blacksmith": true, "Stonehall Elite": true, "Thunderhide Alpha": true,
	"Thunderhide Pack": true, "Troll Soothsayer": true, "Tyler Estate Censor": true,
	"Untested Grunt": true, "Vhoul Martyr": true, "Zombie": true,
	"Bronze Legionnaire": true, "Ogre Conscript": true, "Centaur Hunter": true,
	"Hound of War": true, "Canid Bushwacker": true
}

const KEYWORD_UNITS := {
	"Phantom Assassin": ["firstStrike"],
	"Bounty Hunter": ["firstStrike"],
	"Bronze Legionnaire": ["firstStrike"],
	"Satyr Duelist": ["firstStrike"],
	"Viper": ["deathtouch"],
	"Venomancer": ["deathtouch"],
	"Plague Ward": ["deathtouch"],
	"Assassin's Apprentice": ["deathtouch"],
	"Luna": ["flying"],
	"Outworld Devourer": ["flying"],
	"Storm Spirit": ["flying"],
	"Winter Wyvern": ["flying"],
	"Bloodseeker": ["lifelink"],
	"Necrophos": ["lifelink"],
	"Abaddon": ["lifelink"],
	"Roseleaf Rejuvenator": ["lifelink"],
	"Selfish Cleric": ["lifelink"],
	"Axe": ["trample"],
	"Bristleback": ["trample"],
	"Angry Mob": ["trample"],
	"Marrowfell Brawler": ["trample"],
	"Rampaging Hellbear": ["trample"],
	"Thunderhide Pack": ["trample"],
	"Champion of the Ancient": ["divineShield"],
	"Uskollinen Apuri": ["trample", "divineShield"]
}

# Curated Shop Item Catalog: every item has a unique effect and balanced tier cost
const SHOP_ITEMS := {
	# Tier 1 (10g - 14g)
	"Short Sword": {"tier": 1, "slot": "weapon", "cost": 10, "atk": 2, "fi": "+2 Hyökkäys"},
	"Traveler's Cloak": {"tier": 1, "slot": "accessory", "cost": 10, "hp": 4, "fi": "+4 Elämä"},
	"Leather Armor": {"tier": 1, "slot": "armor", "cost": 10, "arm": 1, "fi": "+1 Panssari"},
	"Healing Salve": {"tier": 1, "cost": 10, "heal": 6, "cleanse": true, "consumable": true, "fi": "Kulutus: Paranna sankarilta +6 HP & puhdista heikennykset"},
	"Potion of Knowledge": {"tier": 1, "cost": 10, "hp": 2, "draw": 1, "consumable": true, "fi": "Kulutus: +2 Max HP & nosta 1 kortti"},
	"Demagicking Maul": {"tier": 1, "slot": "weapon", "cost": 12, "atk": 2, "destroyEnemyImp": true, "fi": "+2 Hyökkäys & tuhoa 1 vihollisen kaistaparannus"},
	"Stonehall Pike": {"tier": 1, "slot": "weapon", "cost": 14, "atk": 2, "stonehallAtk": 1, "fi": "+2 Hyökkäys · saa +1 ATK joka taistelun jälkeen"},
	"Stonehall Cloak": {"tier": 1, "slot": "accessory", "cost": 14, "hp": 4, "stonehallHp": 2, "fi": "+4 Elämä · saa +2 HP joka taistelun jälkeen"},
	"Stonehall Plate": {"tier": 1, "slot": "armor", "cost": 14, "arm": 1, "stonehallArm": 1, "fi": "+1 Panssari · saa +1 ARM joka taistelun jälkeen"},
	"Barbed Mail": {"tier": 1, "slot": "armor", "cost": 14, "arm": 1, "retaliate": 2, "fi": "+1 Panssari & +2 Vastaisku (Retaliate)"},
	# Tier 2 (15g - 18g)
	"Broadsword": {"tier": 2, "slot": "weapon", "cost": 15, "atk": 4, "fi": "+4 Hyökkäys"},
	"Chainmail": {"tier": 2, "slot": "armor", "cost": 15, "arm": 2, "fi": "+2 Panssari"},
	"Fur-lined Mantle": {"tier": 2, "slot": "accessory", "cost": 15, "hp": 8, "fi": "+8 Elämä"},
	"Blade of the Vigil": {"tier": 2, "slot": "weapon", "cost": 16, "atk": 2, "cleave": 2, "fi": "+2 Hyökkäys & +2 Halkaisu (Cleave)"},
	"Jasper Daggers": {"tier": 2, "slot": "weapon", "cost": 16, "atk": 2, "pierce": true, "fi": "+2 Hyökkäys & Panssarinläpäisy (ohittaa panssarin)"},
	"Poaching Knife": {"tier": 2, "slot": "weapon", "cost": 16, "atk": 2, "poachGold": 2, "fi": "+2 Hyökkäys · +2g jokaisesta kaatuneesta vihollisesta kaistalla"},
	"Red Mist Maul": {"tier": 2, "slot": "weapon", "cost": 18, "atk": 3, "siege": 4, "fi": "+3 Hyökkäys & +4 Siege (tornivahinko)"},
	"Rumusque Vestments": {"tier": 2, "slot": "armor", "cost": 18, "arm": 1, "hp": 3, "healLane": 3, "fi": "+1 Panssari, +3 Elämä & paranna kaistan omia +3 HP"},
	# Tier 3 (22g - 25g)
	"Claymore": {"tier": 3, "slot": "weapon", "cost": 22, "atk": 8, "fi": "+8 Hyökkäys"},
	"Platemail": {"tier": 3, "slot": "armor", "cost": 22, "arm": 4, "fi": "+4 Panssari"},
	"Hero's Cape": {"tier": 3, "slot": "accessory", "cost": 22, "hp": 16, "fi": "+16 Elämä"},
	"Ring of Tarrasque": {"tier": 3, "slot": "accessory", "cost": 24, "hp": 4, "regen": 5, "fi": "+4 Elämä & +5 Regeneraatio vuorossa"},
	"Vesture of the Tyrant": {"tier": 3, "slot": "armor", "cost": 25, "arm": 3, "rapidDeploy": true, "towerArmor": 3, "fi": "+3 Panssari, Pikapaluu (1 kr) & +3 tornipanssaria"},
	"Apotheosis Blade": {"tier": 3, "slot": "weapon", "cost": 25, "atk": 8, "siege": 4, "deathtouch": true, "fi": "+8 Hyökkäys, +4 Siege & Kuolettava (Deathtouch)"}
}

var cards_by_name: Dictionary = {}
var all_heroes: Array[Dictionary] = []
var all_items: Array[Dictionary] = []
var state: Dictionary = {}
var _uid_counter: int = 1
var rng := RandomNumberGenerator.new()

func _init(cards_array: Array, seed_val: int = 0) -> void:
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	for entry in cards_array:
		if entry is Dictionary:
			var nm := str(entry.get("name", ""))
			cards_by_name[nm] = entry
			var ctype := str(entry.get("type", ""))
			if ctype == "Hero" and entry.get("attack") != null:
				all_heroes.append(entry)
			elif ctype == "Item" and SHOP_ITEMS.has(nm):
				all_items.append(entry)

	if not cards_by_name.has("Zombie"):
		cards_by_name["Zombie"] = {"name": "Zombie", "type": "Creep", "color": "None", "mana": 0, "attack": 2, "armor": 0, "health": 2, "text": "Token.", "art": "lashvine_creeper.png"}
	if not cards_by_name.has("Angry Mob"):
		cards_by_name["Angry Mob"] = {"name": "Angry Mob", "type": "Creep", "color": "Green", "mana": 0, "attack": 4, "armor": 0, "health": 4, "text": "Jyrä (Trample).", "art": "melee_creep.png"}
	if not cards_by_name.has("Roseleaf Wall"):
		cards_by_name["Roseleaf Wall"] = {"name": "Roseleaf Wall", "type": "Creep", "color": "Green", "mana": 0, "attack": 0, "armor": 2, "health": 6, "text": "Puolustaja.", "art": "defensive_bloom.png"}
	if not cards_by_name.has("Plague Ward"):
		cards_by_name["Plague Ward"] = {"name": "Plague Ward", "type": "Creep", "color": "Black", "mana": 0, "attack": 1, "armor": 0, "health": 3, "text": "Kuolettava (Deathtouch).", "art": "venomancer.png"}
	for tname in TREASURE_CARDS.keys():
		var t_entry: Dictionary = (TREASURE_CARDS[tname] as Dictionary).duplicate(true)
		cards_by_name[str(tname)] = t_entry

func _ability_text(card: Dictionary) -> String:
	var t := str(card.get("text", "")).strip_edges()
	if not t.is_empty():
		return t
	return str(card.get("abilities", "")).strip_edges()

func is_creep_supported(card: Dictionary) -> bool:
	if str(card.get("type", "")) != "Creep":
		return false
	if card.get("mana") == null:
		return false
	var nm := str(card.get("name", ""))
	if nm.begins_with("Melee Creep"):
		return false
	if SUPPORTED_CREEPS.has(nm):
		return true
	return _ability_text(card).is_empty()

func get_spell_spec(card_name: String) -> Dictionary:
	return SPELL_EFFECTS.get(card_name, {})

func get_improvement_spec(card_name: String) -> Dictionary:
	return IMPROVEMENT_EFFECTS.get(card_name, {})

func improvement_short_fi(card_name: String) -> String:
	return improvement_short(card_name, "fi")

func improvement_short(card_name: String, lang: String = "fi") -> String:
	var fi_txt: String = str(IMPROVEMENT_EFFECTS.get(card_name, {}).get("fi", ""))
	return L10n.improvement_desc(lang, card_name, fi_txt)

func has_improvement(side: int, lane: int, imp_name: String) -> bool:
	var imps: Array = state["lanes"][lane].get("improvements", [[], []])[side]
	for imp in imps:
		if str(imp["name"]) == imp_name:
			return true
	return false

func spell_short_fi(card_name: String) -> String:
	return spell_short(card_name, "fi")

func spell_short(card_name: String, lang: String = "fi") -> String:
	var sp := get_spell_spec(card_name)
	var fi_txt: String = str(sp.get("fi", ""))
	return L10n.spell_desc(lang, card_name, fi_txt)

static func item_slot_index(item_dict: Dictionary) -> int:
	var iname: String = str(item_dict.get("name", ""))
	var spec: Dictionary = SHOP_ITEMS.get(iname, {})
	var slot_str: String = str(spec.get("slot", ""))
	if slot_str == "weapon":
		return 0
	if slot_str == "armor":
		return 1
	if slot_str == "accessory":
		return 2
	if int(spec.get("arm", 0)) > 0:
		return 1
	if int(spec.get("hp", 0)) > 0:
		return 2
	return 0

func shop_item_desc(item_name: String, lang: String = "fi") -> String:
	var spec: Dictionary = SHOP_ITEMS.get(item_name, {})
	if spec.is_empty():
		return ""
	return L10n.shop_item_desc(lang, item_name, str(spec.get("fi", "")))

func display_card_name(card_name: String, lang: String = "fi") -> String:
	if lang != "en":
		return card_name
	if TREASURE_CARDS.has(card_name):
		return L10n.treasure_name(lang, card_name)
	return card_name

func is_card_golded(card_name: String) -> bool:
	return state.get("goldedCards", []).has(card_name)

func unit_keywords_fi(unit: Dictionary) -> Array[String]:
	return unit_keywords_l10n(unit, "fi")

func unit_keywords_l10n(unit: Dictionary, lang: String = "fi") -> Array[String]:
	var out: Array[String] = []
	if unit.get("divineShield", false): out.append(L10n.keyword_label(lang, "divineShield"))
	if unit.get("firstStrike", false): out.append(L10n.keyword_label(lang, "firstStrike"))
	if unit.get("deathtouch", false): out.append(L10n.keyword_label(lang, "deathtouch"))
	if unit.get("flying", false): out.append(L10n.keyword_label(lang, "flying"))
	if unit.get("lifelink", false): out.append(L10n.keyword_label(lang, "lifelink"))
	if unit.get("trample", false): out.append(L10n.keyword_label(lang, "trample"))
	if unit.get("pierce", false): out.append(L10n.keyword_label(lang, "pierce"))
	return out

func preview_player_hero_stats(hero_name: String) -> Dictionary:
	var card: Dictionary = cards_by_name.get(hero_name, {})
	var atk := int(card.get("attack", 2) if card.get("attack") != null else 2)
	var arm := int(card.get("armor", 0) if card.get("armor") != null else 0)
	var hp := int(card.get("health", 4) if card.get("health") != null else 4)
	var kws: Array = KEYWORD_UNITS.get(hero_name, []).duplicate()
	var atk_b: int = 0
	var hp_b: int = 0
	var relics: Array = state.get("playerRelics", [])
	if relics.has("war_cry"):
		atk_b += 1
	var lvl: int = int(state.get("heroLevels", {}).get(hero_name, 1))
	if lvl >= 2: hp_b += 1
	if lvl >= 4: atk_b += 1
	if lvl >= 5: arm += 1
	if relics.has("master_forge"): arm += 1
	if relics.has("vampire_fangs") and not kws.has("lifelink"):
		kws.append("lifelink")
	var upg: Dictionary = state.get("heroUpgrades", {}).get(hero_name, {})
	if not upg.is_empty():
		atk_b += int(upg.get("atk", 0))
		arm += int(upg.get("arm", 0))
		hp_b += int(upg.get("hp", 0))
		for ukw in upg.get("keywords", []):
			var kw_s: String = str(ukw)
			if not kws.has(kw_s):
				kws.append(kw_s)
	return {
		"atk": atk,
		"attackBonus": atk_b,
		"armor": arm,
		"hp": hp + hp_b,
		"maxHp": hp + hp_b,
		"keywords": kws,
		"level": lvl
	}

func start_match(user_hero_names: Array[String], difficulty: String = "normal", options: Dictionary = {}) -> void:
	var custom_seed: int = int(options.get("seed", 0))
	if custom_seed != 0:
		rng.seed = custom_seed
	var diff: String = difficulty if ["easy", "normal", "hard"].has(difficulty) else "normal"
	var picked: Array[String] = []
	for hn in user_hero_names:
		picked.append(str(hn))
	if picked.is_empty():
		picked.assign(["Axe", "Drow Ranger", "Luna", "Phantom Assassin", "Bristleback"])
	elif picked.size() < 5 and not bool(options.get("allowFewerHeroes", false)):
		picked.assign(["Axe", "Drow Ranger", "Luna", "Phantom Assassin", "Bristleback"])

	var boss_heroes_in: Array = options.get("bossHeroes", [])
	var bot_heroes: Array[String] = []
	for bh in boss_heroes_in:
		var bhn: String = str(bh)
		if cards_by_name.has(bhn) and not bot_heroes.has(bhn):
			bot_heroes.append(bhn)
	if bot_heroes.size() < 5:
		var bot_pool: Array[String] = []
		for h in all_heroes:
			var hn := str(h.get("name", ""))
			if not picked.has(hn) and not bot_heroes.has(hn):
				bot_pool.append(hn)
		_shuffle_arr(bot_pool)
		while bot_heroes.size() < 5 and not bot_pool.is_empty():
			bot_heroes.append(bot_pool.pop_front())

	var p_relics: Array = options.get("playerRelics", []).duplicate()
	var h_upgrades: Dictionary = options.get("heroUpgrades", {}).duplicate(true)
	var h_levels: Dictionary = options.get("heroLevels", {}).duplicate(true)
	var allowed_pool: Array = options.get("allowedPoolNames", []).duplicate()
	var custom_deck: Array = options.get("customDeckCards", []).duplicate()
	var enemy_custom_deck: Array = options.get("enemyDeckCards", []).duplicate()
	var is_pvp: bool = bool(options.get("pvpMode", false))
	var boss_id: String = str(options.get("bossId", ""))
	var boss_title: String = str(options.get("bossTitle", ""))
	var golded_cards: Array = options.get("goldedCards", []).duplicate()

	var level_gold: int = 0
	for hn in picked:
		if int(h_levels.get(hn, 1)) >= 3:
			level_gold += 3

	var p_tower_hp: int = int(options.get("playerTowerHp", 40))
	var e_tower_hp: int = int(options.get("enemyTowerHp", 40))
	var p_towers_custom: Array = options.get("playerTowersArr", [])
	var e_towers_custom: Array = options.get("enemyTowersArr", [])
	var init_mana: int = clampi(int(options.get("initialMana", 3)), 1, 10)
	var cards_first: int = maxi(1, int(options.get("cardsFirstTurn", 5)))
	var cards_per_turn: int = maxi(1, int(options.get("cardsPerTurn", 2)))
	var creeps_first_ai: int = int(options.get("creepsFirstTurnAi", 1))
	var creeps_per_ai: int = int(options.get("creepsPerTurnAi", 1))
	var ai_extra_creeps: Array = options.get("aiExtraCreeps", []).duplicate()
	var puzzle_id: String = str(options.get("puzzleId", ""))
	var puzzle_title: String = str(options.get("puzzleTitle", ""))
	var p_gold: int = int(options.get("playerStartGold", 15)) + level_gold
	var e_gold: int = int(options.get("enemyStartGold", 15))

	var e_hero_bonus: Dictionary = options.get("enemyHeroBonus", {}).duplicate(true)
	var e_creep_bonus: Dictionary = options.get("enemyCreepBonus", {}).duplicate(true)

	# Set minimal pre-state so _make_unit reads relics/upgrades/boss during setup
	state = {
		"difficulty": diff,
		"round": 1,
		"playerRelics": p_relics,
		"heroUpgrades": h_upgrades,
		"heroLevels": h_levels,
		"enemyHeroBonus": e_hero_bonus,
		"enemyCreepBonus": e_creep_bonus,
		"goldedCards": golded_cards,
		"shopTier": 1,
		"bossId": boss_id,
		"bossTitle": boss_title,
		"windWingsGiven": false,
		"quickMagicUsedRound": -1
	}

	var players := [
		_make_player(bot_heroes, e_gold, e_tower_hp, enemy_custom_deck, allowed_pool),
		_make_player(picked, p_gold, p_tower_hp, custom_deck, allowed_pool)
	]
	if p_towers_custom.size() >= 3:
		players[1]["towers"] = [maxi(1, int(p_towers_custom[0])), maxi(1, int(p_towers_custom[1])), maxi(1, int(p_towers_custom[2]))]
	if e_towers_custom.size() >= 3:
		players[0]["towers"] = [maxi(1, int(e_towers_custom[0])), maxi(1, int(e_towers_custom[1])), maxi(1, int(e_towers_custom[2]))]
	_draw(players[0], 5 + (1 if boss_id == "bounty_gold" else 0))
	_draw(players[1], cards_first + (2 if p_relics.has("time_crystal") else 0))

	var lanes: Array = []
	for _lane_idx in range(3):
		var units0: Array = [null, null, null, null, null]
		var units1: Array = [null, null, null, null, null]
		if creeps_first_ai >= 1:
			units0[0] = _make_unit("Melee Creep", 0)
		units1[0] = _make_unit("Melee Creep", 1)
		lanes.append({"units": [units0, units1], "improvements": [[], []], "towerDamaged": [false, false]})

	if creeps_first_ai > 1:
		for _ci in range(creeps_first_ai - 1):
			var cl: int = rng.randi_range(0, 2)
			var row0: Array = lanes[cl]["units"][0]
			var s0: int = row0.find(null)
			if s0 < 0:
				s0 = row0.size()
				row0.append(null)
				lanes[cl]["units"][1].append(null)
			row0[s0] = _make_unit("Melee Creep", 0)

	for ex_i in range(ai_extra_creeps.size()):
		var ex_name: String = str(ai_extra_creeps[ex_i])
		if cards_by_name.has(ex_name):
			var ex_lane: int = ex_i % 3
			var erow: Array = lanes[ex_lane]["units"][0]
			var ex_slot: int = erow.find(null)
			if ex_slot < 0:
				ex_slot = erow.size()
				erow.append(null)
				lanes[ex_lane]["units"][1].append(null)
			erow[ex_slot] = _make_unit(ex_name, 0)

	if boss_id == "kanna_swarm":
		lanes[1]["units"][0][4] = _make_unit("Melee Creep", 0)
	elif boss_id == "veno_plague":
		var pl: int = rng.randi_range(0, 2)
		lanes[pl]["units"][0][4] = _make_unit("Plague Ward", 0)

	players[0]["heroReserve"] = [] if is_pvp else bot_heroes.slice(3)
	players[1]["heroReserve"] = []

	var intro_msg: String = "Valitse 3 / 5 aloitussankaria keskipaikoille (2–4)."
	if not boss_title.is_empty():
		intro_msg = "Pomo: %s — Valitse 3 / 5 aloitussankaria!" % boss_title
	elif not puzzle_title.is_empty():
		intro_msg = "🧩 %s — Valitse 3 / 5 aloitussankaria!" % puzzle_title

	state = {
		"pvpMode": is_pvp,
		"difficulty": diff,
		"round": 1,
		"maxMana": init_mana,
		"mana": [init_mana, init_mana],
		"cardsPerTurn": cards_per_turn,
		"creepsPerTurnAi": creeps_per_ai,
		"aiExtraCreeps": ai_extra_creeps,
		"puzzleId": puzzle_id,
		"puzzleTitle": puzzle_title,
		"eclipseCharges": [1, 1],
		"playerRelics": p_relics,
		"heroUpgrades": h_upgrades,
		"heroLevels": h_levels,
		"enemyHeroBonus": e_hero_bonus,
		"enemyCreepBonus": e_creep_bonus,
		"goldedCards": golded_cards,
		"shopTier": 1,
		"pvpShopTiers": [1, 1],
		"bossId": boss_id,
		"bossTitle": boss_title,
		"windWingsGiven": false,
		"quickMagicUsedRound": -1,
		"players": players,
		"lanes": lanes,
		"activeLane": 1,
		"turn": 1,
		"initiative": 1,
		"passes": 0,
		"phase": "deployment",
		"deployQueue": [bot_heroes.duplicate() if is_pvp else bot_heroes.slice(0, 3), picked.duplicate()],
		"deployRemainingCount": 3,
		"pvpDeployRemaining": [3, 3],
		"reservePicksLeft": 0,
		"pvpReservePicksLeft": [0, 0],
		"deployLater": false,
		"winner": -1,
		"shopOptions": [],
		"pvpShopOptions": [[], []],
		"shopPurchased": false,
		"pvpShopPurchased": [false, false],
		"pvpShopDone": [false, false],
		"logs": ["Ottelu alkaa! Sijoita kolme aloitussankaria keskipaikoille."],
		"message": intro_msg
	}

func _make_player(hero_names: Array[String], gold: int, tower_hp: int = 40, custom_deck_names: Array = [], allowed_pool: Array = []) -> Dictionary:
	return {
		"deck": _make_deck(hero_names, custom_deck_names, allowed_pool),
		"hand": [],
		"discard": [],
		"gold": gold,
		"towers": [tower_hp, tower_hp, tower_hp],
		"ancients": [-1, -1, -1],
		"laneWins": 0,
		"towersDestroyed": 0,
		"heroNames": hero_names.duplicate(),
		"heroReserve": [],
		"heroBounced": [],
		"heroFountain": []
	}

func is_signature_spell(spell_name: String) -> bool:
	for hn in HERO_SIGNATURE.keys():
		if str(HERO_SIGNATURE[hn]) == spell_name:
			return true
	return false

func signature_owner_for_spell(spell_name: String) -> String:
	for hn in HERO_SIGNATURE.keys():
		if str(HERO_SIGNATURE[hn]) == spell_name:
			return str(hn)
	return ""

func hero_signature_name(hero_name: String) -> String:
	return str(HERO_SIGNATURE.get(hero_name, ""))

func hero_passive_fi(hero_name: String) -> String:
	return hero_passive(hero_name, "fi")

func hero_passive(hero_name: String, lang: String = "fi") -> String:
	var fi_txt: String = str(HERO_PASSIVE_FI.get(hero_name, "Perussankari." if lang != "en" else "Base Hero."))
	return L10n.hero_passive_desc(lang, hero_name, fi_txt)

func _make_deck(hero_names: Array[String], custom_deck_names: Array = [], allowed_pool: Array = []) -> Array:
	if not custom_deck_names.is_empty():
		var custom: Array = []
		for raw_nm in custom_deck_names:
			var cname: String = str(raw_nm)
			if cards_by_name.has(cname):
				var owner_h: String = signature_owner_for_spell(cname)
				custom.append({"uid": "c%d" % _next_uid(), "name": cname, "signatureHero": owner_h if hero_names.has(owner_h) else ""})
		_shuffle_arr(custom)
		return custom

	var allowed_colors := {}
	var deck: Array = []
	for hn in hero_names:
		var hc: Dictionary = cards_by_name.get(hn, {})
		if hc.has("color"):
			allowed_colors[str(hc["color"])] = true
		var sig_name: String = hero_signature_name(hn)
		if not sig_name.is_empty() and cards_by_name.has(sig_name):
			for _k in range(2):
				deck.append({"uid": "c%d" % _next_uid(), "name": sig_name, "signatureHero": hn})

	var pool: Array[Dictionary] = []
	for nm in cards_by_name.keys():
		if not allowed_pool.is_empty() and not allowed_pool.has(nm):
			continue
		var c: Dictionary = cards_by_name[nm]
		var ctype := str(c.get("type", ""))
		var col := str(c.get("color", "None"))
		if col != "None" and not allowed_colors.has(col):
			continue
		if ctype == "Creep" and is_creep_supported(c):
			pool.append(c)
		elif ctype == "Spell" and SPELL_EFFECTS.has(nm) and not is_signature_spell(nm):
			pool.append(c)
		elif ctype == "Improvement" and IMPROVEMENT_EFFECTS.has(nm):
			pool.append(c)

	if pool.is_empty():
		pool.append(cards_by_name.get("Bronze Legionnaire", {}))

	# Cap duplicates at max 2 copies per general card name (only allowing a 3rd if needed for 40)
	var counts := {}
	for cap in [1, 2, 3, 4]:
		if deck.size() >= 40:
			break
		_shuffle_arr(pool)
		for c in pool:
			if deck.size() >= 40:
				break
			var cname: String = str(c["name"])
			var cur: int = int(counts.get(cname, 0))
			if cur < cap:
				deck.append({"uid": "c%d" % _next_uid(), "name": cname, "signatureHero": ""})
				counts[cname] = cur + 1
	_shuffle_arr(deck)
	return deck

func _next_uid() -> int:
	_uid_counter += 1
	return _uid_counter

func _shuffle_arr(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp

func _draw(player: Dictionary, count: int) -> void:
	for _i in range(count):
		if player["deck"].is_empty() and not player["discard"].is_empty():
			player["deck"] = player["discard"].duplicate()
			player["discard"].clear()
			_shuffle_arr(player["deck"])
		if player["deck"].is_empty() or player["hand"].size() >= 8:
			return
		player["hand"].append(player["deck"].pop_back())

func _make_unit(card_name: String, owner: int, is_hero: bool = false) -> Dictionary:
	var card: Dictionary = cards_by_name.get(card_name, {})
	var atk := int(card.get("attack", 2) if card.get("attack") != null else 2)
	var arm := int(card.get("armor", 0) if card.get("armor") != null else 0)
	var hp := int(card.get("health", 4) if card.get("health") != null else 4)
	var txt := _ability_text(card)
	var siege := 0
	var r := RegEx.new()
	r.compile("\\bSiege\\s+(\\d+)")
	var m := r.search(txt)
	if m:
		siege = int(m.get_string(1))

	var kws: Array = KEYWORD_UNITS.get(card_name, []).duplicate()
	var cleave_val: int = 2 if card_name == "Magnus" else (3 if card_name == "Sven" else 0)
	var ret_val: int = 2 if (card_name == "Centaur Warrunner" or card_name == "Legion Commander") else (1 if (card_name == "Keefe the Bold" or card_name == "Mazzie") else 0)
	var atk_b: int = 0
	var hp_b: int = 0
	var relics: Array = state.get("playerRelics", [])

	if owner == 1:
		if relics.has("war_cry"):
			atk_b += 1
		if not is_hero and relics.has("trample_claws") and not kws.has("trample"):
			kws.append("trample")
		if is_hero:
			var lvl: int = int(state.get("heroLevels", {}).get(card_name, 1))
			if lvl >= 2: hp_b += 1
			if lvl >= 4: atk_b += 1
			if lvl >= 5: arm += 1
			if relics.has("master_forge"): arm += 1
			if relics.has("vampire_fangs") and not kws.has("lifelink"): kws.append("lifelink")
			if relics.has("wind_wings") and not bool(state.get("windWingsGiven", false)):
				state["windWingsGiven"] = true
				if not kws.has("flying"): kws.append("flying")
			var upg: Dictionary = state.get("heroUpgrades", {}).get(card_name, {})
			if not upg.is_empty():
				atk_b += int(upg.get("atk", 0))
				arm += int(upg.get("arm", 0))
				hp_b += int(upg.get("hp", 0))
				for ukw in upg.get("keywords", []):
					var kw_s: String = str(ukw)
					if not kws.has(kw_s): kws.append(kw_s)
	elif owner == 0:
		if is_hero:
			var ehb: Dictionary = state.get("enemyHeroBonus", {})
			atk_b += int(ehb.get("atk", 0))
			arm += int(ehb.get("arm", 0))
			hp_b += int(ehb.get("hp", 0))
			if str(state.get("bossId", "")) == "axe_legion":
				atk_b += 1
				arm += 1
		else:
			var ecb: Dictionary = state.get("enemyCreepBonus", {})
			atk_b += int(ecb.get("atk", 0))
			hp_b += int(ecb.get("hp", 0))

	hp += hp_b
	return {
		"uid": "u%d" % _next_uid(),
		"name": card_name,
		"owner": owner,
		"isHero": is_hero,
		"color": str(card.get("color", "None")),
		"atk": atk,
		"armor": arm,
		"maxArmor": arm,
		"hp": hp,
		"maxHp": hp,
		"attackBonus": atk_b,
		"attackDebuff": 0,
		"healthBonus": hp_b,
		"siege": siege,
		"cleave": cleave_val,
		"cleaveTemp": 0,
		"cleaveTempUntil": -1,
		"retaliate": ret_val,
		"retaliateTemp": 0,
		"retaliateTempUntil": -1,
		"regen": 0,
		"poisoned": 0,
		"bounty": 0,
		"immuneUntil": -1,
		"tempArmor": 0,
		"tempArmorUntil": -1,
		"trample": ("Trample" in txt) or kws.has("trample"),
		"feeble": "Feeble" in txt,
		"divineShield": kws.has("divineShield"),
		"firstStrike": kws.has("firstStrike"),
		"deathtouch": kws.has("deathtouch"),
		"flying": kws.has("flying"),
		"lifelink": kws.has("lifelink"),
		"pierce": false,
		"rapidDeploy": false,
		"poachGold": 0,
		"towerArmor": 0,
		"stonehallAtk": 0,
		"stonehallHp": 0,
		"stonehallArm": 0,
		"stunned": false,
		"disarmed": false,
		"auraArmorUsed": 0,
		"temporaryAttack": 0,
		"temporaryAttackUntil": -1,
		"readyRound": 0,
		"equipment": []
	}

func _hero_snapshot(unit: Dictionary) -> Dictionary:
	return {
		"name": unit["name"],
		"snapshot": {
			"atk": unit["atk"],
			"maxArmor": unit["maxArmor"],
			"hp": unit["hp"],
			"maxHp": unit["maxHp"],
			"attackBonus": unit["attackBonus"],
			"healthBonus": unit["healthBonus"],
			"cleave": int(unit.get("cleave", 0)),
			"siege": int(unit.get("siege", 0)),
			"retaliate": int(unit.get("retaliate", 0)),
			"regen": int(unit.get("regen", 0)),
			"deathtouch": bool(unit.get("deathtouch", false)),
			"pierce": bool(unit.get("pierce", false)),
			"rapidDeploy": bool(unit.get("rapidDeploy", false)),
			"poachGold": int(unit.get("poachGold", 0)),
			"towerArmor": int(unit.get("towerArmor", 0)),
			"stonehallAtk": int(unit.get("stonehallAtk", 0)),
			"stonehallHp": int(unit.get("stonehallHp", 0)),
			"stonehallArm": int(unit.get("stonehallArm", 0)),
			"equipment": unit["equipment"].duplicate(true)
		}
	}

func _make_deploy_hero(entry, owner: int) -> Dictionary:
	if entry is String:
		return _make_unit(entry, owner, true)
	var unit := _make_unit(str(entry["name"]), owner, true)
	var snap: Dictionary = entry.get("snapshot", {})
	if not snap.is_empty():
		unit["atk"] = snap["atk"]
		unit["maxArmor"] = snap["maxArmor"]
		unit["armor"] = snap["maxArmor"]
		unit["maxHp"] = snap["maxHp"]
		unit["hp"] = snap["maxHp"] if entry.get("fromFountain", false) else snap["hp"]
		unit["attackBonus"] = snap.get("attackBonus", 0)
		unit["healthBonus"] = snap.get("healthBonus", 0)
		unit["cleave"] = int(snap.get("cleave", unit.get("cleave", 0)))
		unit["siege"] = int(snap.get("siege", unit.get("siege", 0)))
		unit["retaliate"] = int(snap.get("retaliate", unit.get("retaliate", 0)))
		unit["regen"] = int(snap.get("regen", 0))
		unit["deathtouch"] = bool(snap.get("deathtouch", unit.get("deathtouch", false)))
		unit["pierce"] = bool(snap.get("pierce", false))
		unit["rapidDeploy"] = bool(snap.get("rapidDeploy", false))
		unit["poachGold"] = int(snap.get("poachGold", 0))
		unit["towerArmor"] = int(snap.get("towerArmor", 0))
		unit["stonehallAtk"] = int(snap.get("stonehallAtk", 0))
		unit["stonehallHp"] = int(snap.get("stonehallHp", 0))
		unit["stonehallArm"] = int(snap.get("stonehallArm", 0))
		unit["equipment"] = snap.get("equipment", []).duplicate(true)
	if entry.get("fromFountain", false):
		unit["hp"] = unit["maxHp"]
		unit["armor"] = unit["maxArmor"]
		unit["attackDebuff"] = 0
	return unit

func base_mana_cost(card: Dictionary) -> int:
	if str(card.get("type", "")) == "Spell":
		var sp := get_spell_spec(str(card.get("name", "")))
		if sp.has("cost"):
			return int(sp["cost"])
	return maxi(1, int(card.get("mana", 1) if card.get("mana") != null else 1))

func has_hero_color_in_lane(side: int, lane: int, color_name: String) -> bool:
	for u in state["lanes"][lane]["units"][side]:
		if u != null and u.get("isHero", false) and str(u.get("color", "")) == color_name:
			return true
	return false

func lane_hero_colors(side: int, lane: int) -> Array[String]:
	var cols: Array[String] = []
	for u in state["lanes"][lane]["units"][side]:
		if u != null and u.get("isHero", false):
			var c := str(u.get("color", ""))
			if not c.is_empty() and c != "None" and not cols.has(c):
				cols.append(c)
	return cols

func has_hero_color_anywhere(side: int, color_name: String) -> bool:
	for l in range(3):
		if has_hero_color_in_lane(side, l, color_name):
			return true
	return false

func mana_cost_in_lane(side: int, lane: int, card: Dictionary) -> int:
	var cost := base_mana_cost(card)
	# Lane Synergy for Spells: -1 mana (min 1) if matching hero is in target lane
	if str(card.get("type", "")) == "Spell":
		var col := str(card.get("color", "None"))
		if col != "None" and has_hero_color_in_lane(side, lane, col):
			cost = maxi(1, cost - 1)
		if side == 1 and state.get("playerRelics", []).has("quick_magic") and int(state.get("quickMagicUsedRound", -1)) < int(state.get("round", 1)):
			cost = maxi(1, cost - 1)
	if side == 1 and str(card.get("type", "")) != "Creep" and is_card_golded(str(card.get("name", ""))):
		cost = maxi(1, cost - 2)
	return cost

func get_difficulty() -> String:
	return str(state.get("difficulty", "normal"))

func can_cast_in_lane(side: int, lane: int, card: Dictionary) -> bool:
	var col := str(card.get("color", "None"))
	if col.is_empty() or col == "None":
		return true
	var diff := get_difficulty()
	if diff == "easy":
		return true
	if diff == "hard":
		return has_hero_color_in_lane(side, lane, col)
	# Normal: playable in any lane if at least one matching hero is alive on the board
	return has_hero_color_anywhere(side, col)

func can_afford(side: int, lane: int, card: Dictionary) -> bool:
	var cost := mana_cost_in_lane(side, lane, card)
	return int(state["mana"][side]) >= cost

func _spend_mana_for_card(side: int, lane: int, card: Dictionary) -> void:
	var cost := mana_cost_in_lane(side, lane, card)
	if str(card.get("type", "")) == "Spell":
		if side == 1 and state.get("playerRelics", []).has("quick_magic") and int(state.get("quickMagicUsedRound", -1)) < int(state.get("round", 1)):
			state["quickMagicUsedRound"] = int(state.get("round", 1))
	state["mana"][side] -= cost

func unit_attack(unit: Dictionary, lane: int, side: int, idx: int) -> int:
	var row: Array = state["lanes"][lane]["units"][side]
	var bearer := false
	for ni in [idx - 1, idx + 1]:
		if ni >= 0 and ni < row.size() and row[ni] != null and row[ni]["name"] == "Legion Standard Bearer":
			bearer = true
	var allies := 0
	var disciple := false
	var lycan := false
	for a in row:
		if a != null:
			allies += 1
			if a != unit and a["name"] == "Disciple of Nevermore":
				disciple = true
			if a != unit and a["name"] == "Lycan":
				lycan = true
	var drow_count := 0
	var meepo_count := 0
	for l in state["lanes"]:
		for a in l["units"][side]:
			if a != null and a["name"] == "Drow Ranger":
				drow_count += 1
			elif a != null and a != unit and a["name"] == "Meepo":
				meepo_count += 1
	var convoy := int(state["players"][side]["gold"] / 2) if unit["name"] == "Revtel Convoy" else 0
	var shadow_pen := maxi(0, allies - 1) * 2 if unit["name"] == "Assassin's Shadow" else 0
	var temp := int(unit["temporaryAttack"]) if int(unit["temporaryAttackUntil"]) >= int(state["round"]) else 0
	var keefe_bonus := 1 if (unit["name"] == "Keefe the Bold" and idx >= 1 and idx <= maxi(3, row.size() - 2)) else 0
	var meepo_bonus := meepo_count * 2 if unit["name"] == "Meepo" else 0
	var oath_bonus := 4 if (has_improvement(side, lane, "The Oath") and has_hero_color_in_lane(side, lane, "Black")) else 0
	var temple_atk := 2 if (bool(unit.get("isHero", false)) and unit.get("equipment", []).size() > 0 and has_improvement(side, lane, "Temple of War")) else 0
	var total: int = int(unit["atk"]) + int(unit["attackBonus"]) - int(unit["attackDebuff"]) + temp + convoy - shadow_pen + keefe_bonus + meepo_bonus + oath_bonus + temple_atk
	if lycan: total += 2
	if disciple: total += 2
	if bearer and unit["name"] != "Legion Standard Bearer": total += 4
	total += drow_count
	if unit["name"] == "Drow Ranger": total -= 1
	return maxi(0, total)

func _effective_combat_attack(atk_u: Dictionary, def_u, lane: int, side: int, idx: int) -> int:
	var atk_val: int = unit_attack(atk_u, lane, side, idx)
	var nm: String = str(atk_u.get("name", ""))
	if nm == "Sorla Khan" and def_u == null:
		atk_val += 4
	elif nm == "Phantom Assassin" and def_u != null and bool(def_u.get("isHero", false)):
		atk_val += 4
	elif nm == "Debbi the Cunning" and (def_u == null or bool(def_u.get("isHero", false))):
		atk_val += 2
	if def_u == null and has_improvement(side, lane, "Assault Ladders"):
		atk_val += 2
	return atk_val

func _unit_cleave(u: Dictionary, side: int = -1, lane: int = -1) -> int:
	var tc: int = int(u.get("cleaveTemp", 0)) if int(u.get("cleaveTempUntil", -1)) >= int(state["round"]) else 0
	var gm: int = 2 if (side >= 0 and lane >= 0 and bool(u.get("isHero", false)) and has_improvement(side, lane, "Grand Melee") and has_hero_color_in_lane(side, lane, "Red")) else 0
	return int(u.get("cleave", 0)) + tc + gm

func _unit_siege(u: Dictionary, side: int, lane: int) -> int:
	var base_s: int = int(u.get("siege", 0))
	if bool(u.get("isHero", false)) and has_improvement(side, lane, "Assured Destruction"):
		base_s += 4
	if side == 0 and str(state.get("bossId", "")) == "sorla_siege":
		base_s += 1
	return base_s

func _unit_retaliate(u: Dictionary) -> int:
	var tr: int = int(u.get("retaliateTemp", 0)) if int(u.get("retaliateTempUntil", -1)) >= int(state["round"]) else 0
	return int(u.get("retaliate", 0)) + tr

func unit_armor(unit: Dictionary, lane: int, side: int, idx: int) -> int:
	var row: Array = state["lanes"][lane]["units"][side]
	var opp_row: Array = state["lanes"][lane]["units"][1 - side]
	var aura := 0
	for ni in [idx - 1, idx + 1]:
		if ni >= 0 and ni < row.size() and row[ni] != null:
			var nm := str(row[ni]["name"])
			if nm == "Prowler Vanguard" or nm == "Fahrvhan the Dreamer":
				aura += 1
			elif nm == "Treant Protector":
				aura += 2
	var timber := 1 if (unit["name"] == "Timbersaw" and idx < opp_row.size() and opp_row[idx] != null) else 0
	var verdant := 1 if has_improvement(side, lane, "Verdant Refuge") else 0
	var temple_arm := 1 if (bool(unit.get("isHero", false)) and unit.get("equipment", []).size() > 0 and has_improvement(side, lane, "Temple of War")) else 0
	var t_arm := int(unit.get("tempArmor", 0)) if int(unit.get("tempArmorUntil", -1)) >= int(state["round"]) else 0
	return int(unit["armor"]) + t_arm + verdant + temple_arm + maxi(0, aura + timber - int(unit["auraArmorUsed"]))

func _apply_armor_damage(unit: Dictionary, lane: int, side: int, idx: int, dmg: int, mutate: bool = true, ignore_armor: bool = false) -> int:
	if int(unit.get("immuneUntil", -1)) >= int(state["round"]):
		return 0
	if dmg > 0 and bool(unit.get("divineShield", false)):
		if mutate:
			unit["divineShield"] = false
		return 0
	if ignore_armor:
		return maxi(0, dmg)
	var row: Array = state["lanes"][lane]["units"][side]
	var opp_row: Array = state["lanes"][lane]["units"][1 - side]
	var aura := 0
	for ni in [idx - 1, idx + 1]:
		if ni >= 0 and ni < row.size() and row[ni] != null:
			var nm := str(row[ni]["name"])
			if nm == "Prowler Vanguard" or nm == "Fahrvhan the Dreamer":
				aura += 1
			elif nm == "Treant Protector":
				aura += 2
	var timber := 1 if (unit["name"] == "Timbersaw" and idx < opp_row.size() and opp_row[idx] != null) else 0
	var verdant := 1 if has_improvement(side, lane, "Verdant Refuge") else 0
	var temple_arm := 1 if (bool(unit.get("isHero", false)) and unit.get("equipment", []).size() > 0 and has_improvement(side, lane, "Temple of War")) else 0
	var t_arm := int(unit.get("tempArmor", 0)) if int(unit.get("tempArmorUntil", -1)) >= int(state["round"]) else 0
	var eff_aura := maxi(0, aura + timber + verdant + temple_arm - int(unit["auraArmorUsed"]))
	var effective: int = int(unit["armor"]) + t_arm + eff_aura
	if effective > 0:
		var blocked := mini(effective, dmg)
		if mutate:
			var native_blocked := mini(maxi(0, int(unit["armor"])), blocked)
			unit["armor"] -= native_blocked
			unit["auraArmorUsed"] += (blocked - native_blocked)
		dmg -= blocked
	elif effective < 0:
		dmg += absi(effective)
	return maxi(0, dmg)

func lane_cols(lane: int) -> int:
	if lane < 0 or lane >= state.get("lanes", []).size():
		return 5
	var rows: Array = state["lanes"][lane]["units"]
	return maxi(5, maxi(rows[0].size(), rows[1].size()))

func _ensure_lane_col(lane: int, min_cols: int) -> void:
	var rows: Array = state["lanes"][lane]["units"]
	var target: int = maxi(5, min_cols)
	while rows[0].size() < target:
		rows[0].append(null)
	while rows[1].size() < target:
		rows[1].append(null)

func _find_or_grow_slot(lane: int, side: int, preferred: Array = [2, 1, 3, 0, 4]) -> int:
	_ensure_lane_col(lane, 5)
	var row: Array = state["lanes"][lane]["units"][side]
	for si in preferred:
		if int(si) >= 0 and int(si) < row.size() and row[int(si)] == null:
			return int(si)
	for si in range(row.size()):
		if row[si] == null:
			return si
	var new_slot: int = row.size()
	_ensure_lane_col(lane, new_slot + 1)
	return new_slot

func _trim_lane_cols(lane: int) -> void:
	var rows: Array = state["lanes"][lane]["units"]
	while rows[0].size() > 5 and rows[1].size() > 5 and rows[0].back() == null and rows[1].back() == null:
		rows[0].pop_back()
		rows[1].pop_back()

func deploy_player_hero(hero_name: String, lane: int, slot: int) -> Dictionary:
	return deploy_hero_for_side(1, hero_name, lane, slot)

func deploy_hero_for_side(side: int, hero_name: String, lane: int, slot: int) -> Dictionary:
	if state["phase"] != "deployment":
		return {"ok": false, "reason": "Ei ole sijoitusvaihe."}
	var queue: Array = state["deployQueue"][side]
	var idx_in_q := -1
	for i in range(queue.size()):
		var entry = queue[i]
		var nm := str(entry["name"]) if entry is Dictionary else str(entry)
		if nm == hero_name:
			idx_in_q = i
			break
	if idx_in_q < 0:
		return {"ok": false, "reason": "Sankaria ei löydy jonosta."}
	var later: bool = state["deployLater"]
	if not later and (slot < 1 or slot > 3):
		return {"ok": false, "reason": "Aloitussankarit sijoitetaan keskipaikoille (2–4)."}
	if slot < 0:
		return {"ok": false, "reason": "Virheellinen paikka."}
	if later:
		_ensure_lane_col(lane, slot + 1)
	var occupant = state["lanes"][lane]["units"][side][slot]
	if occupant != null and not later:
		return {"ok": false, "reason": "Valitse tyhjä keskipaikka."}

	if occupant != null:
		if occupant.get("isHero", false):
			state["players"][side]["heroBounced"].append(_hero_snapshot(occupant))
			_log("%s palautui seuraavan kierroksen sankarijonoon." % occupant["name"])
		else:
			_log("%s väistyi sankarin tieltä." % occupant["name"])

	var chosen_entry = queue[idx_in_q]
	queue.remove_at(idx_in_q)
	var hero_unit := _make_deploy_hero(chosen_entry, side)
	state["lanes"][lane]["units"][side][slot] = hero_unit
	_on_hero_deploy(side, lane, slot, hero_name)
	if side == 1:
		_log("Sijoitit sankarin %s kaistalle %d." % [hero_name, lane + 1])
	else:
		_log("Vastustaja sijoitti sankarin %s kaistalle %d." % [hero_name, lane + 1])

	var is_pvp: bool = bool(state.get("pvpMode", false))
	var pvp_rem: Array = state.get("pvpDeployRemaining", [3, 3])
	var pvp_res_left: Array = state.get("pvpReservePicksLeft", [0, 0])

	if not later:
		var rem_pick: int = maxi(0, int(pvp_rem[side] if is_pvp else state.get("deployRemainingCount", 3)) - 1)
		if is_pvp:
			pvp_rem[side] = rem_pick
			state["pvpDeployRemaining"] = pvp_rem
		if side == 1 or not is_pvp:
			state["deployRemainingCount"] = rem_pick
		if rem_pick <= 0:
			for rem_entry in queue:
				var rem_nm: String = str(rem_entry["name"]) if rem_entry is Dictionary else str(rem_entry)
				state["players"][side]["heroReserve"].append(rem_nm)
			queue.clear()
	elif chosen_entry is Dictionary and bool(chosen_entry.get("fromReserve", false)):
		var res_left: int = maxi(0, int(pvp_res_left[side] if is_pvp else state.get("reservePicksLeft", 1)) - 1)
		if is_pvp:
			pvp_res_left[side] = res_left
			state["pvpReservePicksLeft"] = pvp_res_left
		if side == 1 or not is_pvp:
			state["reservePicksLeft"] = res_left
		if res_left <= 0:
			var kept_q: Array = []
			for q_entry in queue:
				if q_entry is Dictionary and bool(q_entry.get("fromReserve", false)):
					state["players"][side]["heroReserve"].append(str(q_entry["name"]))
				else:
					kept_q.append(q_entry)
			state["deployQueue"][side] = kept_q
			queue = kept_q

	if not is_pvp:
		var bot_queue: Array = state["deployQueue"][0]
		if not bot_queue.is_empty():
			_deploy_bot_hero(bot_queue.pop_front(), later)
		if queue.is_empty():
			while not bot_queue.is_empty():
				_deploy_bot_hero(bot_queue.pop_front(), later)
			state["phase"] = "action"
			state["passes"] = 0
			if not later:
				_run_before_action_effects()
			state["message"] = "Sankarit sijoitettu! Toimintavaihe alkaa."
		else:
			var left_txt: int = queue.size() if later else int(state.get("deployRemainingCount", queue.size()))
			state["message"] = "Valitse seuraava sankari (%d sijoitettavaa jäljellä)." % left_txt
	else:
		var q0: Array = state["deployQueue"][0]
		var q1: Array = state["deployQueue"][1]
		if q0.is_empty() and q1.is_empty():
			state["phase"] = "action"
			state["passes"] = 0
			if not later:
				_run_before_action_effects()
			state["message"] = "Sankarit sijoitettu! Toimintavaihe alkaa."
		else:
			var left_s: int = queue.size() if later else int(pvp_rem[side])
			state["message"] = "Odotetaan vastustajan sijoitusta..." if queue.is_empty() else ("Valitse seuraava sankari (%d jäljellä)." % left_s)
	return {"ok": true}

func _deploy_bot_hero(entry, later: bool) -> void:
	var nm := str(entry["name"]) if entry is Dictionary else str(entry)
	var lanes_order := [0, 1, 2]
	lanes_order.sort_custom(func(a, b):
		var ha := 0
		var hb := 0
		for u in state["lanes"][a]["units"][0]:
			if u != null and u.get("isHero", false): ha += 1
		for u in state["lanes"][b]["units"][0]:
			if u != null and u.get("isHero", false): hb += 1
		return ha < hb
	)
	for lane in lanes_order:
		_ensure_lane_col(lane, 5)
		var row: Array = state["lanes"][lane]["units"][0]
		var positions := [2, 1, 3, 0, 4] if later else [2, 1, 3]
		if later:
			for ex in range(5, row.size()):
				positions.append(ex)
		for slot in positions:
			if row[slot] == null or (later and not row[slot].get("isHero", false)):
				row[slot] = _make_deploy_hero(entry, 0)
				_on_hero_deploy(0, lane, slot, nm)
				_log("Vastustaja sijoitti sankarin %s kaistalle %d." % [nm, lane + 1])
				return
	if later:
		var fallback_lane: int = lanes_order[0]
		var new_s: int = lane_cols(fallback_lane)
		_ensure_lane_col(fallback_lane, new_s + 1)
		state["lanes"][fallback_lane]["units"][0][new_s] = _make_deploy_hero(entry, 0)
		_on_hero_deploy(0, fallback_lane, new_s, nm)
		_log("Vastustaja sijoitti sankarin %s kaistalle %d." % [nm, fallback_lane + 1])

func _on_hero_deploy(side: int, lane: int, slot: int, hero_name: String) -> void:
	var opp_row: Array = state["lanes"][lane]["units"][1 - side]
	var tmp_ev: Array = []
	if hero_name == "Prellex":
		_summon_named(side, lane, "Melee Creep")
	elif hero_name == "Venomancer":
		_summon_named(side, lane, "Plague Ward")
	elif hero_name == "Beastmaster":
		_summon_named(side, lane, "Loyal Beast")
	elif hero_name == "Chen":
		_summon_named(side, lane, "Satyr Duelist")
	elif hero_name == "Lich" or hero_name == "J'Muy the Wise":
		_draw(state["players"][side], 1)
	elif hero_name == "Magnus":
		var mu = state["lanes"][lane]["units"][side][slot]
		if mu != null:
			mu["armor"] += 1
			mu["maxArmor"] += 1
	elif hero_name == "Lion":
		state["mana"][side] = mini(int(state["maxMana"]), int(state["mana"][side]) + 1)
		if opp_row[slot] != null:
			_hit_unit(lane, 1 - side, slot, 3, true, tmp_ev)
	elif hero_name == "Sniper":
		var candidates: Array = []
		for si in range(opp_row.size()):
			if opp_row[si] != null:
				candidates.append(si)
		if not candidates.is_empty():
			var pick_s: int = int(candidates[rng.randi_range(0, candidates.size() - 1)])
			_hit_unit(lane, 1 - side, pick_s, 4, false, tmp_ev)
	elif hero_name == "Earthshaker":
		for ni in [slot - 1, slot, slot + 1]:
			if ni >= 0 and ni < opp_row.size() and opp_row[ni] != null:
				opp_row[ni]["stunned"] = true
	elif hero_name == "Tidehunter":
		for si in range(opp_row.size()):
			if opp_row[si] != null:
				if abs(si - slot) <= 1 or rng.randf() < 0.5:
					opp_row[si]["stunned"] = true
	elif hero_name == "Skywrath Mage":
		if opp_row[slot] != null:
			opp_row[slot]["tempArmor"] = int(opp_row[slot].get("tempArmor", 0)) - 2
			opp_row[slot]["tempArmorUntil"] = int(state["round"])
	elif hero_name == "Meepo":
		for l in state["lanes"]:
			for u in l["units"][side]:
				if u != null and u["name"] == "Meepo":
					u["maxHp"] += 1
					u["hp"] += 1

func _summon_named(side: int, lane: int, unit_name: String) -> void:
	var idx: int = _find_or_grow_slot(lane, side, [0, 1, 2, 3, 4])
	state["lanes"][lane]["units"][side][idx] = _make_unit(unit_name, side)

func spell_target_allowed(spec: Dictionary, side: int, unit, lane: int, cast_lane: int) -> bool:
	if unit == null:
		return false
	if not spec.get("crossLane", false) and lane != cast_lane:
		return false
	var t := str(spec.get("target", ""))
	if t == "enemyUnit": return int(unit["owner"]) != side
	if t == "enemyHero": return int(unit["owner"]) != side and unit.get("isHero", false)
	if t == "enemyCreep": return int(unit["owner"]) != side and not unit.get("isHero", false)
	if t == "allyUnit": return int(unit["owner"]) == side
	if t == "allyHero": return int(unit["owner"]) == side and unit.get("isHero", false)
	if t == "anyHero": return unit.get("isHero", false)
	if t == "anyUnit": return true
	if t == "anyCreep": return not unit.get("isHero", false)
	return false

func play_card(side: int, hand_uid: String, cast_lane: int, target: Dictionary = {}) -> Dictionary:
	if state["phase"] != "action" or int(state["turn"]) != side:
		return {"ok": false, "reason": "Ei ole sinun vuorosi."}
	var player: Dictionary = state["players"][side]
	var hand_idx := -1
	for i in range(player["hand"].size()):
		if player["hand"][i]["uid"] == hand_uid:
			hand_idx = i
			break
	if hand_idx < 0:
		return {"ok": false, "reason": "Korttia ei löydy kädestä."}

	var ref: Dictionary = player["hand"][hand_idx]
	var card: Dictionary = cards_by_name.get(str(ref["name"]), {})
	var ctype := str(card.get("type", ""))
	var target_lane := int(target.get("lane", cast_lane))
	var check_lane: int = cast_lane if ctype == "Spell" else target_lane

	if not can_cast_in_lane(side, check_lane, card):
		var msg_fail: String = "Tarvitset %s-sankarin kaistalle %d." % [str(card.get("color", "")), check_lane + 1] if get_difficulty() == "hard" else "Tarvitset %s-värin sankarin laudalle." % str(card.get("color", ""))
		return {"ok": false, "reason": msg_fail}
	if not can_afford(side, check_lane, card):
		return {"ok": false, "reason": "Mana ei riitä (%d vaaditaan)." % mana_cost_in_lane(side, check_lane, card)}

	var events: Array = []
	if ctype == "Creep":
		var t_slot := int(target.get("slot", -1))
		if t_slot < 0:
			t_slot = _find_or_grow_slot(target_lane, side)
		else:
			_ensure_lane_col(target_lane, t_slot + 1)
		if state["lanes"][target_lane]["units"][side][t_slot] != null:
			return {"ok": false, "reason": "Valitse vapaa oma paikka kaistalta."}
		_spend_mana_for_card(side, target_lane, card)
		player["hand"].remove_at(hand_idx)
		player["discard"].append(ref)
		var unit := _make_unit(str(card["name"]), side)
		if side == 1 and is_card_golded(str(card["name"])):
			unit["attackBonus"] += 3
			unit["healthBonus"] += 3
			unit["maxHp"] += 3
			unit["hp"] += 3
		# Lane Synergy for Creeps: +1/+1 if deployed onto matching-color Hero's lane
		var col := str(card.get("color", "None"))
		var synergy := (col != "None" and has_hero_color_in_lane(side, target_lane, col))
		if synergy:
			unit["attackBonus"] += 1
			unit["healthBonus"] += 1
			unit["maxHp"] += 1
			unit["hp"] += 1
		state["lanes"][target_lane]["units"][side][t_slot] = unit
		if has_improvement(1 - side, target_lane, "Glyph of Confusion") and rng.randf() < 0.65:
			unit["stunned"] = true
		_on_creep_played(side, target_lane, t_slot, unit, events)
		_log("%s pelasi %s kaistalle %d%s." % ["Sinä" if side == 1 else "Vastustaja", card["name"], target_lane + 1, " (+1/+1 kaistabonus)" if synergy else ""])
		events.push_front({"type": "cast_banner", "side": side, "lane": target_lane, "slot": t_slot, "card": str(card["name"]), "ctype": "Creep", "color": col, "mana": base_mana_cost(card), "fi": "Kutsuttiin kaistalle %d%s" % [target_lane + 1, " (+1/+1 kaistabonus)" if synergy else ""]})
		events.append({"type": "spawn", "lane": target_lane, "side": side, "slot": t_slot, "color": col, "synergy": synergy})
	elif ctype == "Improvement":
		var imp_name: String = str(card["name"])
		if not IMPROVEMENT_EFFECTS.has(imp_name):
			return {"ok": false, "reason": "Parannus ei ole vielä tuettu."}
		var imps: Array = state["lanes"][check_lane]["improvements"][side]
		if imps.size() >= 4:
			imps.pop_front()
		_spend_mana_for_card(side, check_lane, card)
		player["hand"].remove_at(hand_idx)
		player["discard"].append(ref)
		imps.append({"uid": "imp%d" % _next_uid(), "name": imp_name, "color": str(card.get("color", "None")), "owner": side, "charges": 2 if imp_name == "Bitter Enemies" else 0})
		events.push_front({"type": "cast_banner", "side": side, "lane": check_lane, "card": imp_name, "ctype": "Improvement", "color": str(card.get("color", "Yellow")), "mana": base_mana_cost(card), "fi": improvement_short_fi(imp_name)})
		events.append({"type": "spell_vfx", "lane": check_lane, "side": side, "slot": -1, "color": str(card.get("color", "Yellow")), "label": imp_name})
		if has_improvement(1 - side, check_lane, "Watchtower"):
			_draw(state["players"][1 - side], 1)
		_log("%s asetti parannuksen %s kaistalle %d." % ["Sinä" if side == 1 else "Vastustaja", imp_name, check_lane + 1])
	elif ctype == "Spell":
		var spec := get_spell_spec(str(card["name"]))
		if spec.is_empty():
			return {"ok": false, "reason": "Loitsun vaikutus ei ole vielä tuettu."}
		var target_unit_name: String = ""
		var target_unit_side: int = -1
		if spec.has("target"):
			var t_side := int(target.get("side", 1 - side))
			var t_slot := int(target.get("slot", -1))
			if t_slot < 0 or t_slot >= state["lanes"][target_lane]["units"][t_side].size():
				return {"ok": false, "reason": "Valitse kohdeyksikkö."}
			var tu = state["lanes"][target_lane]["units"][t_side][t_slot]
			if not spell_target_allowed(spec, side, tu, target_lane, cast_lane):
				return {"ok": false, "reason": "Kohde ei ole laillinen tälle loitsulle."}
			if tu != null:
				target_unit_name = str(tu.get("name", ""))
				target_unit_side = t_side
		elif spec.get("kind") == "summon":
			var t_slot := int(target.get("slot", -1))
			if t_slot < 0:
				t_slot = _find_or_grow_slot(target_lane, side)
				target["slot"] = t_slot
			else:
				_ensure_lane_col(target_lane, t_slot + 1)
			if state["lanes"][target_lane]["units"][side][t_slot] != null:
				return {"ok": false, "reason": "Valitse oma tyhjä paikka kutsulle."}

		_spend_mana_for_card(side, check_lane, card)
		player["hand"].remove_at(hand_idx)
		player["discard"].append(ref)
		_apply_spell(side, card, spec, cast_lane, target, events)
		events.push_front({"type": "cast_banner", "side": side, "lane": target_lane if spec.has("target") else cast_lane, "castLane": cast_lane, "card": str(card["name"]), "ctype": "Spell", "color": str(card.get("color", "None")), "mana": base_mana_cost(card), "fi": spell_short_fi(str(card["name"])), "targetName": target_unit_name, "targetSide": target_unit_side})
		_log("%s käytti loitsun %s." % ["Sinä" if side == 1 else "Vastustaja", card["name"]])
	else:
		return {"ok": false, "reason": "Tätä korttityyppiä ei voi pelata."}

	if str(card.get("color", "")) == "Blue":
		_trigger_spell_mana(side)
	elif str(card.get("color", "")) == "Black":
		for l in state["lanes"]:
			for u in l["units"][side]:
				if u != null and u["name"] == "Storm Spirit":
					u["temporaryAttack"] = int(u.get("temporaryAttack", 0)) + 2
					u["temporaryAttackUntil"] = int(state["round"])
	_trigger_improvement_card_triggers(side, check_lane, str(card.get("color", "")), ctype, events)
	if ctype == "Spell":
		_trigger_spell_passives(side, str(card["name"]), str(card.get("color", "")))
		if str(card["name"]) == "Enough Magic!" and state["phase"] != "finished":
			state["passes"] = 2
			var cevents := resolve_combat()
			return {"ok": true, "events": events, "combatStarted": true, "combatEvents": cevents}

	state["passes"] = 0
	if state["phase"] != "finished":
		state["turn"] = 1 - side
	return {"ok": true, "events": events, "combatStarted": false}

func _apply_unit_buff(u: Dictionary, spec: Dictionary) -> void:
	var r_now: int = int(state["round"])
	if spec.has("attack"):
		u["attackBonus"] += int(spec["attack"])
	if spec.has("tempAttack"):
		u["temporaryAttack"] = int(u.get("temporaryAttack", 0)) + int(spec["tempAttack"])
		u["temporaryAttackUntil"] = r_now
	if spec.get("grantFirstStrike", false):
		u["firstStrike"] = true
	if spec.get("grantDivineShield", false):
		u["divineShield"] = true
	if spec.has("armor"):
		var arm_d: int = int(spec["armor"])
		if spec.get("temporary", false):
			u["tempArmor"] = int(u.get("tempArmor", 0)) + arm_d
			u["tempArmorUntil"] = r_now
		else:
			u["armor"] += arm_d
			u["maxArmor"] = maxi(0, int(u["maxArmor"]) + arm_d)
	if spec.has("health"):
		var h_d: int = int(spec["health"])
		u["maxHp"] += h_d
		u["healthBonus"] += h_d
		u["hp"] += h_d
	if spec.has("heal"):
		u["hp"] = mini(int(u["maxHp"]), int(u["hp"]) + int(spec["heal"]))
	if spec.has("cleave"):
		u["cleave"] = int(u.get("cleave", 0)) + int(spec["cleave"])
	if spec.has("retaliate"):
		u["retaliate"] = int(u.get("retaliate", 0)) + int(spec["retaliate"])
	if spec.has("retaliateTemp"):
		u["retaliateTemp"] = int(u.get("retaliateTemp", 0)) + int(spec["retaliateTemp"])
		u["retaliateTempUntil"] = r_now
	if spec.has("regen"):
		u["regen"] = int(u.get("regen", 0)) + int(spec["regen"])
	if spec.get("cleanse", false):
		u["stunned"] = false
		u["disarmed"] = false
		u["poisoned"] = 0
	if spec.get("immune", false):
		u["immuneUntil"] = r_now
	if spec.has("siege"):
		u["siege"] = int(u.get("siege", 0)) + int(spec["siege"])

func _on_creep_played(side: int, lane: int, _slot: int, unit: Dictionary, events: Array) -> void:
	var cnm: String = str(unit.get("name", ""))
	if cnm == "Oglodi Vandal":
		_damage_structure(1 - side, lane, 4, side, events)
	elif cnm == "Roseleaf Rejuvenator":
		_heal_structure(side, lane, 7)
	elif cnm == "Champion of the Ancient":
		var ecnt: int = 0
		for eu in state["lanes"][lane]["units"][1 - side]:
			if eu != null:
				ecnt += 1
		if ecnt > 0:
			unit["attackBonus"] += ecnt
			unit["healthBonus"] += ecnt
			unit["maxHp"] += ecnt
			unit["hp"] += ecnt
			unit["cleave"] = int(unit.get("cleave", 0)) + ecnt
	elif cnm == "Smeevil Blacksmith" or cnm == "Smeevil Armsmaster":
		var heroes: Array = []
		for l in state["lanes"]:
			for a in l["units"][side]:
				if a != null and bool(a.get("isHero", false)):
					heroes.append(a)
		if not heroes.is_empty():
			var h: Dictionary = heroes[rng.randi_range(0, heroes.size() - 1)]
			if cnm == "Smeevil Blacksmith":
				h["armor"] += 1
				h["maxArmor"] += 1
			else:
				h["attackBonus"] += 2

func _apply_spell(side: int, card: Dictionary, spec: Dictionary, cast_lane: int, target: Dictionary, events: Array) -> void:
	var enemy := 1 - side
	var player: Dictionary = state["players"][side]
	var kind := str(spec.get("kind", ""))
	var t_lane := int(target.get("lane", cast_lane))
	var col := str(card.get("color", "Blue"))
	var r_now: int = int(state["round"])

	if kind == "towerDamage" or kind == "towerDraw":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": -1, "color": col, "label": "-%d Torni" % int(spec["amount"])})
		_damage_structure(enemy, cast_lane, int(spec["amount"]), side, events)
		if spec.has("draw"):
			_draw(player, int(spec["draw"]))
	elif kind == "towerHeal":
		var amt := int(spec["amount"])
		_heal_structure(side, cast_lane, amt)
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": -1, "color": col, "label": "+%d Torni" % amt})
	elif kind == "draw":
		_draw(player, int(spec["count"]))
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": -1, "color": col, "label": "+%d korttia" % int(spec["count"])})
	elif kind == "gainGold":
		if spec.get("doubleGold", false):
			player["gold"] = int(player["gold"]) * 2
		else:
			player["gold"] = int(player["gold"]) + int(spec.get("amount", 5))
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": -1, "color": "Yellow", "label": "Kultaa %dg" % int(player["gold"])})
	elif kind == "gainMana":
		state["mana"][side] = int(state["mana"][side]) + int(spec.get("amount", 3))
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": -1, "color": col, "label": "+%d Mana" % int(spec.get("amount", 3))})
	elif kind == "manaDrain":
		var amt_m: int = int(spec.get("amount", 2))
		state["mana"][enemy] = maxi(0, int(state["mana"][enemy]) - amt_m)
		state["mana"][side] = int(state["mana"][side]) + amt_m
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": -1, "color": col, "label": "+%d Mana" % amt_m})
	elif kind == "lodestone":
		var arm_sum: int = 0
		var erow_l: Array = state["lanes"][cast_lane]["units"][enemy]
		for si in range(erow_l.size()):
			var eu = erow_l[si]
			if eu != null:
				arm_sum += maxi(0, unit_armor(eu, cast_lane, enemy, si))
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": -1, "color": col, "label": "-%d Torni" % arm_sum})
		_damage_structure(enemy, cast_lane, arm_sum, side, events)
	elif kind == "damage" or kind == "condemnTarget":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var u = state["lanes"][t_lane]["units"][t_side][t_slot]
		if u != null:
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": str(card["name"])})
			if kind == "condemnTarget":
				_kill_unit(t_lane, t_side, t_slot, u, events)
			else:
				_hit_unit(t_lane, t_side, t_slot, int(spec["amount"]), spec.get("piercing", false), events)
				var surv = state["lanes"][t_lane]["units"][t_side][t_slot]
				if surv != null:
					if spec.get("disarm", false): surv["disarmed"] = true
					if spec.get("stun", false): surv["stunned"] = true
	elif kind == "buff" or kind == "drawBuff":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var u = state["lanes"][t_lane]["units"][t_side][t_slot]
		if u != null:
			_apply_unit_buff(u, spec)
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": str(spec.get("fi", card["name"]))})
			events.append({"type": "buff", "lane": t_lane, "side": t_side, "slot": t_slot})
		if spec.has("draw"):
			_draw(player, int(spec["draw"]))
	elif kind == "track":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var u = state["lanes"][t_lane]["units"][t_side][t_slot]
		if u != null:
			u["bounty"] = int(u.get("bounty", 0)) + int(spec.get("bounty", 10))
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "+10g Palkkio"})
	elif kind == "rendArmor":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var u = state["lanes"][t_lane]["units"][t_side][t_slot]
		if u != null:
			u["armor"] = 0
			u["maxArmor"] = 0
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Panssari pois!"})
			_hit_unit(t_lane, t_side, t_slot, 2, true, events)
	elif kind == "viperStrike":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var u = state["lanes"][t_lane]["units"][t_side][t_slot]
		if u != null:
			u["poisoned"] = int(u.get("poisoned", 0)) + 2
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Myrkky!"})
			_hit_unit(t_lane, t_side, t_slot, int(spec.get("amount", 3)), true, events)
	elif kind == "astral":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var u = state["lanes"][t_lane]["units"][t_side][t_slot]
		if u != null:
			if int(u["owner"]) == side:
				u["immuneUntil"] = r_now
				u["hp"] = mini(int(u["maxHp"]), int(u["hp"]) + 4)
				events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Suoja +4 HP"})
			else:
				u["stunned"] = true
				events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Tainnutus!"})
	elif kind == "ballLightning":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Ball Lightning"})
		_hit_unit(t_lane, t_side, t_slot, int(spec.get("amount", 3)), true, events)
		var arow_bl: Array = state["lanes"][cast_lane]["units"][side]
		for si in range(arow_bl.size()):
			var au = arow_bl[si]
			if au != null and bool(au.get("isHero", false)):
				au["temporaryAttack"] = int(au.get("temporaryAttack", 0)) + 3
				au["temporaryAttackUntil"] = r_now
				break
	elif kind == "chainFrost":
		var t_side := int(target["side"])
		var cur_slot := int(target["slot"])
		var hits: int = 1 + int(spec.get("bounces", 4))
		var dmg_cf: int = int(spec.get("amount", 3))
		events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": cur_slot, "color": col, "label": "Chain Frost"})
		var cf_row: Array = state["lanes"][t_lane]["units"][t_side]
		for _b in range(hits):
			var target_u = cf_row[cur_slot] if cur_slot < cf_row.size() else null
			if target_u != null:
				_hit_unit(t_lane, t_side, cur_slot, dmg_cf, false, events)
			var nbrs: Array = []
			for cand in [cur_slot - 1, cur_slot + 1]:
				if cand >= 0 and cand < cf_row.size() and cf_row[cand] != null:
					nbrs.append(cand)
			if nbrs.is_empty():
				for any_s in range(cf_row.size()):
					if cf_row[any_s] != null:
						nbrs.append(any_s)
			if nbrs.is_empty():
				break
			cur_slot = int(nbrs[rng.randi_range(0, nbrs.size() - 1)])
	elif kind == "mysticFlare":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var mf_row: Array = state["lanes"][t_lane]["units"][t_side]
		var targets_mf: Array = []
		for cand in [t_slot - 1, t_slot, t_slot + 1]:
			if cand >= 0 and cand < mf_row.size() and mf_row[cand] != null:
				targets_mf.append(cand)
		if not targets_mf.is_empty():
			var split_dmg: int = maxi(2, int(round(float(spec.get("amount", 12)) / float(targets_mf.size()))))
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Mystic Flare"})
			for ts in targets_mf:
				_hit_unit(t_lane, t_side, int(ts), split_dmg, false, events)
	elif kind == "aoeNeighbors" or kind == "whirlingDeath":
		var t_slot := int(target["slot"])
		var erow_an: Array = state["lanes"][t_lane]["units"][enemy]
		events.append({"type": "spell_vfx", "lane": t_lane, "side": enemy, "slot": t_slot, "color": col, "label": str(card["name"])})
		var amt_n: int = int(spec.get("amount", 3))
		var pierc: bool = bool(spec.get("piercing", false))
		for ns in [t_slot - 1, t_slot, t_slot + 1]:
			if ns >= 0 and ns < erow_an.size() and erow_an[ns] != null:
				_hit_unit(t_lane, enemy, ns, amt_n, pierc, events)
				if kind == "whirlingDeath":
					var surv = erow_an[ns]
					if surv != null:
						surv["temporaryAttack"] = int(surv.get("temporaryAttack", 0)) - 2
						surv["temporaryAttackUntil"] = r_now
	elif kind == "berserkersCall":
		var h_slot := int(target["slot"])
		var hu = state["lanes"][t_lane]["units"][side][h_slot]
		if hu != null:
			var h_atk: int = unit_attack(hu, t_lane, side, h_slot)
			var erow_bc: Array = state["lanes"][t_lane]["units"][enemy]
			events.append({"type": "spell_vfx", "lane": t_lane, "side": side, "slot": h_slot, "color": col, "label": "Berserker's Call!"})
			for ns in [h_slot - 1, h_slot, h_slot + 1]:
				if ns >= 0 and ns < erow_bc.size() and erow_bc[ns] != null:
					_hit_unit(t_lane, enemy, ns, h_atk, false, events)
	elif kind == "duel":
		var e_slot := int(target["slot"])
		var eu = state["lanes"][t_lane]["units"][enemy][e_slot]
		var champion = null
		var c_slot := -1
		var arow_d: Array = state["lanes"][t_lane]["units"][side]
		for si in range(arow_d.size()):
			var au = arow_d[si]
			if au != null and bool(au.get("isHero", false)):
				champion = au
				c_slot = si
				if str(au.get("color", "")) == "Red":
					break
		if eu != null and champion != null:
			var c_atk: int = unit_attack(champion, t_lane, side, c_slot)
			var e_atk: int = unit_attack(eu, t_lane, enemy, e_slot)
			events.append({"type": "spell_vfx", "lane": t_lane, "side": enemy, "slot": e_slot, "color": col, "label": "Kaksintaistelu!"})
			_hit_unit(t_lane, enemy, e_slot, c_atk, false, events)
			if state["lanes"][t_lane]["units"][enemy][e_slot] != null or bool(champion.get("firstStrike", false)) == false:
				_hit_unit(t_lane, side, c_slot, e_atk, false, events)
	elif kind == "wintersCurse":
		var t_slot := int(target["slot"])
		var erow_wc: Array = state["lanes"][t_lane]["units"][enemy]
		var tu = erow_wc[t_slot]
		if tu != null:
			tu["disarmed"] = true
			var combined: int = 0
			for ns in [t_slot - 1, t_slot + 1]:
				if ns >= 0 and ns < erow_wc.size() and erow_wc[ns] != null:
					combined += unit_attack(erow_wc[ns], t_lane, enemy, ns)
			events.append({"type": "spell_vfx", "lane": t_lane, "side": enemy, "slot": t_slot, "color": col, "label": "Winter's Curse"})
			if combined > 0:
				_hit_unit(t_lane, enemy, t_slot, combined, false, events)
	elif kind == "stealStrength":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var eu = state["lanes"][t_lane]["units"][t_side][t_slot]
		var amt_s: int = int(spec.get("amount", 4))
		if eu != null:
			eu["temporaryAttack"] = int(eu.get("temporaryAttack", 0)) - amt_s
			eu["temporaryAttackUntil"] = r_now
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "-%d ATK" % amt_s})
		var arow_ss: Array = state["lanes"][t_lane]["units"][side]
		for si in range(arow_ss.size()):
			var au = arow_ss[si]
			if au != null:
				au["temporaryAttack"] = int(au.get("temporaryAttack", 0)) + amt_s
				au["temporaryAttackUntil"] = r_now
				events.append({"type": "buff", "lane": t_lane, "side": side, "slot": si})
				break
	elif kind == "echoSlam":
		var erow_es: Array = state["lanes"][cast_lane]["units"][enemy]
		var enemy_count: int = 0
		for si in range(erow_es.size()):
			if erow_es[si] != null:
				enemy_count += 1
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "Echo Slam (%d)" % enemy_count})
		for si in range(erow_es.size()):
			if erow_es[si] != null:
				_hit_unit(cast_lane, enemy, si, enemy_count, false, events)
	elif kind == "preyWeak":
		var damaged_cnt: int = 0
		for ow in [0, 1]:
			for u in state["lanes"][cast_lane]["units"][ow]:
				if u != null and int(u["hp"]) < int(u["maxHp"]):
					damaged_cnt += 1
		for _pwi in range(maxi(1, damaged_cnt)):
			var si: int = _find_or_grow_slot(cast_lane, side)
			state["lanes"][cast_lane]["units"][side][si] = _make_unit("Hound of War", side)
			events.append({"type": "spawn", "lane": cast_lane, "side": side, "slot": si})
	elif kind == "eclipse":
		var charges: int = maxi(1, int(state.get("eclipseCharges", [1, 1])[side]))
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "Eclipse ×%d" % charges})
		var erow_ec: Array = state["lanes"][cast_lane]["units"][enemy]
		for _c in range(charges):
			var cands: Array = []
			for si in range(erow_ec.size()):
				if erow_ec[si] != null:
					cands.append(si)
			if cands.is_empty():
				_damage_structure(enemy, cast_lane, 3, side, events)
			else:
				var rs: int = int(cands[rng.randi_range(0, cands.size() - 1)])
				_hit_unit(cast_lane, enemy, rs, 3, true, events)
		state["eclipseCharges"][side] = 1
	elif kind == "gust":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "Gust!"})
		for eu in state["lanes"][cast_lane]["units"][enemy]:
			if eu != null and bool(eu.get("isHero", false)):
				eu["stunned"] = true
				eu["disarmed"] = true
	elif kind == "handOfGod":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": 2, "color": col, "label": "Hand of God"})
		var arow_hog: Array = state["lanes"][cast_lane]["units"][side]
		for si in range(arow_hog.size()):
			var au = arow_hog[si]
			if au != null:
				au["hp"] = int(au["maxHp"])
				au["immuneUntil"] = r_now
				events.append({"type": "buff", "lane": cast_lane, "side": side, "slot": si})
	elif kind == "buffAlliesLane":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": 2, "color": col, "label": str(card["name"])})
		var arow_ba: Array = state["lanes"][cast_lane]["units"][side]
		for si in range(arow_ba.size()):
			var au = arow_ba[si]
			if au == null:
				continue
			if spec.get("heroesOnly", false) and not bool(au.get("isHero", false)):
				continue
			if spec.has("cleaveTemp"):
				au["cleaveTemp"] = int(au.get("cleaveTemp", 0)) + int(spec["cleaveTemp"])
				au["cleaveTempUntil"] = r_now
			if spec.get("immune", false):
				au["immuneUntil"] = r_now
			if spec.has("siege"):
				au["siege"] = int(au.get("siege", 0)) + int(spec["siege"])
			_apply_unit_buff(au, spec)
			events.append({"type": "buff", "lane": cast_lane, "side": side, "slot": si})
	elif kind == "timeOfTriumph":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": 2, "color": col, "label": "Time of Triumph!"})
		var arow_tt: Array = state["lanes"][cast_lane]["units"][side]
		for si in range(arow_tt.size()):
			var au = arow_tt[si]
			if au != null and bool(au.get("isHero", false)):
				au["attackBonus"] += 4
				au["armor"] += 4
				au["maxArmor"] += 4
				au["hp"] += 4
				au["maxHp"] += 4
				au["healthBonus"] += 4
				au["cleave"] = int(au.get("cleave", 0)) + 4
				au["retaliate"] = int(au.get("retaliate", 0)) + 4
				events.append({"type": "buff", "lane": cast_lane, "side": side, "slot": si})
	elif kind == "summon":
		var s0 := int(target.get("slot", 2))
		var pref_sum: Array = [s0, s0 - 1, s0 + 1, s0 - 2, s0 + 2]
		var need_cnt: int = int(spec["count"])
		var uname: String = str(spec["unit"])
		var spawn_hero: bool = (uname == "Meepo")
		for _sc in range(need_cnt):
			var idx: int = _find_or_grow_slot(t_lane, side, pref_sum)
			state["lanes"][t_lane]["units"][side][idx] = _make_unit(uname, side, spawn_hero)
			events.append({"type": "spawn", "lane": t_lane, "side": side, "slot": idx})
	elif kind == "condemnAll":
		var lanes_arr := [0, 1, 2] if spec.get("crossLane", false) else [cast_lane]
		for l in lanes_arr:
			events.append({"type": "spell_vfx", "lane": l, "side": enemy, "slot": 2, "color": col, "label": "Tuho!"})
			for ow in [0, 1]:
				var row_ca: Array = state["lanes"][l]["units"][ow]
				for idx in range(row_ca.size()):
					var u = row_ca[idx]
					if u != null:
						_kill_unit(l, ow, idx, u, events)
	elif kind == "damageAll":
		var lanes_arr := [0, 1, 2] if spec.get("crossLane", false) else [cast_lane]
		var owners := [0, 1] if spec.get("scope", "") == "laneAll" else [enemy]
		for l in lanes_arr:
			events.append({"type": "spell_vfx", "lane": l, "side": enemy, "slot": 2, "color": col, "label": str(card["name"])})
			for ow in owners:
				var row_da: Array = state["lanes"][l]["units"][ow]
				for idx in range(row_da.size()):
					var u = row_da[idx]
					if u == null:
						continue
					if spec.get("scope", "") == "enemyHeroes" and not u.get("isHero", false):
						continue
					if spec.get("scope", "") == "enemyCreeps" and u.get("isHero", false):
						continue
					_hit_unit(l, ow, idx, int(spec["amount"]), spec.get("piercing", false), events)
	elif kind == "fogOfWar":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "Sumu!"})
		for eu in state["lanes"][cast_lane]["units"][enemy]:
			if eu != null and rng.randf() < 0.5:
				eu["disarmed"] = true
	elif kind == "remoteDetonation":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "Räjähdys!"})
		var n_rd: int = lane_cols(cast_lane)
		for idx in range(n_rd):
			if state["lanes"][cast_lane]["units"][side][idx] == null and state["lanes"][cast_lane]["units"][enemy][idx] != null:
				_hit_unit(cast_lane, enemy, idx, int(spec.get("amount", 5)), false, events)
	elif kind == "rollingStorm":
		for l in range(3):
			events.append({"type": "spell_vfx", "lane": l, "side": enemy, "slot": -1, "color": col, "label": "-%d Torni" % int(spec.get("amount", 2))})
			_damage_structure(enemy, l, int(spec.get("amount", 2)), side, events)
	elif kind == "debuffEnemiesLane":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "-%d ATK" % int(spec.get("amount", 2))})
		for eu in state["lanes"][cast_lane]["units"][enemy]:
			if eu != null and bool(eu.get("isHero", false)):
				eu["attackDebuff"] += int(spec.get("amount", 2))
	elif kind == "friendlyFire":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var amt_ff: int = int(spec.get("amount", 5))
		var row_ff: Array = state["lanes"][t_lane]["units"][t_side]
		events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Friendly Fire"})
		_hit_unit(t_lane, t_side, t_slot, amt_ff, false, events)
		for ns in [t_slot - 1, t_slot + 1]:
			if ns >= 0 and ns < row_ff.size() and row_ff[ns] != null:
				_hit_unit(t_lane, t_side, ns, amt_ff, false, events)
				break
	elif kind == "moveRandomLane":
		var t_side := int(target["side"])
		var t_slot := int(target["slot"])
		var tu = state["lanes"][t_lane]["units"][t_side][t_slot]
		if tu != null:
			var other_lanes: Array = [(t_lane + 1) % 3, (t_lane + 2) % 3]
			_shuffle_arr(other_lanes)
			var ol: int = int(other_lanes[0])
			var dst: int = _find_or_grow_slot(ol, t_side)
			state["lanes"][t_lane]["units"][t_side][t_slot] = null
			state["lanes"][ol]["units"][t_side][dst] = tu
			events.append({"type": "spell_vfx", "lane": t_lane, "side": t_side, "slot": t_slot, "color": col, "label": "Siirretty!"})
			events.append({"type": "spawn", "lane": ol, "side": t_side, "slot": dst})
	elif kind == "drawDamageAllies":
		_draw(player, int(spec["draw"]))
		for l in range(3):
			var row_dda: Array = state["lanes"][l]["units"][side]
			for idx in range(row_dda.size()):
				if row_dda[idx] != null:
					_hit_unit(l, side, idx, int(spec["amount"]), false, events)
	elif kind == "corrosiveMist":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "-2 Panssari"})
		for eu in state["lanes"][cast_lane]["units"][enemy]:
			if eu != null:
				eu["armor"] = maxi(-2, int(eu["armor"]) - 2)
				eu["maxArmor"] = maxi(-2, int(eu["maxArmor"]) - 2)
	elif kind == "dirtyDeeds":
		var imp_cnt: int = state["lanes"][cast_lane]["improvements"][enemy].size()
		var td_dd: int = 3 + imp_cnt * 3
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": -1, "color": col, "label": "-%d Torni" % td_dd})
		_damage_structure(enemy, cast_lane, td_dd, side, events)
	elif kind == "treasureTimeWarp":
		_draw(player, int(spec.get("draw", 3)))
		state["mana"][side] = int(state["mana"][side]) + int(spec.get("mana", 2))
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": 2, "color": "Blue", "label": "Aikavääristymä!"})
	elif kind == "treasureHeart":
		_heal_structure(side, cast_lane, int(spec.get("towerHeal", 10)))
		var uheal: int = int(spec.get("unitHeal", 6))
		var arow_th: Array = state["lanes"][cast_lane]["units"][side]
		for hi in range(arow_th.size()):
			var au = arow_th[hi]
			if au != null:
				au["hp"] = mini(int(au["maxHp"]), int(au["hp"]) + uheal)
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": 2, "color": "Green", "label": "+%d Torni" % int(spec.get("towerHeal", 10))})
	elif kind == "raze":
		state["lanes"][cast_lane]["improvements"][enemy].clear()
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": -1, "color": col, "label": "Parannukset pois!"})
	elif kind == "sabotage":
		var rl: int = rng.randi_range(0, 2)
		events.append({"type": "spell_vfx", "lane": rl, "side": enemy, "slot": -1, "color": col, "label": "-%d Torni" % int(spec.get("amount", 6))})
		_damage_structure(enemy, rl, int(spec.get("amount", 6)), side, events)
	elif kind == "lockHand":
		var amt_l: int = int(spec.get("amount", 2))
		state["mana"][enemy] = maxi(0, int(state["mana"][enemy]) - amt_l)
		if spec.has("draw"):
			_draw(player, int(spec["draw"]))
		if spec.get("stunStrongest", false):
			var best_s: int = -1
			var best_a: int = -1
			var erow_lh: Array = state["lanes"][cast_lane]["units"][enemy]
			for si in range(erow_lh.size()):
				var eu = erow_lh[si]
				if eu != null:
					var ua: int = unit_attack(eu, cast_lane, enemy, si)
					if ua > best_a:
						best_a = ua
						best_s = si
			if best_s >= 0:
				state["lanes"][cast_lane]["units"][enemy][best_s]["stunned"] = true
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": -1, "color": col, "label": "-%d Mana" % amt_l})
	elif kind == "wrathGold":
		var g_now: int = int(player["gold"])
		var hits_w: int = maxi(1, int(g_now / 5))
		player["gold"] = maxi(0, g_now - hits_w * 5)
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": enemy, "slot": 2, "color": col, "label": "Kultamyrsky ×%d" % hits_w})
		var erow_wg: Array = state["lanes"][cast_lane]["units"][enemy]
		for _hw in range(hits_w):
			var ecands: Array = []
			for si in range(erow_wg.size()):
				if erow_wg[si] != null:
					ecands.append(si)
			if not ecands.is_empty():
				_hit_unit(cast_lane, enemy, int(ecands[rng.randi_range(0, ecands.size() - 1)]), 3, false, events)
			else:
				_damage_structure(enemy, cast_lane, 3, side, events)
	elif kind == "enoughMagic":
		events.append({"type": "spell_vfx", "lane": cast_lane, "side": side, "slot": -1, "color": col, "label": "Taisteluun!"})

func _trigger_improvement_card_triggers(side: int, _lane: int, col_name: String, ctype: String, events: Array) -> void:
	for li in range(3):
		var row: Array = state["lanes"][li]["units"][side]
		if col_name == "Black" and has_improvement(side, li, "Path of the Cunning"):
			for a in row:
				if a != null:
					a["siege"] = int(a.get("siege", 0)) + 1
					break
		if col_name == "Blue" and has_improvement(side, li, "Path of the Wise"):
			var opp_pw: Array = state["lanes"][li]["units"][1 - side]
			for si in range(opp_pw.size()):
				if opp_pw[si] != null:
					_hit_unit(li, 1 - side, si, 1, true, events)
					break
		if col_name == "Green" and has_improvement(side, li, "Path of the Dreamer"):
			_heal_structure(side, li, 3)
		if col_name == "Red" and has_improvement(side, li, "Path of the Bold"):
			for a in row:
				if a != null:
					a["attackBonus"] += 1
					break
		if ctype == "Spell" and has_improvement(1 - side, li, "Nether Ward"):
			_damage_structure(side, li, 3, 1 - side, events)

func _trigger_spell_mana(side: int) -> void:
	for l in state["lanes"]:
		for u in l["units"][side]:
			if u != null and u["name"] == "Outworld Devourer" and rng.randf() < 0.5:
				state["mana"][side] = mini(int(state["maxMana"]), int(state["mana"][side]) + 2)

func _trigger_spell_passives(side: int, card_name: String, color_name: String = "") -> void:
	var dummy_ev: Array = []
	for li in range(3):
		var row: Array = state["lanes"][li]["units"][side]
		var opp_sp: Array = state["lanes"][li]["units"][1 - side]
		for si in range(row.size()):
			var u = row[si]
			if u == null:
				continue
			if u["name"] == "Crystal Maiden":
				state["mana"][side] = mini(int(state["maxMana"]), int(state["mana"][side]) + 2)
			elif color_name == "Blue" and u["name"] == "Ogre Magi" and rng.randf() < 0.25 and state["players"][side]["hand"].size() < 8:
				state["players"][side]["hand"].append({"uid": "c%d" % _next_uid(), "name": card_name, "signatureHero": signature_owner_for_spell(card_name)})
			elif color_name == "Blue" and u["name"] == "Zeus":
				for ni in [si - 1, si, si + 1]:
					if ni >= 0 and ni < opp_sp.size() and opp_sp[ni] != null:
						_hit_unit(li, 1 - side, ni, 1, true, dummy_ev)

func pass_turn(side: int) -> Dictionary:
	if state["phase"] != "action" or int(state["turn"]) != side:
		return {"ok": false}
	state["passes"] += 1
	_log("%s passasi." % ("Sinä" if side == 1 else "Vastustaja"))
	if int(state["passes"]) >= 2:
		var combat_events := resolve_combat()
		return {"ok": true, "combatStarted": true, "events": combat_events}
	state["turn"] = 1 - side
	return {"ok": true, "combatStarted": false}

func run_bot_turn() -> Dictionary:
	if state["phase"] != "action" or int(state["turn"]) != 0:
		return {"acted": false}
	var diff: String = get_difficulty()
	var preview: Dictionary = compute_combat_preview() if diff != "easy" else {}
	var unit_prev: Dictionary = preview.get("units", {})
	var tower_dmg: Array = preview.get("towerDamage", [[0, 0], [0, 0], [0, 0]])
	var bot: Dictionary = state["players"][0]
	var options: Array = []

	for lane in range(3):
		var lane_units_0: Array = state["lanes"][lane]["units"][0]
		var lane_units_1: Array = state["lanes"][lane]["units"][1]
		var enemy_hp_lane: int = int(state["players"][1]["ancients"][lane]) if int(state["players"][1]["ancients"][lane]) >= 0 else int(state["players"][1]["towers"][lane])
		var bot_hp_lane: int = int(bot["ancients"][lane]) if int(bot["ancients"][lane]) >= 0 else int(bot["towers"][lane])
		var incoming_to_bot_tower: int = int(tower_dmg[lane][0]) if lane < tower_dmg.size() else 0

		for ref in bot["hand"]:
			var card: Dictionary = cards_by_name.get(str(ref["name"]), {})
			if card.is_empty():
				continue
			if not can_cast_in_lane(0, lane, card) or not can_afford(0, lane, card):
				continue
			var ctype := str(card.get("type", ""))
			var cost := mana_cost_in_lane(0, lane, card)
			if ctype == "Creep":
				var best_slot := -1
				var best_slot_bonus: int = 0
				var order_s: Array = [2, 1, 3, 0, 4]
				for ex in range(5, lane_units_0.size()):
					order_s.append(ex)
				for s in order_s:
					if s < lane_units_0.size() and lane_units_0[s] == null:
						var opp = lane_units_1[s] if s < lane_units_1.size() else null
						var s_bonus: int = 0
						if opp != null:
							s_bonus = 4 if diff == "hard" else 3
							if diff != "easy":
								var o_atk: int = unit_attack(opp, lane, 1, s)
								s_bonus += mini(6 if diff == "hard" else 4, o_atk)
						if s_bonus > best_slot_bonus or best_slot < 0:
							best_slot = s
							best_slot_bonus = s_bonus
							if diff == "easy":
								break
				if best_slot < 0:
					best_slot = lane_units_0.size()
				var syn_bonus: int = 2 if (diff != "easy" and has_hero_color_in_lane(0, lane, str(card.get("color", "None")))) else 0
				var threat_bonus: int = 3 if (diff != "easy" and incoming_to_bot_tower >= 6) else 0
				options.append({"ref": ref, "lane": lane, "target": {"lane": lane, "slot": best_slot}, "score": cost + 2 + syn_bonus + best_slot_bonus + threat_bonus})
			elif ctype == "Spell":
				var spec := get_spell_spec(str(card["name"]))
				if spec.is_empty():
					continue
				if spec.has("target"):
					var t := _bot_find_spell_target(spec, lane, 0, diff, unit_prev)
					if not t.is_empty():
						var tgt_score: int = int(t.get("bonusScore", 3))
						if diff == "hard" and tgt_score < -2:
							continue
						options.append({"ref": ref, "lane": lane, "target": {"lane": t["lane"], "side": t["side"], "slot": t["slot"]}, "score": cost + tgt_score})
				elif spec.get("kind") == "summon":
					var idx: int = lane_units_0.find(null)
					if idx < 0:
						idx = lane_units_0.size()
					var sum_score: int = cost + 3
					if diff == "hard" and incoming_to_bot_tower >= 6:
						sum_score += 5
					options.append({"ref": ref, "lane": lane, "target": {"lane": lane, "slot": idx}, "score": sum_score})
				else:
					var non_tgt_score: int = cost + 2
					var skind: String = str(spec.get("kind", ""))
					if diff != "easy":
						if skind == "towerDamage" or skind == "towerDraw":
							var td: int = int(spec.get("amount", 0))
							var projected: int = int(tower_dmg[lane][1]) if lane < tower_dmg.size() else 0
							if td >= enemy_hp_lane or (diff == "hard" and td + projected >= enemy_hp_lane):
								non_tgt_score += 40
							else:
								non_tgt_score += td
						elif skind == "towerHeal":
							var dmg_taken: int = (80 if int(bot["ancients"][lane]) >= 0 else 40) - bot_hp_lane
							if dmg_taken <= 2 and incoming_to_bot_tower <= 3:
								non_tgt_score = -5 if diff == "hard" else 1
							else:
								non_tgt_score += mini(14, dmg_taken + incoming_to_bot_tower)
						elif skind == "condemnAll":
							var enemy_val: int = 0
							var bot_val: int = 0
							var n_cols: int = lane_cols(lane)
							for si in range(n_cols):
								var eu = lane_units_1[si]
								if eu != null:
									enemy_val += unit_attack(eu, lane, 1, si) + int(eu["hp"]) + (8 if eu.get("isHero", false) else 0)
								var bu = lane_units_0[si]
								if bu != null:
									bot_val += unit_attack(bu, lane, 0, si) + int(bu["hp"]) + (8 if bu.get("isHero", false) else 0)
							if enemy_val <= bot_val + 4:
								non_tgt_score = -10 if diff == "hard" else 0
							else:
								non_tgt_score += (enemy_val - bot_val)
						elif skind == "draw":
							var hand_sz: int = int(bot["hand"].size())
							non_tgt_score += 8 if hand_sz <= 3 else (4 if hand_sz <= 5 else 1)
						elif skind == "gust" or skind == "echoSlam" or skind == "eclipse" or skind == "fogOfWar" or skind == "remoteDetonation" or skind == "debuffEnemiesLane":
							var ecnt: int = 0
							for si in range(lane_units_1.size()):
								var eu = lane_units_1[si]
								if eu != null and ((skind != "gust" and skind != "debuffEnemiesLane") or bool(eu.get("isHero", false))):
									if skind != "remoteDetonation" or lane_units_0[si] == null:
										ecnt += 1
							non_tgt_score = -4 if ecnt == 0 else (cost + ecnt * 4)
						elif skind == "rollingStorm":
							non_tgt_score = cost + 6
						elif skind == "handOfGod" or skind == "buffAlliesLane" or skind == "timeOfTriumph":
							var acnt: int = 0
							for au in lane_units_0:
								if au != null:
									acnt += 1
							non_tgt_score = -4 if acnt == 0 else (cost + acnt * 3)
						elif skind == "lodestone":
							var arm_tot: int = 0
							for si in range(lane_units_1.size()):
								var eu = lane_units_1[si]
								if eu != null:
									arm_tot += maxi(0, unit_armor(eu, lane, 1, si))
							non_tgt_score = -2 if arm_tot <= 1 else (cost + arm_tot * 2)
					if diff == "hard" and non_tgt_score < 2:
						continue
					options.append({"ref": ref, "lane": lane, "target": {}, "score": non_tgt_score})
			elif ctype == "Improvement":
				var imp_sp := get_improvement_spec(str(card["name"]))
				if not imp_sp.is_empty():
					var i_score: int = cost + 3
					if diff == "hard":
						i_score += (3 if lane_units_0.count(null) < 4 else 1)
					options.append({"ref": ref, "lane": lane, "target": {"lane": lane}, "score": i_score})

	if not options.is_empty():
		options.sort_custom(func(a, b): return int(a["score"]) > int(b["score"]))
		if diff == "hard":
			var best: Dictionary = options[0]
			if int(best["score"]) > 0:
				var res_h := play_card(0, str(best["ref"]["uid"]), int(best["lane"]), best["target"])
				return {"acted": true, "passed": false, "lane": best["lane"], "cardName": best["ref"]["name"], "events": res_h.get("events", []), "combatStarted": res_h.get("combatStarted", false), "combatEvents": res_h.get("combatEvents", [])}
		else:
			var spread: int = 4 if diff == "easy" else 0
			if diff == "normal" and options.size() > 1 and int(options[0]["score"]) - int(options[1]["score"]) <= 1:
				spread = 1
			var pick: Dictionary = options[rng.randi_range(0, mini(spread, options.size() - 1))]
			if diff == "normal" and int(pick["score"]) < 1:
				pass
			else:
				var res := play_card(0, str(pick["ref"]["uid"]), int(pick["lane"]), pick["target"])
				return {"acted": true, "passed": false, "lane": pick["lane"], "cardName": pick["ref"]["name"], "events": res.get("events", []), "combatStarted": res.get("combatStarted", false), "combatEvents": res.get("combatEvents", [])}

	var pass_res := pass_turn(0)
	return {"acted": true, "passed": true, "combatStarted": pass_res.get("combatStarted", false), "events": pass_res.get("events", [])}

func _bot_find_spell_target(spec: Dictionary, cast_lane: int, side: int, diff: String = "normal", unit_prev: Dictionary = {}) -> Dictionary:
	var lanes_arr := [0, 1, 2] if spec.get("crossLane", false) else [cast_lane]
	var skind: String = str(spec.get("kind", ""))
	var tgt_type: String = str(spec.get("target", ""))
	var is_harmful: bool = (tgt_type == "enemyUnit" or tgt_type == "enemyHero" or tgt_type == "enemyCreep" or int(spec.get("armor", 0)) < 0 or int(spec.get("attack", 0)) < 0 or ["damage", "condemnTarget", "chainFrost", "wintersCurse", "mysticFlare", "astral", "viperStrike", "duel", "rendArmor", "track", "ballLightning", "stealStrength", "friendlyFire", "moveRandomLane"].has(skind))
	var best := {}
	var best_score: int = -999

	for l in lanes_arr:
		for s in [0, 1]:
			for idx in range(state["lanes"][l]["units"][s].size()):
				var u = state["lanes"][l]["units"][s][idx]
				if not spell_target_allowed(spec, side, u, l, cast_lane):
					continue
				if diff == "easy":
					return {"lane": l, "side": s, "slot": idx, "bonusScore": 2}
				var is_enemy: bool = (int(u["owner"]) != side)
				var is_hero: bool = bool(u.get("isHero", false))
				var u_atk: int = unit_attack(u, l, s, idx)
				var u_hp: int = int(u["hp"])
				var u_arm: int = unit_armor(u, l, s, idx)
				var up: Dictionary = unit_prev.get(str(u.get("uid", "")), {})
				var dies_anyway: bool = bool(up.get("dies", false))
				var sc: int = 0
				if skind == "berserkersCall" or skind == "whirlingDeath" or skind == "aoeNeighbors":
					if is_enemy:
						sc = -50
					else:
						var opp_cnt: int = 0
						var erow_b: Array = state["lanes"][l]["units"][1 - side]
						for ni in [idx - 1, idx, idx + 1]:
							if ni >= 0 and ni < erow_b.size() and erow_b[ni] != null:
								opp_cnt += 1
						sc = -10 if opp_cnt == 0 else (opp_cnt * 6 + u_atk)
				elif is_harmful:
					if not is_enemy:
						sc = -50
					elif skind == "condemnTarget":
						sc = (18 if is_hero else 10) + u_atk + (0 if not dies_anyway else -6)
					elif skind == "duel":
						var has_hero_here := false
						for au in state["lanes"][l]["units"][side]:
							if au != null and bool(au.get("isHero", false)):
								has_hero_here = true
								break
						sc = -30 if not has_hero_here else ((12 if is_hero else 6) + u_atk - u_hp)
					else:
						var raw_dmg: int = int(spec.get("amount", 4 if skind == "chainFrost" or skind == "mysticFlare" else 3))
						var eff_dmg: int = raw_dmg if spec.get("piercing", false) else maxi(0, raw_dmg - u_arm)
						var kills: bool = (eff_dmg >= u_hp)
						if kills:
							sc = (16 if is_hero else 9) + u_atk
						else:
							sc = mini(eff_dmg, u_hp) + (3 if is_hero else 0)
						if diff == "hard" and dies_anyway:
							sc -= 8
						if spec.get("disarm", false) and not bool(u.get("disarmed", false)):
							sc += u_atk
						if spec.get("stun", false) and not bool(u.get("stunned", false)):
							sc += u_atk
				else:
					# Buff spell
					if is_enemy:
						sc = -50
					else:
						sc = (8 if is_hero else 4) + int(spec.get("attack", 0)) * 2 + int(spec.get("tempAttack", 0)) + int(spec.get("health", 0)) + int(spec.get("armor", 0)) * 2
						if diff == "hard" and dies_anyway:
							var hp_gain: int = int(spec.get("health", 0)) + int(spec.get("armor", 0))
							var inc_dmg: int = int(up.get("incoming", 0))
							if u_hp + hp_gain > inc_dmg - u_arm:
								sc += 12
							else:
								sc -= 6
				if sc > best_score:
					best_score = sc
					best = {"lane": l, "side": s, "slot": idx, "bonusScore": sc}
	return best

func _hit_unit(lane: int, side: int, idx: int, amount: int, piercing: bool, events: Array) -> void:
	var u = state["lanes"][lane]["units"][side][idx]
	if u == null:
		return
	if amount > 0 and bool(u.get("divineShield", false)):
		u["divineShield"] = false
		events.append({"type": "spell_vfx", "lane": lane, "side": side, "slot": idx, "color": "Yellow", "label": "Kilpi rikki!"})
		return
	var dmg := amount if piercing else _apply_armor_damage(u, lane, side, idx, amount)
	u["hp"] -= dmg
	events.append({"type": "damage", "lane": lane, "side": side, "slot": idx, "amount": dmg, "uid": str(u["uid"]), "hpAfter": maxi(0, int(u["hp"]))})
	if int(u["hp"]) <= 0:
		if has_improvement(side, lane, "Cheating Death") and has_hero_color_in_lane(side, lane, "Green") and rng.randf() < 0.5:
			u["hp"] = 1
		else:
			_kill_unit(lane, side, idx, u, events)

func _kill_unit(lane: int, side: int, idx: int, unit: Dictionary, events: Array) -> void:
	state["lanes"][lane]["units"][side][idx] = null
	var bounty_gold: int = (5 if unit.get("isHero", false) else 1) + int(unit.get("bounty", 0))
	for hu in state["lanes"][lane]["units"][1 - side]:
		if hu != null and bool(hu.get("isHero", false)):
			bounty_gold += int(hu.get("poachGold", 0))
	state["players"][1 - side]["gold"] += bounty_gold
	if unit.get("isHero", false):
		for os in [0, 1]:
			if has_improvement(os, lane, "The Omexe Arena"):
				_draw(state["players"][os], 1)
		var return_delay: int = 1 if (bool(unit.get("rapidDeploy", false)) or str(unit.get("name", "")) == "Rix" or (side == 1 and state.get("playerRelics", []).has("swift_boots"))) else 2
		state["players"][side]["heroFountain"].append({
			"name": unit["name"],
			"snapshot": _hero_snapshot(unit)["snapshot"],
			"fromFountain": true,
			"readyRound": int(state["round"]) + return_delay
		})
	# Necrophos Sadist: gains +2 HP and heals +2 when an enemy neighbor dies
	for ns in [idx - 1, idx, idx + 1]:
		if ns >= 0 and ns < state["lanes"][lane]["units"][1 - side].size():
			var n_unit = state["lanes"][lane]["units"][1 - side][ns]
			if n_unit != null and n_unit["name"] == "Necrophos":
				n_unit["maxHp"] += 2
				n_unit["healthBonus"] += 2
				n_unit["hp"] += 2
	events.append({"type": "death", "lane": lane, "side": side, "slot": idx, "name": unit["name"], "uid": str(unit["uid"])})
	_log("%s kuoli kaistalla %d." % [unit["name"], lane + 1])

	if unit["name"] == "Roseleaf Villagers":
		state["lanes"][lane]["units"][side][idx] = _make_unit("Angry Mob", side)
		events.append({"type": "spawn", "lane": lane, "side": side, "slot": idx})

func _heal_structure(side: int, lane: int, amount: int) -> void:
	if amount <= 0:
		return
	var p: Dictionary = state["players"][side]
	if int(p["ancients"][lane]) >= 0:
		p["ancients"][lane] = mini(80, int(p["ancients"][lane]) + amount)
	else:
		p["towers"][lane] = mini(40, int(p["towers"][lane]) + amount)

func _damage_structure(defender: int, lane: int, dmg: int, attacker: int, events: Array, allow_oil: bool = true) -> void:
	var t_arm: int = 1 if has_improvement(defender, lane, "Steel Reinforcement") else 0
	for hu in state["lanes"][lane]["units"][defender]:
		if hu != null and bool(hu.get("isHero", false)):
			t_arm += int(hu.get("towerArmor", 0))
	var eff_dmg: int = dmg - t_arm
	if eff_dmg <= 0 or state["phase"] == "finished":
		return
	state["lanes"][lane]["towerDamaged"][defender] = true
	if allow_oil and has_improvement(defender, lane, "Burning Oil"):
		_damage_structure(attacker, lane, 2, defender, events, false)
	dmg = eff_dmg
	var p: Dictionary = state["players"][defender]
	if int(p["ancients"][lane]) >= 0:
		p["ancients"][lane] = maxi(0, int(p["ancients"][lane]) - dmg)
		events.append({"type": "tower_hit", "lane": lane, "defender": defender, "isAncient": true, "damage": dmg, "hpLeft": p["ancients"][lane]})
		if int(p["ancients"][lane]) == 0:
			state["players"][attacker]["laneWins"] += 1
			events.append({"type": "ancient_destroyed", "lane": lane, "defender": defender})
			_log("Ancient kaistalla %d tuhoutui!" % (lane + 1))
			_check_victory(attacker)
	else:
		p["towers"][lane] = maxi(0, int(p["towers"][lane]) - dmg)
		events.append({"type": "tower_hit", "lane": lane, "defender": defender, "isAncient": false, "damage": dmg, "hpLeft": p["towers"][lane]})
		if int(p["towers"][lane]) == 0:
			p["ancients"][lane] = 80
			state["players"][attacker]["towersDestroyed"] += 1
			events.append({"type": "tower_destroyed", "lane": lane, "defender": defender})
			_log("Torni kaistalla %d tuhoutui! Tilalle ilmestyi 80 HP Ancient." % (lane + 1))
			_check_victory(attacker)

func _check_victory(attacker: int) -> void:
	var p: Dictionary = state["players"][attacker]
	if int(p["towersDestroyed"]) >= 2 or int(p["laneWins"]) > 0:
		state["phase"] = "finished"
		state["winner"] = attacker
		state["message"] = "Voitit ottelun!" if attacker == 1 else "Vastustaja voitti ottelun."

# Non-mutating combat preview ("Oracle Eye")
func compute_combat_preview() -> Dictionary:
	var unit_preview := {} # uid -> {incoming: int, dies: bool}
	var tower_dmg := [[0, 0], [0, 0], [0, 0]] # [lane][defender_side]

	for lane in range(3):
		var rows: Array = state["lanes"][lane]["units"]
		var ncols_p: int = mini(rows[0].size(), rows[1].size())
		var first_strike_dead := {}

		# Pass 0: First Strike units, Pass 1: Regular strikers
		for strike_phase in [0, 1]:
			for side in [0, 1]:
				for i in range(ncols_p):
					var atk_u = rows[side][i]
					if atk_u == null or bool(atk_u.get("stunned", false)) or bool(atk_u.get("disarmed", false)):
						continue
					var is_fs: bool = bool(atk_u.get("firstStrike", false))
					if (strike_phase == 0 and not is_fs) or (strike_phase == 1 and is_fs):
						continue
					if strike_phase == 1 and first_strike_dead.has(str(atk_u["uid"])):
						continue
					var def_u = rows[1 - side][i]
					var atk_val := _effective_combat_attack(atk_u, def_u, lane, side, i)
					var cleave_val := _unit_cleave(atk_u, side, lane)
					var siege_val := _unit_siege(atk_u, side, lane)
					if cleave_val > 0 and atk_val > 0:
						for cs in [i - 1, i + 1]:
							if cs >= 0 and cs < ncols_p and rows[1 - side][cs] != null:
								var c_tgt: Dictionary = rows[1 - side][cs]
								var c_dmg := _apply_armor_damage(c_tgt, lane, 1 - side, cs, cleave_val, false)
								var c_uid := str(c_tgt["uid"])
								var c_in := int(unit_preview.get(c_uid, {}).get("incoming", 0)) + c_dmg
								var c_dies: bool = (c_in >= int(c_tgt["hp"]))
								unit_preview[c_uid] = {"incoming": c_in, "dies": c_dies}
					if bool(atk_u.get("flying", false)) and (def_u == null or not bool(def_u.get("flying", false))):
						tower_dmg[lane][1 - side] += atk_val + siege_val
						continue
					if def_u == null:
						tower_dmg[lane][1 - side] += atk_val + siege_val
					else:
						var dmg := _apply_armor_damage(def_u, lane, 1 - side, i, atk_val, false, bool(atk_u.get("pierce", false)))
						var uid := str(def_u["uid"])
						var prev_in := int(unit_preview.get(uid, {}).get("incoming", 0)) + dmg
						var dies: bool = (prev_in >= int(def_u["hp"])) or (bool(atk_u.get("deathtouch", false)) and dmg > 0)
						unit_preview[uid] = {"incoming": prev_in, "dies": dies}
						var ret_val := _unit_retaliate(def_u)
						if ret_val > 0 and atk_val > 0:
							var r_dmg := _apply_armor_damage(atk_u, lane, side, i, ret_val, false)
							var a_uid := str(atk_u["uid"])
							var a_in := int(unit_preview.get(a_uid, {}).get("incoming", 0)) + r_dmg
							unit_preview[a_uid] = {"incoming": a_in, "dies": a_in >= int(atk_u["hp"])}
						if strike_phase == 0 and dies:
							first_strike_dead[uid] = true
						if siege_val > 0:
							tower_dmg[lane][1 - side] += siege_val
						if dies and (bool(atk_u.get("trample", false)) or bool(def_u.get("feeble", false))):
							tower_dmg[lane][1 - side] += maxi(0, prev_in - int(def_u["hp"]))

	return {"units": unit_preview, "towerDamage": tower_dmg}

func resolve_combat() -> Array:
	state["phase"] = "combat"
	var events: Array = []

	for lane in range(3):
		if state["phase"] == "finished":
			break
		events.append({"type": "lane_focus", "lane": lane})
		var rows: Array = state["lanes"][lane]["units"]
		var ncols_c: int = mini(rows[0].size(), rows[1].size())
		var tower_hits: Array = []
		var deaths: Array = []

		# Two-step combat: Phase 0 = First Strike, Phase 1 = Regular
		for strike_phase in [0, 1]:
			var pending: Array = []
			for side in [0, 1]:
				for i in range(ncols_c):
					var atk_u = rows[side][i]
					if atk_u == null or atk_u.get("stunned", false) or atk_u.get("disarmed", false):
						continue
					var is_fs: bool = atk_u.get("firstStrike", false)
					if (strike_phase == 0 and not is_fs) or (strike_phase == 1 and is_fs):
						continue
					var def_u = rows[1 - side][i]
					var atk_val := _effective_combat_attack(atk_u, def_u, lane, side, i)
					var cleave_val := _unit_cleave(atk_u, side, lane)
					var siege_val := _unit_siege(atk_u, side, lane)
					if cleave_val > 0 and atk_val > 0:
						for cs in [i - 1, i + 1]:
							if cs >= 0 and cs < ncols_c and rows[1 - side][cs] != null:
								pending.append({"lane": lane, "targetSide": 1 - side, "attackerSide": side, "slot": cs, "attackerSlot": i, "target": rows[1 - side][cs], "attacker": atk_u, "raw": cleave_val, "isCleave": true})
					if siege_val > 0:
						tower_hits.append({"defender": 1 - side, "attacker": side, "damage": siege_val, "slot": i})

					# Flying bypasses non-flying ground units directly to the tower
					if atk_u.get("flying", false) and (def_u == null or not def_u.get("flying", false)):
						if atk_val > 0:
							tower_hits.append({"defender": 1 - side, "attacker": side, "damage": atk_val, "slot": i, "lifelink": atk_u.get("lifelink", false)})
						continue

					if def_u == null:
						if atk_val > 0:
							tower_hits.append({"defender": 1 - side, "attacker": side, "damage": atk_val, "slot": i, "lifelink": atk_u.get("lifelink", false)})
					elif atk_val > 0:
						pending.append({"lane": lane, "targetSide": 1 - side, "attackerSide": side, "slot": i, "attackerSlot": i, "target": def_u, "attacker": atk_u, "raw": atk_val, "isCleave": false})

			for hit in pending:
				var tgt: Dictionary = hit["target"]
				var atk_u: Dictionary = hit["attacker"]
				var starting_hp := int(tgt["hp"])
				var dmg := _apply_armor_damage(tgt, lane, hit["targetSide"], hit["slot"], hit["raw"], true, (not bool(hit.get("isCleave", false))) and bool(atk_u.get("pierce", false)))
				tgt["hp"] -= dmg
				if atk_u.get("lifelink", false) and dmg > 0:
					_heal_structure(hit["attackerSide"], lane, dmg)
				if dmg > 0 and str(atk_u.get("name", "")) == "Ursa":
					tgt["armor"] = int(tgt["armor"]) - 1
					tgt["maxArmor"] = int(tgt["maxArmor"]) - 1
				if dmg > 0 and str(tgt.get("name", "")) == "Viper":
					atk_u["attackDebuff"] += 1
				var ret_dmg_done: int = 0
				if not hit.get("isCleave", false):
					var ret_val := _unit_retaliate(tgt)
					if ret_val > 0 and dmg >= 0:
						var rdmg := _apply_armor_damage(atk_u, lane, hit["attackerSide"], int(hit["attackerSlot"]), ret_val, true)
						ret_dmg_done = rdmg
						atk_u["hp"] -= rdmg
						if int(atk_u["hp"]) <= 0:
							deaths.append({"side": hit["attackerSide"], "slot": int(hit["attackerSlot"]), "unit": atk_u})
				events.append({
					"type": "attack", "lane": lane,
					"attackerSide": hit["attackerSide"], "attackerSlot": int(hit["attackerSlot"]),
					"targetSide": hit["targetSide"], "slot": hit["slot"], "damage": dmg,
					"attackerUid": str(atk_u["uid"]), "targetUid": str(tgt["uid"]),
					"targetHpAfter": maxi(0, int(tgt["hp"])),
					"retDmg": ret_dmg_done, "attackerHpAfter": maxi(0, int(atk_u["hp"])),
					"isCleave": bool(hit.get("isCleave", false))
				})
				var lethal_dt: bool = atk_u.get("deathtouch", false) and dmg > 0
				if int(tgt["hp"]) <= 0 or lethal_dt:
					if lethal_dt and int(tgt["hp"]) > 0:
						tgt["hp"] = 0
					deaths.append({"side": hit["targetSide"], "slot": hit["slot"], "unit": tgt})
					if not hit.get("isCleave", false):
						if str(atk_u.get("name", "")) == "Bloodseeker":
							atk_u["hp"] = int(atk_u["maxHp"])
						elif str(atk_u.get("name", "")) == "Bristleback" and bool(tgt.get("isHero", false)):
							atk_u["armor"] += 2
							atk_u["maxArmor"] += 2
					if atk_u.get("trample", false) or tgt.get("feeble", false):
						var over := maxi(0, dmg - starting_hp)
						if over > 0:
							tower_hits.append({"defender": hit["targetSide"], "attacker": hit["attackerSide"], "damage": over, "slot": hit["slot"]})

			# Remove units killed in First Strike phase immediately before Phase 1
			for d in deaths:
				if rows[d["side"]][d["slot"]] == d["unit"]:
					if has_improvement(int(d["side"]), lane, "Cheating Death") and has_hero_color_in_lane(int(d["side"]), lane, "Green") and rng.randf() < 0.5:
						d["unit"]["hp"] = 1
					else:
						_kill_unit(lane, d["side"], d["slot"], d["unit"], events)
			deaths.clear()

		for th in tower_hits:
			events.append({"type": "attack_tower", "lane": lane, "attackerSide": th["attacker"], "defenderSide": th["defender"], "slot": th["slot"], "damage": th["damage"]})
			_damage_structure(th["defender"], lane, th["damage"], th["attacker"], events)
			if th.get("lifelink", false):
				_heal_structure(th["attacker"], lane, th["damage"])

		for side in [0, 1]:
			for u in rows[side]:
				if u != null:
					if u["name"] == "Savage Wolf":
						u["attackBonus"] += 1
						u["healthBonus"] += 2
						u["maxHp"] += 2
						u["hp"] += 2
					var sh_atk: int = int(u.get("stonehallAtk", 0))
					var sh_hp: int = int(u.get("stonehallHp", 0))
					var sh_arm: int = int(u.get("stonehallArm", 0))
					if sh_atk > 0:
						u["attackBonus"] += sh_atk
					if sh_hp > 0:
						u["healthBonus"] += sh_hp
						u["maxHp"] += sh_hp
						u["hp"] += sh_hp
					if sh_arm > 0:
						u["armor"] += sh_arm
						u["maxArmor"] += sh_arm
			# Post-combat Improvement effects on lane
			var imps: Array = state["lanes"][lane]["improvements"][side]
			for imp in imps:
				var inm: String = str(imp["name"])
				if inm == "Iron Fog Goldmine":
					state["players"][side]["gold"] += 3
				elif inm == "Revtel Investments":
					imp["charges"] = int(imp.get("charges", 0)) + 1
					if int(imp["charges"]) >= 2:
						imp["charges"] = 0
						state["players"][side]["gold"] += 8
				elif inm == "Bitter Enemies":
					imp["charges"] = maxi(0, int(imp.get("charges", 0)) - 1)
				elif inm == "Unearthed Secrets" and bool(state["lanes"][lane]["towerDamaged"][side]):
					_draw(state["players"][side], 1)

	if state["phase"] != "finished":
		_prepare_shop()
	return events

func _roll_shop_options(tier: int) -> Array:
	var pool: Array = []
	var t3_pool: Array = []
	for item in all_items:
		var idict: Dictionary = item
		var spec: Dictionary = SHOP_ITEMS.get(str(idict.get("name", "")), {})
		var it_tier: int = int(spec.get("tier", 1))
		if tier == 1 and it_tier == 1:
			pool.append(idict)
		elif tier == 2 and it_tier == 2:
			pool.append(idict)
		elif tier >= 3:
			if it_tier == 3:
				t3_pool.append(idict)
			elif it_tier == 2:
				pool.append(idict)
	var picked: Array = []
	if tier >= 3:
		_shuffle_arr(t3_pool)
		_shuffle_arr(pool)
		for it3 in t3_pool.slice(0, 2):
			picked.append(it3)
		for it_rest in pool:
			if picked.size() >= 3:
				break
			picked.append(it_rest)
		while picked.size() < 3 and t3_pool.size() > picked.size():
			picked.append(t3_pool[picked.size()])
	else:
		if pool.size() < 3:
			pool = all_items.duplicate()
		_shuffle_arr(pool)
		picked = pool.slice(0, 3)

	var opts: Array = []
	for item in picked:
		var item_dict: Dictionary = item
		var spec: Dictionary = SHOP_ITEMS.get(str(item_dict.get("name", "")), {})
		var g := int(item_dict.get("gold", 5))
		var fallback_cost := 10 if g <= 6 else (15 if g <= 8 else (20 if g <= 10 else 25))
		var copy: Dictionary = item_dict.duplicate(true)
		copy["shopCost"] = int(spec.get("cost", fallback_cost))
		copy["shopTier"] = tier
		opts.append(copy)
	return opts

func _prepare_shop() -> void:
	if bool(state.get("pvpMode", false)):
		var tiers: Array = state.get("pvpShopTiers", [1, 1])
		state["pvpShopOptions"] = [_roll_shop_options(maxi(1, int(tiers[0]))), _roll_shop_options(maxi(1, int(tiers[1])))]
		state["pvpShopPurchased"] = [false, false]
		state["pvpShopDone"] = [false, false]
		state["shopOptions"] = state["pvpShopOptions"][1]
		state["shopPurchased"] = false
		state["phase"] = "shop"
		state["message"] = "Kauppavaihe! Varusta sankari tai jatka (+5g)."
		return
	var tier: int = maxi(1, int(state.get("shopTier", 1)))
	state["shopOptions"] = _roll_shop_options(tier)
	state["shopPurchased"] = false
	state["phase"] = "shop"
	_bot_shop_buy()
	state["message"] = "Taistelut ratkesivat! Varusta sankari, päivitä/uudista kauppa tai ohita (+5 kultaa)."

func reroll_shop() -> Dictionary:
	if str(state.get("phase", "")) != "shop":
		return {"ok": false, "reason": "Kauppa ei ole auki."}
	var player: Dictionary = state["players"][1]
	if int(player["gold"]) < 2:
		return {"ok": false, "reason": "Uusi tarjonta maksaa 2g."}
	player["gold"] -= 2
	var tier: int = maxi(1, int(state.get("shopTier", 1)))
	state["shopOptions"] = _roll_shop_options(tier)
	_log("Kaupan tarjonta päivitettiin (-2g).")
	return {"ok": true}

func shop_upgrade_cost() -> int:
	var tier: int = int(state.get("shopTier", 1))
	return 8 if tier == 1 else (12 if tier == 2 else 0)

func upgrade_shop_tier() -> Dictionary:
	if str(state.get("phase", "")) != "shop":
		return {"ok": false, "reason": "Kauppa ei ole auki."}
	var tier: int = int(state.get("shopTier", 1))
	if tier >= 3:
		return {"ok": false, "reason": "Kauppa on jo maksimitasolla (Taso 3)."}
	var ucost: int = shop_upgrade_cost()
	var player: Dictionary = state["players"][1]
	if int(player["gold"]) < ucost:
		return {"ok": false, "reason": "Päivitys maksaa %dg." % ucost}
	player["gold"] -= ucost
	tier += 1
	state["shopTier"] = tier
	state["shopOptions"] = _roll_shop_options(tier)
	_log("Esinekauppa päivitetty Tasolle %d!" % tier)
	return {"ok": true}

func _bot_shop_buy() -> void:
	var diff: String = get_difficulty()
	if diff == "easy":
		return
	var bot: Dictionary = state["players"][0]
	var living: Array = []
	for l in state["lanes"]:
		for u in l["units"][0]:
			if u != null and bool(u.get("isHero", false)):
				living.append(u)
	if living.is_empty():
		return

	var pool := all_items.duplicate()
	_shuffle_arr(pool)
	var bot_opts: Array = []
	for item in pool.slice(0, 3):
		var item_dict: Dictionary = item
		var spec: Dictionary = SHOP_ITEMS.get(str(item_dict.get("name", "")), {})
		var g := int(item_dict.get("gold", 5))
		var fb_cost := 10 if g <= 6 else (15 if g <= 8 else (20 if g <= 10 else 25))
		var copy: Dictionary = item_dict.duplicate(true)
		copy["shopCost"] = int(spec.get("cost", fb_cost))
		bot_opts.append(copy)

	bot_opts.sort_custom(func(a, b): return int(a.get("shopCost", 10)) > int(b.get("shopCost", 10)))
	var bought_cnt: int = 0
	var max_buys: int = 3 if diff == "hard" else (2 if int(bot["gold"]) >= 28 else 1)
	for item in bot_opts:
		var cost: int = int(item.get("shopCost", 10))
		if int(bot["gold"]) < cost:
			continue
		if bought_cnt >= max_buys:
			break
		living.sort_custom(func(a, b): return (int(a["atk"]) + int(a["attackBonus"]) + int(a["hp"])) > (int(b["atk"]) + int(b["attackBonus"]) + int(b["hp"])))
		var hero_unit: Dictionary = living[bought_cnt % living.size()]
		bot["gold"] -= cost
		_apply_item_to_hero(0, hero_unit, item, false)
		bought_cnt += 1
		_log("Vastustaja osti esineen %s sankarille %s." % [str(item["name"]), str(hero_unit["name"])])
	if bought_cnt == 0:
		bot["gold"] += 5

func _apply_item_to_hero(side: int, hero_unit: Dictionary, chosen: Dictionary, apply_tier_bonus: bool) -> void:
	var iname: String = str(chosen.get("name", ""))
	var spec: Dictionary = SHOP_ITEMS.get(iname, {})
	if not bool(spec.get("consumable", false)):
		hero_unit["equipment"].append(chosen)

	var atk_b: int = 0
	var arm_b: int = 0
	var hp_b: int = 0
	if not spec.is_empty():
		atk_b = int(spec.get("atk", 0))
		arm_b = int(spec.get("arm", 0))
		hp_b = int(spec.get("hp", 0))
	else:
		var txt := str(chosen.get("text", ""))
		atk_b = _extract_stat(txt, "\\+(\\d+) Attack")
		arm_b = _extract_stat(txt, "\\+(\\d+) Armor")
		hp_b = _extract_stat(txt, "\\+(\\d+) Health")
		if atk_b == 0 and arm_b == 0 and hp_b == 0:
			atk_b = 2

	if apply_tier_bonus:
		var tier_bonus: int = maxi(0, int(chosen.get("shopTier", 1)) - 1)
		atk_b += tier_bonus
		hp_b += tier_bonus * 2

	hero_unit["attackBonus"] += atk_b
	hero_unit["armor"] += arm_b
	hero_unit["maxArmor"] += arm_b
	hero_unit["hp"] += hp_b
	hero_unit["maxHp"] += hp_b

	if not spec.is_empty():
		if int(spec.get("heal", 0)) > 0:
			hero_unit["hp"] = mini(int(hero_unit["maxHp"]), int(hero_unit["hp"]) + int(spec["heal"]))
		if bool(spec.get("cleanse", false)):
			hero_unit["stunned"] = false
			hero_unit["disarmed"] = false
			hero_unit["poisoned"] = 0
		if int(spec.get("draw", 0)) > 0:
			_draw(state["players"][side], int(spec["draw"]))
		if int(spec.get("cleave", 0)) > 0:
			hero_unit["cleave"] = int(hero_unit.get("cleave", 0)) + int(spec["cleave"])
		if int(spec.get("siege", 0)) > 0:
			hero_unit["siege"] = int(hero_unit.get("siege", 0)) + int(spec["siege"])
		if int(spec.get("retaliate", 0)) > 0:
			hero_unit["retaliate"] = int(hero_unit.get("retaliate", 0)) + int(spec["retaliate"])
		if int(spec.get("regen", 0)) > 0:
			hero_unit["regen"] = int(hero_unit.get("regen", 0)) + int(spec["regen"])
		if bool(spec.get("deathtouch", false)):
			hero_unit["deathtouch"] = true
		if bool(spec.get("pierce", false)):
			hero_unit["pierce"] = true
		if bool(spec.get("rapidDeploy", false)):
			hero_unit["rapidDeploy"] = true
		if int(spec.get("poachGold", 0)) > 0:
			hero_unit["poachGold"] = int(hero_unit.get("poachGold", 0)) + int(spec["poachGold"])
		if int(spec.get("towerArmor", 0)) > 0:
			hero_unit["towerArmor"] = int(hero_unit.get("towerArmor", 0)) + int(spec["towerArmor"])
		if int(spec.get("stonehallAtk", 0)) > 0:
			hero_unit["stonehallAtk"] = int(hero_unit.get("stonehallAtk", 0)) + int(spec["stonehallAtk"])
		if int(spec.get("stonehallHp", 0)) > 0:
			hero_unit["stonehallHp"] = int(hero_unit.get("stonehallHp", 0)) + int(spec["stonehallHp"])
		if int(spec.get("stonehallArm", 0)) > 0:
			hero_unit["stonehallArm"] = int(hero_unit.get("stonehallArm", 0)) + int(spec["stonehallArm"])
		if bool(spec.get("destroyEnemyImp", false)) or int(spec.get("healLane", 0)) > 0:
			for li in range(3):
				if (state["lanes"][li]["units"][side] as Array).has(hero_unit):
					if bool(spec.get("destroyEnemyImp", false)):
						var e_imps: Array = state["lanes"][li]["improvements"][1 - side]
						if not e_imps.is_empty():
							e_imps.pop_front()
					var hl: int = int(spec.get("healLane", 0))
					if hl > 0:
						for au in state["lanes"][li]["units"][side]:
							if au != null:
								au["hp"] = mini(int(au["maxHp"]), int(au["hp"]) + hl)
					break

func buy_shop_item(item_id: int, hero_name: String) -> Dictionary:
	if state["phase"] != "shop":
		return {"ok": false, "reason": "Kauppa ei ole auki."}
	var player: Dictionary = state["players"][1]
	var chosen := {}
	for opt in state["shopOptions"]:
		if int(opt.get("id", -1)) == item_id:
			chosen = opt
			break
	if chosen.is_empty():
		return {"ok": false, "reason": "Esinettä ei löydy."}
	var cost := int(chosen.get("shopCost", 10))
	if int(player["gold"]) < cost:
		return {"ok": false, "reason": "Kultaa ei ole tarpeeksi."}

	var hero_unit: Dictionary = {}
	for l in state["lanes"]:
		for u in l["units"][1]:
			if u != null and u.get("isHero", false) and u["name"] == hero_name:
				hero_unit = u
				break
		if not hero_unit.is_empty():
			break
	if hero_unit.is_empty():
		return {"ok": false, "reason": "Sankari ei ole tällä hetkellä laudalla."}

	player["gold"] -= cost
	state["shopPurchased"] = true
	_apply_item_to_hero(1, hero_unit, chosen, true)

	var remaining: Array = []
	for opt in state["shopOptions"]:
		if int(opt.get("id", -1)) != item_id:
			remaining.append(opt)
	state["shopOptions"] = remaining
	_log("%s ostettiin sankarille %s." % [chosen["name"], hero_name])
	return {"ok": true}

func _extract_stat(txt: String, pattern: String) -> int:
	var r := RegEx.new()
	r.compile(pattern)
	var m := r.search(txt)
	return int(m.get_string(1)) if m else 0

func finish_shop_and_start_next_round() -> void:
	var is_pvp: bool = bool(state.get("pvpMode", false))
	if state["phase"] == "shop":
		if is_pvp:
			var pur: Array = state.get("pvpShopPurchased", [false, false])
			for si in [0, 1]:
				if not bool(pur[si]):
					state["players"][si]["gold"] += 5
		elif not state["shopPurchased"]:
			state["players"][1]["gold"] += 5
	state["round"] += 1
	state["initiative"] = 1 - int(state["initiative"])
	state["turn"] = state["initiative"]
	state["passes"] = 0
	state["maxMana"] = mini(10, int(state["maxMana"]) + 1)
	state["mana"] = [state["maxMana"], state["maxMana"]]
	_draw(state["players"][0], 2)
	_draw(state["players"][1], maxi(1, int(state.get("cardsPerTurn", 2))))

	for l in state["lanes"]:
		l["towerDamaged"] = [false, false]
		for side_row in l["units"]:
			for u in side_row:
				if u != null:
					u["armor"] = u["maxArmor"]
					u["auraArmorUsed"] = 0
					u["stunned"] = false
					u["disarmed"] = false

	for li_trim in range(3):
		_trim_lane_cols(li_trim)

	var ai_cpt: int = int(state.get("creepsPerTurnAi", 1))
	for side in [0, 1]:
		for l in range(3):
			if side == 1 or ai_cpt >= 1:
				_summon_named(side, l, "Melee Creep")
			if has_improvement(side, l, "Barracks"):
				_summon_named(side, l, "Melee Creep")
	if ai_cpt > 1:
		for _ei in range(ai_cpt - 1):
			_summon_named(0, rng.randi_range(0, 2), "Melee Creep")
	for ex_name_v in state.get("aiExtraCreeps", []):
		var ex_nm: String = str(ex_name_v)
		if cards_by_name.has(ex_nm):
			_summon_named(0, rng.randi_range(0, 2), ex_nm)

	state["reservePicksLeft"] = 0
	state["pvpReservePicksLeft"] = [0, 0]
	var user_arr := _take_hero_arrivals(1)
	var bot_arr := _take_hero_arrivals(0)
	if is_pvp:
		if not user_arr.is_empty() or not bot_arr.is_empty():
			state["phase"] = "deployment"
			state["deployQueue"] = [bot_arr, user_arr]
			state["deployLater"] = true
			state["message"] = "Kierros %d: sijoita saapuvat sankarit." % state["round"]
			return
		state["phase"] = "action"
		_run_before_action_effects()
		state["message"] = "Kierros %d alkaa! Mana %d." % [state["round"], state["maxMana"]]
		return

	if not user_arr.is_empty():
		state["phase"] = "deployment"
		state["deployQueue"] = [bot_arr, user_arr]
		state["deployLater"] = true
		if int(state.get("reservePicksLeft", 0)) > 0:
			state["message"] = "Kierros %d: Valitse sankari reservistä (%d jäljellä)!" % [state["round"], (state["players"][1]["heroReserve"].size() + user_arr.size())]
		else:
			state["message"] = "Kierros %d: sijoita saapuvat sankarit." % state["round"]
		return

	for bh in bot_arr:
		_deploy_bot_hero(bh, true)
	state["phase"] = "action"
	_run_before_action_effects()
	state["message"] = "Kierros %d alkaa! Mana %d." % [state["round"], state["maxMana"]]

func _take_hero_arrivals(side: int) -> Array:
	var p: Dictionary = state["players"][side]
	var is_pvp: bool = bool(state.get("pvpMode", false))
	var arrivals: Array = []
	if int(state["round"]) == 2 or int(state["round"]) == 3:
		if side == 1 or is_pvp:
			if not p["heroReserve"].is_empty():
				for rh in p["heroReserve"]:
					arrivals.append({"name": str(rh), "fromReserve": true})
				p["heroReserve"].clear()
				if side == 1:
					state["reservePicksLeft"] = 1
				var pres: Array = state.get("pvpReservePicksLeft", [0, 0])
				pres[side] = 1
				state["pvpReservePicksLeft"] = pres
		elif not p["heroReserve"].is_empty():
			arrivals.append(p["heroReserve"].pop_front())
	while not p["heroBounced"].is_empty():
		arrivals.append(p["heroBounced"].pop_front())
	var remaining_fountain: Array = []
	for h in p["heroFountain"]:
		if int(h["readyRound"]) <= int(state["round"]):
			arrivals.append(h)
		else:
			remaining_fountain.append(h)
	p["heroFountain"] = remaining_fountain
	return arrivals

func _run_before_action_effects() -> void:
	var dummy_ev: Array = []
	var boss_id: String = str(state.get("bossId", ""))
	if int(state["round"]) == 1 and state.get("playerRelics", []).has("tower_cannon"):
		_damage_structure(0, 1, 5, 1, dummy_ev)
	if boss_id == "kanna_swarm" and int(state["round"]) == 2:
		_summon_named(0, 1, "Melee Creep")
	if boss_id == "zeus_storm" and int(state["round"]) % 2 == 1:
		var zcands: Array = []
		for zl in range(3):
			var zrow: Array = state["lanes"][zl]["units"][1]
			for zs in range(zrow.size()):
				if zrow[zs] != null:
					zcands.append({"l": zl, "s": zs})
		if not zcands.is_empty():
			var zp: Dictionary = zcands[rng.randi_range(0, zcands.size() - 1)]
			_hit_unit(int(zp["l"]), 1, int(zp["s"]), 2, true, dummy_ev)
	for l in range(3):
		for side in [0, 1]:
			var row: Array = state["lanes"][l]["units"][side]
			var opp_row: Array = state["lanes"][l]["units"][1 - side]
			for idx in range(row.size()):
				var u = row[idx]
				if u == null:
					continue
				if int(u.get("regen", 0)) > 0:
					u["hp"] = mini(int(u["maxHp"]), int(u["hp"]) + int(u["regen"]))
				var unm: String = str(u["name"])
				if unm == "Bounty Hunter" and rng.randf() < 0.5:
					u["temporaryAttack"] = int(u.get("temporaryAttack", 0)) + 4
					u["temporaryAttackUntil"] = state["round"]
				elif unm == "Winter Wyvern":
					var free_adj := (idx > 0 and row[idx - 1] == null) or (idx < row.size() - 1 and row[idx + 1] == null)
					if free_adj:
						u["temporaryAttack"] = int(u.get("temporaryAttack", 0)) + 2
						u["temporaryAttackUntil"] = state["round"]
				elif unm == "Enchantress":
					for ai in [idx - 1, idx, idx + 1]:
						if ai >= 0 and ai < row.size() and row[ai] != null:
							row[ai]["hp"] = mini(int(row[ai]["maxHp"]), int(row[ai]["hp"]) + 2)
				elif unm == "Abaddon" and int(u["hp"]) <= 4:
					u["hp"] = mini(int(u["maxHp"]), int(u["hp"]) + 4)
				elif unm == "Omniknight":
					var hurt = null
					var most_missing: int = 0
					for a in row:
						if a != null:
							var miss: int = int(a["maxHp"]) - int(a["hp"])
							if miss > most_missing:
								most_missing = miss
								hurt = a
					if hurt != null:
						hurt["hp"] = mini(int(hurt["maxHp"]), int(hurt["hp"]) + 3)
				elif unm == "Dark Seer":
					for ai in range(row.size()):
						if ai != idx and row[ai] != null:
							row[ai]["temporaryAttack"] = int(row[ai].get("temporaryAttack", 0)) + 2
							row[ai]["temporaryAttackUntil"] = state["round"]
							break
				elif unm == "Kanna":
					_summon_named(side, l, "Melee Creep")
				elif unm == "Luna":
					state["eclipseCharges"][side] = int(state.get("eclipseCharges", [1, 1])[side]) + 1
					var ecands: Array = []
					for ei in range(opp_row.size()):
						if opp_row[ei] != null:
							ecands.append(ei)
					if not ecands.is_empty():
						_hit_unit(l, 1 - side, int(ecands[rng.randi_range(0, ecands.size() - 1)]), 1, true, dummy_ev)
				elif unm == "Pugna" or unm == "Oglodi Catapult":
					_damage_structure(1 - side, l, 2, side, dummy_ev)
				elif unm == "Plague Ward":
					var pw_cands: Array = []
					for pwi in [idx - 1, idx, idx + 1]:
						if pwi >= 0 and pwi < opp_row.size() and opp_row[pwi] != null:
							pw_cands.append(pwi)
					if not pw_cands.is_empty():
						_hit_unit(l, 1 - side, int(pw_cands[rng.randi_range(0, pw_cands.size() - 1)]), 2, true, dummy_ev)
				elif unm == "Roseleaf Druid":
					state["mana"][side] = int(state["mana"][side]) + 1
				elif unm == "Tyler Estate Censor":
					state["mana"][1 - side] = maxi(0, int(state["mana"][1 - side]) - 1)
			# Apply Viper Strike poison ticks
			for idx in range(row.size()):
				var pu = row[idx]
				if pu != null and int(pu.get("poisoned", 0)) > 0:
					_hit_unit(l, side, idx, int(pu["poisoned"]), true, dummy_ev)

			# Apply lane Improvement before-action triggers
			var kept_imps: Array = []
			for imp in state["lanes"][l]["improvements"][side]:
				var inm: String = str(imp["name"])
				var keep_imp := true
				if inm == "Trebuchets":
					_damage_structure(1 - side, l, 2, side, dummy_ev)
				elif inm == "Conflagration":
					for ei in range(opp_row.size()):
						if opp_row[ei] != null:
							_hit_unit(l, 1 - side, ei, 2, false, dummy_ev)
				elif inm == "Ignite":
					for ei in range(opp_row.size()):
						if opp_row[ei] != null:
							_hit_unit(l, 1 - side, ei, 1, true, dummy_ev)
				elif inm == "Mist of Avernus":
					for a in row:
						if a != null:
							a["attackBonus"] += 1
				elif inm == "Altar of the Mad Moon":
					for a in row:
						if a != null and str(a["name"]).begins_with("Melee Creep"):
							a["hp"] = mini(int(a["maxHp"]), int(a["hp"]) + 2)
				elif inm == "Homefield Advantage":
					var ec: Array = []
					for ei in range(opp_row.size()):
						if opp_row[ei] != null:
							ec.append(ei)
					if not ec.is_empty():
						opp_row[int(ec[rng.randi_range(0, ec.size() - 1)])]["disarmed"] = true
				elif inm == "Keenfolk Turret":
					var kc: Array = []
					for ei in range(opp_row.size()):
						if opp_row[ei] != null:
							kc.append(ei)
					if not kc.is_empty():
						_hit_unit(l, 1 - side, int(kc[rng.randi_range(0, kc.size() - 1)]), 2, true, dummy_ev)
				elif inm == "Steam Cannon":
					var best_s := -1
					var best_hp := -1
					for ei in range(opp_row.size()):
						if opp_row[ei] != null and int(opp_row[ei]["hp"]) > best_hp:
							best_hp = int(opp_row[ei]["hp"])
							best_s = ei
					if best_s >= 0:
						_hit_unit(l, 1 - side, best_s, 4, true, dummy_ev)
				elif inm == "Unsupervised Artillery":
					var any_unblocked := false
					for ei in range(mini(row.size(), opp_row.size())):
						if opp_row[ei] != null and row[ei] == null:
							any_unblocked = true
							break
					if not any_unblocked:
						_damage_structure(1 - side, l, 4, side, dummy_ev)
				elif inm == "Selemene's Favor" or inm == "Aghanim's Sanctum":
					state["mana"][side] = int(state["mana"][side]) + 2
				elif inm == "Fractured Timeline":
					state["mana"][1 - side] = maxi(0, int(state["mana"][1 - side]) - 1)
				elif inm == "The Tyler Estate":
					state["mana"][0] = maxi(1, int(state["mana"][0]) - 2)
					state["mana"][1] = maxi(1, int(state["mana"][1]) - 2)
				elif inm == "Howling Mind":
					_draw(state["players"][0], 1)
					_draw(state["players"][1], 1)
				elif inm == "Messenger Rookery":
					var best_au = null
					var best_a := -1
					for ai in range(row.size()):
						if row[ai] != null and unit_attack(row[ai], l, side, ai) > best_a:
							best_a = unit_attack(row[ai], l, side, ai)
							best_au = row[ai]
					if best_au != null:
						best_au["temporaryAttack"] = int(best_au.get("temporaryAttack", 0)) + 2
						best_au["temporaryAttackUntil"] = state["round"]
				elif inm == "Escape Route":
					for a in row:
						if a != null and bool(a.get("isHero", false)) and int(a["hp"]) < int(a["maxHp"]):
							a["hp"] = mini(int(a["maxHp"]), int(a["hp"]) + 3)
							break
				elif inm == "Bitter Enemies" and int(imp.get("charges", 2)) <= 0:
					_damage_structure(0, l, 6, side, dummy_ev)
					_damage_structure(1, l, 6, side, dummy_ev)
					keep_imp = false
				if keep_imp:
					kept_imps.append(imp)
			state["lanes"][l]["improvements"][side] = kept_imps

func pvp_shop_action(side: int, sub: String, payload: Dictionary = {}) -> Dictionary:
	if str(state.get("phase", "")) != "shop":
		return {"ok": false, "reason": "Kauppa ei ole auki."}
	var player: Dictionary = state["players"][side]
	var tiers: Array = state.get("pvpShopTiers", [1, 1])
	var opts_arr: Array = state.get("pvpShopOptions", [[], []])
	var pur: Array = state.get("pvpShopPurchased", [false, false])
	var done: Array = state.get("pvpShopDone", [false, false])

	if sub == "reroll":
		if int(player["gold"]) < 2:
			return {"ok": false, "reason": "Uusi tarjonta maksaa 2g."}
		player["gold"] -= 2
		opts_arr[side] = _roll_shop_options(maxi(1, int(tiers[side])))
		state["pvpShopOptions"] = opts_arr
		if side == 1:
			state["shopOptions"] = opts_arr[1]
		return {"ok": true}
	elif sub == "upgrade":
		var t: int = int(tiers[side])
		if t >= 3:
			return {"ok": false, "reason": "Kauppa on jo maksimitasolla."}
		var uc: int = 8 if t == 1 else 12
		if int(player["gold"]) < uc:
			return {"ok": false, "reason": "Päivitys maksaa %dg." % uc}
		player["gold"] -= uc
		tiers[side] = t + 1
		opts_arr[side] = _roll_shop_options(t + 1)
		state["pvpShopTiers"] = tiers
		state["pvpShopOptions"] = opts_arr
		if side == 1:
			state["shopTier"] = t + 1
			state["shopOptions"] = opts_arr[1]
		return {"ok": true}
	elif sub == "buy":
		var item_id: int = int(payload.get("itemId", -1))
		var hero_name: String = str(payload.get("hero", ""))
		var chosen := {}
		var my_opts: Array = opts_arr[side]
		for opt in my_opts:
			if int(opt.get("id", -1)) == item_id:
				chosen = opt
				break
		if chosen.is_empty():
			return {"ok": false, "reason": "Esinettä ei löydy."}
		var cost: int = int(chosen.get("shopCost", 10))
		if int(player["gold"]) < cost:
			return {"ok": false, "reason": "Kultaa ei ole tarpeeksi."}
		var hero_unit: Dictionary = {}
		for l in state["lanes"]:
			for u in l["units"][side]:
				if u != null and u.get("isHero", false) and u["name"] == hero_name:
					hero_unit = u
					break
			if not hero_unit.is_empty():
				break
		if hero_unit.is_empty():
			return {"ok": false, "reason": "Sankari ei ole laudalla."}
		player["gold"] -= cost
		pur[side] = true
		state["pvpShopPurchased"] = pur
		if side == 1:
			state["shopPurchased"] = true
		_apply_item_to_hero(side, hero_unit, chosen, true)
		var rem: Array = []
		for opt in my_opts:
			if int(opt.get("id", -1)) != item_id:
				rem.append(opt)
		opts_arr[side] = rem
		state["pvpShopOptions"] = opts_arr
		if side == 1:
			state["shopOptions"] = rem
		return {"ok": true}
	elif sub == "done":
		done[side] = true
		state["pvpShopDone"] = done
		if bool(done[0]) and bool(done[1]):
			finish_shop_and_start_next_round()
		return {"ok": true}
	return {"ok": false}

static func _mask_opponent_player(p: Dictionary) -> void:
	var masked_hand: Array = []
	for h in p.get("hand", []):
		masked_hand.append({"uid": str(h.get("uid", "")), "hidden": true})
	p["hand"] = masked_hand
	p["deckCount"] = (p.get("deck", []) as Array).size()
	p["deck"] = []

static func project_state_for_client(src_state: Dictionary, view_side: int) -> Dictionary:
	var st: Dictionary = src_state.duplicate(true)
	if view_side == 0:
		var ps: Array = st["players"]
		st["players"] = [ps[1], ps[0]]
		var mn: Array = st["mana"]
		st["mana"] = [mn[1], mn[0]]
		var ec: Array = st["eclipseCharges"]
		st["eclipseCharges"] = [ec[1], ec[0]]
		var dq: Array = st["deployQueue"]
		st["deployQueue"] = [dq[1], dq[0]]
		var drem: Array = st.get("pvpDeployRemaining", [3, 3])
		st["pvpDeployRemaining"] = [drem[1], drem[0]]
		st["deployRemainingCount"] = int(drem[0])
		var rpk: Array = st.get("pvpReservePicksLeft", [0, 0])
		st["pvpReservePicksLeft"] = [rpk[1], rpk[0]]
		st["reservePicksLeft"] = int(rpk[0])
		var stiers: Array = st.get("pvpShopTiers", [1, 1])
		st["pvpShopTiers"] = [stiers[1], stiers[0]]
		st["shopTier"] = int(stiers[0])
		var sopts: Array = st.get("pvpShopOptions", [[], []])
		st["pvpShopOptions"] = [sopts[1], sopts[0]]
		st["shopOptions"] = sopts[0]
		var spur: Array = st.get("pvpShopPurchased", [false, false])
		st["pvpShopPurchased"] = [spur[1], spur[0]]
		st["shopPurchased"] = bool(spur[0])
		var sdone: Array = st.get("pvpShopDone", [false, false])
		st["pvpShopDone"] = [sdone[1], sdone[0]]
		st["turn"] = 1 - int(st.get("turn", 1))
		st["initiative"] = 1 - int(st.get("initiative", 1))
		var win_v: int = int(st.get("winner", -1))
		if win_v == 0 or win_v == 1:
			st["winner"] = 1 - win_v
		for l in st["lanes"]:
			var lu: Array = l["units"]
			l["units"] = [lu[1], lu[0]]
			for s_i in [0, 1]:
				for u in l["units"][s_i]:
					if u != null:
						u["owner"] = s_i
			var limps: Array = l["improvements"]
			l["improvements"] = [limps[1], limps[0]]
			var ltd: Array = l["towerDamaged"]
			l["towerDamaged"] = [ltd[1], ltd[0]]
	else:
		if bool(st.get("pvpMode", false)):
			var sopts1: Array = st.get("pvpShopOptions", [[], []])
			st["shopOptions"] = sopts1[1]
			var stiers1: Array = st.get("pvpShopTiers", [1, 1])
			st["shopTier"] = int(stiers1[1])
			var spur1: Array = st.get("pvpShopPurchased", [false, false])
			st["shopPurchased"] = bool(spur1[1])
			var drem1: Array = st.get("pvpDeployRemaining", [3, 3])
			st["deployRemainingCount"] = int(drem1[1])
			var rpk1: Array = st.get("pvpReservePicksLeft", [0, 0])
			st["reservePicksLeft"] = int(rpk1[1])
	_mask_opponent_player(st["players"][0])
	return st

static func project_events_for_client(evs: Array, view_side: int) -> Array:
	if view_side == 1:
		return evs.duplicate(true)
	var out: Array = []
	for e_v in evs:
		var e: Dictionary = (e_v as Dictionary).duplicate(true)
		if e.has("side"):
			e["side"] = 1 - int(e["side"])
		if e.has("attackerSide"):
			e["attackerSide"] = 1 - int(e["attackerSide"])
		if e.has("targetSide"):
			e["targetSide"] = 1 - int(e["targetSide"])
		if e.has("defenderSide"):
			e["defenderSide"] = 1 - int(e["defenderSide"])
		if e.has("defender"):
			e["defender"] = 1 - int(e["defender"])
		out.append(e)
	return out

func _log(txt: String) -> void:
	state["logs"].append(txt)
	if state["logs"].size() > 30:
		state["logs"].pop_front()
