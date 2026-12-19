-- Tests for the reminders: your armor spell is off, your weapon has no Firestone or
-- no oil, or you aren't Well Fed.
local H, ROOT = ...

local tests = {}
local function test(name, fn)
	tests[#tests + 1] = { name = name, fn = fn }
end

local DEMON_SKIN, DEMON_ARMOR, DEMON_ARMOR_2, FEL_ARMOR = 687, 706, 1086, 28176
local STAFF, FISHING_POLE = 10, 20
local TEMPORARY, PERMANENT, IMBUE = 2, 1, 3

local function Setup(options)
	local W = H.NewWorld(options)
	H.LoadAddon(W, ROOT)
	return W, W.ns.modules.Reminders
end

-- Which lines show: "armor", "soullink", "sacrifice", "weapon" (the Firestone or Spellstone),
-- "soulstone", "healthstone", "shards", "oil", "food", joined with "+"
-- ("armor+weapon"), or "none".
local function Lines(W, reminders)
	local frame = reminders.frame
	if not frame:IsShown() then
		return "none"
	end
	local shown = {}
	for _, name in ipairs({ "armor", "soullink", "sacrifice", "weapon", "soulstone", "healthstone", "shards", "oil", "food" }) do
		if frame[name]:IsShown() then
			shown[#shown + 1] = name
		end
	end
	return #shown > 0 and table.concat(shown, "+") or "none"
end

local function Settle(W)
	W.Advance(1.1)
end

-- A Firestone, as Forever shows it: an imbue in the game's list of weapon
-- enchants (enchant 1803, kind 3) and a line on the weapon's tooltip.
local function Firestone(W, seconds)
	return { kind = IMBUE, id = 1803, expires = W.now + seconds, name = "Firestone 1" }
end

-- A warlock who knows Demon Armor, has it on, holds a staff with a Firestone on
-- it and carries a spare.
local function Ready(W)
	W.known["Demon Skin"], W.known["Demon Armor"] = 0, 0
	W.playerBuffs[DEMON_ARMOR_2] = { duration = 1800, expires = W.now + 1800 }
	W.bags[0] = { [3] = { itemID = 13700, itemName = "Greater Firestone", iconFileID = 4242 } }
	W.Fire("BAG_UPDATE_DELAYED")
	W.Wield(15000, STAFF)
	W.weaponEnchants[0] = { Firestone(W, 3600) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	Settle(W)
end

test("nothing to say while your armor and Firestone are on", function()
	local W, reminders = Setup()
	H.True(reminders.enabled, "module enabled")
	Ready(W)
	H.Equal(Lines(W, reminders), "none", "lines")
end)

test("your armor running out shows a line naming the best armor you know", function()
	local W, reminders = Setup()
	Ready(W)
	W.playerBuffs[DEMON_ARMOR_2] = nil
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "armor", "lines")
	H.Equal(reminders.frame.armor.text.text, "No Demon Armor on you", "text")
	-- Demon Skin also counts as armor.
	W.playerBuffs[696] = { duration = 1800, expires = W.now + 1800 }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "Demon Skin on")
	W.playerBuffs[696] = nil
	W.known["Fel Armor"] = 0
	W.Fire("SPELLS_CHANGED")
	H.Equal(reminders.frame.armor.text.text, "No Fel Armor on you", "the best one you know")
end)

test("in combat, armor goes by what was read before the fight, its end, and your casts", function()
	local W, reminders = Setup()
	Ready(W)
	W.playerBuffs[DEMON_ARMOR_2] = { duration = 1800, expires = W.now + 20 }
	W.Fire("UNIT_AURA", "player")
	W.EnterCombat() -- buffs can't be read from here
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "still on")
	W.Advance(20)
	H.Equal(Lines(W, reminders), "armor", "ran out mid-fight")
	W.playerBuffs[DEMON_ARMOR_2] = { duration = 1800, expires = W.now + 1800 }
	W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", DEMON_ARMOR_2)
	H.Equal(Lines(W, reminders), "none", "cast again")
	W.LeaveCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "read again after the fight")
end)

-- A player's report: in every boss fight, "No Demon Armor on you" with Demon
-- Armor on, gone once the boss died. The game hides your buffs from addons
-- from the pull until the boss dies, even while you aren't in combat.
test("in a boss encounter, even out of combat, armor goes by what was read before it", function()
	local W, reminders = Setup()
	Ready(W)
	W.StartEncounter() -- the tank pulls; you aren't in combat yet
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "on at the pull")
	W.EnterCombat()
	Settle(W)
	W.LeaveCombat() -- out of combat for a moment, the boss still up
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "on through the fight")
	W.EndEncounter()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "on after the boss dies")
end)

test("in a boss encounter, armor that runs out shows, a cast puts it back, and it's read again after", function()
	local W, reminders = Setup()
	Ready(W)
	W.playerBuffs[DEMON_ARMOR_2] = { duration = 1800, expires = W.now + 20 }
	W.Fire("UNIT_AURA", "player")
	W.StartEncounter()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "on at the pull")
	W.Advance(20)
	H.Equal(Lines(W, reminders), "armor", "ran out in the encounter")
	W.playerBuffs[DEMON_ARMOR_2] = { duration = 1800, expires = W.now + 1800 }
	W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", DEMON_ARMOR_2)
	H.Equal(Lines(W, reminders), "none", "cast again")
	W.playerBuffs[DEMON_ARMOR_2] = nil -- clicked off
	W.EndEncounter()
	H.Equal(Lines(W, reminders), "armor", "read again as soon as the boss dies")
end)

test("a Mythic+ or PvP match hides buffs too; just being in a dungeon doesn't", function()
	local W, reminders = Setup()
	Ready(W)
	W.restrictions[3] = true -- a PvP match
	W.playerBuffs[DEMON_ARMOR_2] = nil
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "PvP match: as read before")
	W.restrictions[3] = nil
	W.restrictions[2] = true -- a Mythic+ run
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "Mythic+: as read before")
	W.restrictions[2] = nil
	W.restrictions[4] = true -- in a dungeon, between bosses: buffs can be read
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "armor", "read in a dungeon")
end)

test("a boss encounter counts on a build without the game's restriction list", function()
	local W, reminders = Setup({ missingGlobals = { C_RestrictedActions = true } })
	Ready(W)
	W.StartEncounter()
	W.playerBuffs[DEMON_ARMOR_2] = nil
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "as read before")
	W.EndEncounter()
	Settle(W)
	H.Equal(Lines(W, reminders), "armor", "read after")
end)

test("no armor line when the game can't say what buffs you have", function()
	local W, reminders = Setup()
	W.env.C_UnitAuras.GetAuraDataBySpellName = nil
	W.known["Demon Armor"] = 0
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "lines")
end)

test("no armor reminder for a warlock who knows no armor spell", function()
	local W, reminders = Setup()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "lines")
end)

test("a weapon without a Firestone shows a line, with a note when none are in your bags", function()
	local W, reminders = Setup()
	Ready(W)
	W.weaponEnchants[0] = {}
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "weapon", "lines")
	local row = reminders.frame.weapon
	H.Equal(row.text.text, "No Firestone on your weapon", "text")
	H.Equal(row.note.text, "", "one in your bags: no note")
	H.Equal(row.icon.texture, 4242, "the Firestone's icon")
	W.bags[0] = {}
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(row.note.text, "None in your bags: make one", "none left")
	H.Equal(Lines(W, reminders), "weapon", "still reminded")
end)

test("a Firestone running out shows the line without an event", function()
	local W, reminders = Setup()
	Ready(W)
	W.weaponEnchants[0] = { Firestone(W, 5) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "on")
	W.Advance(6)
	H.Equal(Lines(W, reminders), "weapon", "ran out")
end)

test("an oil or a permanent enchant isn't a Firestone; an oil can be on along with one", function()
	local W, reminders = Setup()
	Ready(W)
	local firestone = Firestone(W, 7200)
	local oil = { kind = TEMPORARY, expires = W.now + 300, name = "Lesser Wizard Oil" }
	W.weaponEnchants[0] = { { kind = PERMANENT, name = "Crusader" }, oil, firestone }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "both on")
	W.weaponEnchants[0] = { { kind = PERMANENT, name = "Crusader" }, oil }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "weapon", "the oil alone")
	W.weaponEnchants[0] = { { kind = PERMANENT, name = "Crusader" } }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "weapon", "permanent only")
end)

test("when the game shows neither the list nor the tooltip, it goes by what it read last", function()
	local W, reminders = Setup()
	Ready(W)
	W.tooltipHidden, W.enchantsHidden = true, true
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "the Firestone, as read before")
	W.weaponEnchants[0] = { { kind = TEMPORARY, expires = W.now + 300, name = "Lesser Wizard Oil" } }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "can't tell the oil from it yet")
	W.tooltipHidden, W.enchantsHidden = false, false
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "only the oil")
	W.tooltipHidden, W.enchantsHidden = true, true
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "hidden again with the oil on: still no Firestone")
	W.tooltipHidden, W.enchantsHidden = false, false
	W.weaponEnchants[0] = { Firestone(W, 7200) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "a new Firestone")
end)

test("the game's list alone, or the tooltip's line alone, says the Firestone is on", function()
	local W, reminders = Setup()
	Ready(W)
	W.tooltipHidden = true
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "the list's imbue")
	W.tooltipHidden = false
	local firestone = Firestone(W, 7200)
	firestone.listed = false
	W.weaponEnchants[0] = { firestone }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "the tooltip's line, \"Firestone 1 (2 |4hour:hours;)\"")
	W.tooltipHidden = true
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "neither shows it")
	-- A new Firestone that only the game's list shows yet.
	W.weaponEnchants[0] = { Firestone(W, 7200) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "the list's imbue, tooltip still hidden")
end)

test("the game's list as Forever gives it: an empty entry, then the Firestone's imbue", function()
	local W, reminders = Setup()
	Ready(W)
	local list = W.env.C_Item.GetWeaponEnchantInfo(0)
	H.Equal(#list, 2, "two entries")
	H.Equal(list[1].hasEnchant, false, "the empty one first")
	H.Equal(list[2].enchantType, IMBUE, "then an imbue")
	H.Equal(Lines(W, reminders), "none", "no alert")
end)

test("color codes on the tooltip's lines don't hide the Firestone", function()
	local W, reminders = Setup()
	Ready(W)
	W.weaponEnchants[0] = {}
	W.tooltipExtra = { "|cff00ff00Firestone 1 (2 hours)|r" }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "colored line")
end)

test("a line about the Firestone in the weapon's stats isn't a Firestone on it", function()
	local W, reminders = Setup()
	Ready(W)
	W.tooltipExtra = { "Equip: Improves the effect of your Firestone by 5%." }
	W.weaponEnchants[0] = { { kind = TEMPORARY, expires = W.now + 300, name = "Lesser Wizard Oil" } }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "weapon", "no Firestone on it")
end)

test("nothing about a Firestone with a fishing pole or no weapon in hand", function()
	local W, reminders = Setup()
	Ready(W)
	W.Wield(6256, FISHING_POLE)
	H.Equal(Lines(W, reminders), "none", "fishing pole")
	W.Wield(nil)
	H.Equal(Lines(W, reminders), "none", "no weapon")
	W.Wield(15000, STAFF)
	H.Equal(Lines(W, reminders), "weapon", "the staff again, without its Firestone")
end)

test("no Firestone reminder until one has been in your bags on this character", function()
	local W, reminders = Setup()
	W.Wield(15000, STAFF)
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "never seen one")
	W.bags[1] = { [7] = { itemID = 1254, itemName = "Lesser Firestone" } }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(Lines(W, reminders), "weapon", "seen")
	W.bags[1] = {}
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(Lines(W, reminders), "weapon", "still reminded after using the last one")
	-- Kept for this character between sessions.
	local W2 = H.NewWorld({ charVariables = W.env.LockeyeCharDB })
	H.LoadAddon(W2, ROOT)
	W2.Wield(15000, STAFF)
	Settle(W2)
	H.Equal(Lines(W2, W2.ns.modules.Reminders), "weapon", "next session")
end)

test("knowing Create Firestone is enough, even with none ever in your bags", function()
	local W, reminders = Setup()
	W.Wield(15000, STAFF)
	W.known["Create Firestone"] = 3000
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "reminded")
	H.Equal(reminders.frame.weapon.note.text, "None in your bags: make one", "make one")
end)

test("/lockeye reminders check says what Lockeye sees of your weapons", function()
	local W = Setup()
	Ready(W)
	W.itemNames[15000] = "Staff of Jordan"
	W.Slash("reminders check")
	H.True(W.Printed("Firestone in your bags: Greater Firestone"), "the Firestone")
	H.True(W.Printed("Main hand: Staff of Jordan (item 15000, class 2, subclass 10)"), "the staff")
	H.True(W.Printed("Enchant 0: kind 0 (1 permanent, 2 temporary, 3 imbue), 0:00 left, on: false"), "the game's list")
	H.True(W.Printed("Enchant 1803: kind 3 (1 permanent, 2 temporary, 3 imbue), 59:58 left, on: true"), "its Firestone")
	H.True(W.Printed("Its tooltip lists: Firestone 1 (60 min)"), "the tooltip's line")
	H.True(W.Printed("Off hand: empty"), "nothing in the off hand")
	H.True(W.Printed("Your buffs: Demon Armor (1086)"), "your buffs")
	H.True(W.Printed("Tooltip line 4: Firestone 1 (60 min)"), "every tooltip line")
	H.True(W.Printed("Weapon stone reminder: your weapon has a Firestone on it."), "why it's quiet")
	W.Wield(6256, FISHING_POLE)
	W.Slash("reminders check")
	H.True(W.Printed("Weapon stone reminder: a fishing pole in your hand."), "fishing")
	W.resting = true
	W.Slash("reminders check")
	H.True(W.Printed("Reminders are quiet in towns and inns"), "says why it's quiet in town")
end)

test("quiet in towns and inns, while dead and on flights", function()
	local W, reminders = Setup()
	Ready(W)
	W.playerBuffs[DEMON_ARMOR_2] = nil
	W.weaponEnchants[0] = {}
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "armor+weapon", "both")
	W.resting = true
	W.Fire("PLAYER_UPDATE_RESTING")
	H.Equal(Lines(W, reminders), "none", "resting")
	W.Slash("reminders resting off")
	H.Equal(Lines(W, reminders), "armor+weapon", "shown in town when asked")
	W.resting = false
	W.dead = true
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "dead")
	W.dead, W.onTaxi = false, true
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "flying")
end)

test("each reminder can be turned off", function()
	local W, reminders = Setup()
	Ready(W)
	W.playerBuffs[DEMON_ARMOR_2] = nil
	W.weaponEnchants[0] = {}
	W.Fire("UNIT_AURA", "player")
	W.Slash("reminders armor off")
	H.Equal(Lines(W, reminders), "weapon", "no armor line")
	W.Slash("reminders firestone off")
	H.Equal(Lines(W, reminders), "none", "no weapon line")
	W.Slash("reminders armor on")
	W.Slash("reminders off")
	H.Equal(Lines(W, reminders), "none", "all off")
end)

test("/lockeye test shows the lines that are turned on", function()
	local W, reminders = Setup()
	Settle(W)
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+weapon+soulstone", "test mode")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "none", "off again")
end)

---------------------------------------------------------------------------
-- Soul Link
---------------------------------------------------------------------------
local SOUL_LINK, SOUL_LINK_BUFF = 19028, 25228

-- Ready, knowing Soul Link, with a Felhunter out and linked.
local function Linked(W)
	Ready(W)
	W.known["Soul Link"] = 0
	W.SummonDemon("Felhunter", {})
	W.playerBuffs[SOUL_LINK_BUFF] = { duration = 0, expires = 0 }
	W.Fire("UNIT_AURA", "player")
	Settle(W)
end

test("a line while Soul Link is off, once you know it", function()
	local W, reminders = Setup()
	Ready(W)
	W.SummonDemon("Felhunter", {})
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "you don't know Soul Link")
	W.known["Soul Link"] = 0
	W.Fire("SPELLS_CHANGED")
	H.Equal(Lines(W, reminders), "soullink", "known, not on")
	local row = reminders.frame.soullink
	H.Equal(row.text.text, "No Soul Link on you", "text")
	H.Equal(row.note.text, "", "a demon is out: no note")
	H.Equal(row.icon.texture, 100000 + SOUL_LINK, "Soul Link's icon")
	W.playerBuffs[SOUL_LINK_BUFF] = { duration = 0, expires = 0 }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "on")
	W.playerBuffs[SOUL_LINK_BUFF] = nil
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "soullink", "clicked off")
	W.Slash("reminders soullink off")
	H.Equal(Lines(W, reminders), "none", "turned off")
	W.Slash("reminders soullink on")
	W.Slash("reminders armor off")
	W.resting = true
	W.Fire("PLAYER_UPDATE_RESTING")
	H.Equal(Lines(W, reminders), "none", "quiet in towns")
end)

test("with no demon out, the line says to summon one", function()
	local W, reminders = Setup()
	Linked(W)
	H.Equal(Lines(W, reminders), "none", "linked")
	W.DismissDemon() -- before the game takes the buff off: no demon is enough
	H.Equal(Lines(W, reminders), "soullink", "no demon, at once")
	Settle(W)
	H.Equal(Lines(W, reminders), "soullink", "no demon")
	H.Equal(reminders.frame.soullink.note.text, "Summon a demon first", "note")
	W.playerBuffs[SOUL_LINK_BUFF] = nil
	W.SummonDemon("Voidwalker", {})
	Settle(W)
	H.Equal(Lines(W, reminders), "soullink", "a new demon isn't linked yet")
	H.Equal(reminders.frame.soullink.note.text, "", "no note with a demon out")
end)

test("in a fight, your demon dying breaks Soul Link, and your cast links the next one", function()
	local W, reminders = Setup()
	Linked(W)
	W.EnterCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "as read before the fight")
	W.units.pet.dead = true
	Settle(W)
	H.Equal(Lines(W, reminders), "soullink", "the demon died")
	H.Equal(reminders.frame.soullink.note.text, "Summon a demon first", "note")
	W.DismissDemon()
	W.SummonDemon("Voidwalker", {}) -- Fel Domination
	W.playerBuffs[SOUL_LINK_BUFF] = nil
	Settle(W)
	H.Equal(Lines(W, reminders), "soullink", "the new demon isn't linked")
	W.playerBuffs[SOUL_LINK_BUFF] = { duration = 0, expires = 0 }
	W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", SOUL_LINK)
	H.Equal(Lines(W, reminders), "none", "linked by your cast")
	W.LeaveCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "read after the fight")
end)

test("no Soul Link line when the game can't say what buffs you have", function()
	local W, reminders = Setup()
	Ready(W)
	local bySpellName = W.env.C_UnitAuras.GetAuraDataBySpellName
	W.env.C_UnitAuras.GetAuraDataBySpellName = function(unit, name, ...)
		if name == "Soul Link" then
			return H.Secret({ name = name })
		end
		return bySpellName(unit, name, ...)
	end
	W.known["Soul Link"] = 0
	W.SummonDemon("Felhunter", {})
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "a hidden answer")
	W.env.C_UnitAuras.GetAuraDataBySpellName = nil
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "no way to ask")
end)

test("in a boss encounter, Soul Link goes by what was read before it", function()
	local W, reminders = Setup()
	Linked(W)
	W.StartEncounter()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "on at the pull")
	W.playerBuffs[SOUL_LINK_BUFF] = nil
	W.EndEncounter()
	H.Equal(Lines(W, reminders), "soullink", "read when the boss dies")
end)

test("in German, Soul Link is found by its ID", function()
	local W, reminders = Setup({ locale = "deDE" })
	Ready(W)
	W.spellNames[SOUL_LINK], W.spellNames[SOUL_LINK_BUFF] = "Seelenverbindung", "Seelenverbindung"
	W.knownSpellIDs[SOUL_LINK] = true
	W.SummonDemon("Teufelsjäger", {})
	Settle(W)
	H.Equal(Lines(W, reminders), "soullink", "known by its ID")
	H.Equal(reminders.frame.soullink.text.text, "No Seelenverbindung on you", "the game's name for it")
	W.playerBuffs[SOUL_LINK_BUFF] = { duration = 0, expires = 0 }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "the buff by its name in German")
end)

test("/lockeye reminders check says what Lockeye sees of Soul Link and your demon", function()
	local W, reminders = Setup()
	Linked(W)
	W.Slash("reminders check")
	H.True(W.Printed("You know Soul Link."), "known")
	H.True(W.Printed("Your demon is out."), "demon out")
	H.True(W.Printed("Soul Link reminder: Soul Link is on you."), "on")
	H.True(W.Printed("Soul Link (25228)"), "the buff with its ID")
	W.DismissDemon()
	W.Slash("reminders check")
	H.True(W.Printed("No demon out."), "no demon")
	H.True(W.Printed("Soul Link reminder: no demon out, so no Soul Link."), "why")
	W.SummonDemon("Imp", {})
	W.playerBuffs[SOUL_LINK_BUFF] = nil
	W.Slash("reminders check")
	H.True(W.Printed("Soul Link reminder: no Soul Link on you."), "off with a demon out")
	W.Slash("reminders soullink off")
	W.Slash("reminders check")
	H.True(W.Printed("Turned off in the options: Soul Link, oil, Well Fed."), "what's off")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+weapon+soulstone", "test mode leaves it out when turned off")
	W.Slash("test")
	W.Slash("reminders soullink on")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+soullink+weapon+soulstone", "test mode shows it once you know it")
end)

test("without Soul Link, the check says so", function()
	local W = Setup()
	Ready(W)
	W.Slash("reminders check")
	H.True(W.Printed("Lockeye doesn't see Soul Link in your spellbook."), "not known")
	H.True(W.Printed("Soul Link reminder: you don't know Soul Link."), "why")
	H.True(W.Printed("No demon out."), "no demon")
end)

---------------------------------------------------------------------------
-- Demonic Sacrifice
---------------------------------------------------------------------------
local DEMONIC_SACRIFICE, TOUCH_OF_SHADOW, FEL_ENERGY = 18788, 18791, 18792

-- Ready, knowing Demonic Sacrifice, with the Succubus sacrificed for Touch of Shadow.
local function Sacrificed(W)
	Ready(W)
	W.known["Demonic Sacrifice"] = 0
	W.playerBuffs[TOUCH_OF_SHADOW] = { duration = 1800, expires = W.now + 1800 }
	W.Fire("UNIT_AURA", "player")
	Settle(W)
end

test("a line while no Demonic Sacrifice buff is on you, once you know it", function()
	local W, reminders = Setup()
	Ready(W)
	W.SummonDemon("Succubus", {})
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "you don't know Demonic Sacrifice")
	W.known["Demonic Sacrifice"] = 0
	W.Fire("SPELLS_CHANGED")
	H.Equal(Lines(W, reminders), "sacrifice", "a demon out, not sacrificed")
	local row = reminders.frame.sacrifice
	H.Equal(row.text.text, "No Demonic Sacrifice on you", "text")
	H.Equal(row.note.text, "Sacrifice your demon", "note")
	H.Equal(row.icon.texture, 100000 + DEMONIC_SACRIFICE, "the spell's icon")
	W.DismissDemon()
	Settle(W)
	H.Equal(row.note.text, "Summon a demon, then sacrifice it", "no demon out")
	W.playerBuffs[FEL_ENERGY] = { duration = 1800, expires = W.now + 1800 } -- the Felhunter's
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "any demon's buff counts")
	W.playerBuffs[FEL_ENERGY] = nil
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "sacrifice", "ran out")
	W.resting = true
	W.Fire("PLAYER_UPDATE_RESTING")
	H.Equal(Lines(W, reminders), "none", "quiet in towns")
	W.resting = false
	W.Fire("PLAYER_UPDATE_RESTING")
	W.Slash("reminders sacrifice off")
	H.Equal(Lines(W, reminders), "none", "turned off")
end)

test("in a boss encounter, even out of combat, Demonic Sacrifice goes by what was read before it", function()
	local W, reminders = Setup()
	Sacrificed(W)
	W.StartEncounter()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "on at the pull")
	W.EndEncounter()
	H.Equal(Lines(W, reminders), "none", "on after")
end)

test("in a fight, Demonic Sacrifice goes by its end time, a demon summoned, and your cast", function()
	local W, reminders = Setup()
	Sacrificed(W)
	W.playerBuffs[TOUCH_OF_SHADOW] = { duration = 1800, expires = W.now + 20 }
	W.Fire("UNIT_AURA", "player")
	W.EnterCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "as read before the fight")
	W.Advance(20)
	H.Equal(Lines(W, reminders), "sacrifice", "ran out mid-fight")
	W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", DEMONIC_SACRIFICE)
	H.Equal(Lines(W, reminders), "none", "sacrificed again")
	W.SummonDemon("Voidwalker", {}) -- summoning one ends it
	Settle(W)
	H.Equal(Lines(W, reminders), "sacrifice", "a demon summoned")
	W.StartEncounter()
	W.LeaveCombat()
	W.DismissDemon()
	W.playerBuffs[TOUCH_OF_SHADOW] = { duration = 1800, expires = W.now + 1800 }
	Settle(W)
	H.Equal(Lines(W, reminders), "sacrifice", "a boss fight: as before")
	W.EndEncounter()
	H.Equal(Lines(W, reminders), "none", "read when the boss dies")
end)

test("knowing Soul Link too: the Soul Link line goes instead, quiet while you've sacrificed", function()
	local W, reminders = Setup()
	Sacrificed(W)
	W.known["Soul Link"] = 0
	W.Fire("SPELLS_CHANGED")
	H.Equal(Lines(W, reminders), "none", "sacrificed: no Soul Link line")
	W.playerBuffs[TOUCH_OF_SHADOW] = nil
	W.SummonDemon("Felhunter", {})
	Settle(W)
	H.Equal(Lines(W, reminders), "soullink", "a demon out, not linked: the Soul Link line only")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+soullink+weapon+soulstone", "test mode leaves the sacrifice line out")
end)

test("with the sacrifice line off, a sacrifice still keeps the Soul Link line quiet", function()
	local W, reminders = Setup()
	Ready(W)
	W.Slash("reminders sacrifice off")
	W.known["Demonic Sacrifice"], W.known["Soul Link"] = 0, 0
	W.playerBuffs[TOUCH_OF_SHADOW] = { duration = 1800, expires = W.now + 1800 }
	W.Fire("SPELLS_CHANGED")
	H.Equal(Lines(W, reminders), "none", "sacrificed")
end)

test("/lockeye reminders check says what Lockeye sees of Demonic Sacrifice", function()
	local W = Setup()
	Sacrificed(W)
	W.Slash("reminders check")
	H.True(W.Printed("You know Demonic Sacrifice."), "known")
	H.True(W.Printed("Demonic Sacrifice reminder: a Demonic Sacrifice buff is on you."), "on")
	H.True(W.Printed("Touch of Shadow (18791)"), "the buff with its ID")
	W.known["Soul Link"] = 0
	W.Slash("reminders check")
	H.True(W.Printed("Soul Link reminder: your demon is sacrificed."), "Soul Link quiet")
	H.True(W.Printed("Demonic Sacrifice reminder: you know Soul Link too, so the Soul Link line goes instead."), "both")
	W.known["Soul Link"] = nil
	W.playerBuffs[TOUCH_OF_SHADOW] = nil
	W.SummonDemon("Imp", {})
	W.Slash("reminders check")
	H.True(W.Printed("Demonic Sacrifice reminder: your demon is out, not sacrificed."), "demon out")
	W.Slash("reminders sacrifice off")
	W.Slash("reminders check")
	H.True(W.Printed("Turned off in the options: Demonic Sacrifice, oil, Well Fed."), "what's off")
	W.Slash("reminders sacrifice on")
	W.Slash("test")
	H.True(W.ns.modules.Reminders.frame.sacrifice:IsShown(), "test mode shows it")
end)

test("without Demonic Sacrifice, the check says so", function()
	local W = Setup()
	Ready(W)
	W.Slash("reminders check")
	H.True(W.Printed("Lockeye doesn't see Demonic Sacrifice in your spellbook."), "not known")
	H.True(W.Printed("Demonic Sacrifice reminder: you don't know Demonic Sacrifice."), "why")
end)

---------------------------------------------------------------------------
-- Healthstone and Soul Shards
---------------------------------------------------------------------------
local SOUL_SHARD, LESSER_HEALTHSTONE = 6265, 5511

-- Puts this many Soul Shards in your bags (bag 1), one per slot as the game has them.
local function Shards(W, count)
	W.bags[1] = {}
	for slot = 1, count do
		W.bags[1][slot] = { itemID = SOUL_SHARD, itemName = "Soul Shard", iconFileID = 6060 }
	end
	W.Fire("BAG_UPDATE_DELAYED")
end

test("a line while you have no Healthstone, once you know Create Healthstone", function()
	local W, reminders = Setup()
	Ready(W)
	Shards(W, 5)
	H.Equal(Lines(W, reminders), "none", "you don't make Healthstones yet")
	W.known["Create Healthstone (Lesser)"] = 3000
	W.Fire("SPELLS_CHANGED")
	H.Equal(Lines(W, reminders), "healthstone", "none in your bags")
	local row = reminders.frame.healthstone
	H.Equal(row.text.text, "No Healthstone in your bags", "text")
	H.Equal(row.note.text, "", "you have Soul Shards to make one")
	W.bags[0][9] = { itemID = LESSER_HEALTHSTONE, itemName = "Lesser Healthstone", iconFileID = 7070 }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(Lines(W, reminders), "none", "made one")
	W.EnterCombat()
	W.bags[0][9] = nil -- used it
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(Lines(W, reminders), "none", "not in a fight")
	W.LeaveCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "healthstone", "after the fight")
	H.Equal(row.icon.texture, 7070, "the last Healthstone's icon")
	Shards(W, 0)
	H.Equal(row.note.text, "No Soul Shards to make one", "no Soul Shards")
	W.resting = true
	W.Fire("PLAYER_UPDATE_RESTING")
	H.Equal(Lines(W, reminders), "none", "quiet in towns")
	W.resting = false
	W.Fire("PLAYER_UPDATE_RESTING")
	W.Slash("reminders healthstone off")
	W.Slash("reminders shards off")
	H.Equal(Lines(W, reminders), "none", "turned off")
end)

test("a line while you're low on Soul Shards, once one has been in your bags", function()
	local W, reminders = Setup()
	Ready(W)
	H.Equal(Lines(W, reminders), "none", "never had a Soul Shard")
	Shards(W, 1)
	H.Equal(Lines(W, reminders), "shards", "1 is low")
	local row = reminders.frame.shards
	H.Equal(row.text.text, "Low on Soul Shards", "text")
	H.Equal(row.note.text, "1 left", "note")
	Shards(W, 3)
	H.Equal(Lines(W, reminders), "none", "3 is enough")
	Shards(W, 0)
	H.Equal(Lines(W, reminders), "shards", "none left")
	H.Equal(row.note.text, "None left", "note")
	W.EnterCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "not in a fight")
	W.LeaveCombat()
	Shards(W, 2)
	W.Slash("reminders shardsmin 2")
	H.Equal(Lines(W, reminders), "none", "2 is enough when low means fewer than 2")
	W.bags[1] = { [1] = { itemID = 99003, itemName = "Soul Shard", stackCount = 1 } }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(row.note.text, "1 left", "by its English name")
	W.resting = true
	W.Fire("PLAYER_UPDATE_RESTING")
	H.Equal(Lines(W, reminders), "none", "quiet in towns")
end)

test("Soul Shards are counted by stack, and the count is kept for this character", function()
	local W, reminders = Setup()
	Ready(W)
	W.bags[2] = { [1] = { itemID = SOUL_SHARD, itemName = "Soul Shard", stackCount = 2 } }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(reminders.frame.shards.note.text, "2 left", "a stack of 2")
	H.True(W.env.LockeyeCharDB.shards.seen, "seen, kept per character")
end)

test("/lockeye reminders check says what Lockeye sees of your Healthstone and Soul Shards", function()
	local W, reminders = Setup()
	Ready(W)
	W.known["Create Healthstone (Lesser)"] = 3000
	Shards(W, 2)
	W.Slash("reminders check")
	H.True(W.Printed("No Healthstone in your bags."), "no Healthstone")
	H.True(W.Printed("You know Create Healthstone."), "the spell")
	H.True(W.Printed("Soul Shards in your bags: 2."), "the count")
	H.True(W.Printed("Healthstone reminder: no Healthstone in your bags."), "Healthstone why")
	H.True(W.Printed("Soul Shard reminder: 2 in your bags, fewer than 3."), "Soul Shard why")
	W.bags[0][9] = { itemID = LESSER_HEALTHSTONE, itemName = "Lesser Healthstone" }
	Shards(W, 4)
	W.Slash("reminders check")
	H.True(W.Printed("Healthstone in your bags: Lesser Healthstone"), "the Healthstone")
	H.True(W.Printed("Healthstone reminder: you have a Healthstone."), "has one")
	H.True(W.Printed("Soul Shard reminder: 4 in your bags."), "enough")
	W.Slash("reminders healthstone off")
	W.Slash("reminders check")
	H.True(W.Printed("Turned off in the options: Healthstone, oil, Well Fed."), "what's off")
	W.Slash("reminders healthstone on")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+weapon+soulstone+healthstone+shards", "test mode")
end)

test("without Create Healthstone or a Soul Shard, the check says why the lines are quiet", function()
	local W = Setup()
	Ready(W)
	W.Slash("reminders check")
	H.True(W.Printed("Healthstone reminder: you don't make Healthstones yet."), "Healthstone")
	H.True(W.Printed("Soul Shard reminder: no Soul Shard has been in your bags yet."), "Soul Shards")
end)

---------------------------------------------------------------------------
-- For leveling: oil and Well Fed
---------------------------------------------------------------------------
local WELL_FED, EATING, FOOD_ICON = 19705, 433, 136000

-- A Lesser Wizard Oil, as Forever shows it: a temporary enchant (kind 2).
local function Oil(W, seconds)
	return { kind = TEMPORARY, id = 2626, expires = W.now + seconds, name = "Lesser Wizard Oil" }
end

-- Ready, with both leveling reminders on, an oil on the staff along with the
-- Firestone, a spare oil in your bags, and Well Fed.
local function ReadyToLevel(W)
	Ready(W)
	W.Slash("reminders oil on")
	W.Slash("reminders food on")
	W.bags[0][5] = { itemID = 20746, itemName = "Lesser Wizard Oil", iconFileID = 5151 }
	W.playerBuffs[WELL_FED] = { duration = 900, expires = W.now + 900 }
	W.weaponEnchants[0] = { Firestone(W, 3600), Oil(W, 1800) }
	W.Fire("BAG_UPDATE_DELAYED")
	W.Fire("WEAPON_ENCHANT_CHANGED")
	W.Fire("UNIT_AURA", "player")
	Settle(W)
end

test("the oil and Well Fed reminders are off at first", function()
	local W, reminders = Setup()
	Ready(W) -- no oil on the staff, not Well Fed
	H.False(reminders.db.oil, "oil off")
	H.False(reminders.db.food, "Well Fed off")
	H.Equal(Lines(W, reminders), "none", "nothing about them")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+weapon+soulstone", "test mode leaves them out")
end)

test("with the oil reminder on, a weapon without oil shows a line, with a note when none are in your bags", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	H.Equal(Lines(W, reminders), "none", "oil and Firestone on")
	W.weaponEnchants[0] = { Firestone(W, 3600), { kind = PERMANENT, name = "Crusader" } }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "oil", "a Firestone or an enchant isn't an oil")
	local row = reminders.frame.oil
	H.Equal(row.text.text, "No oil on your weapon", "text")
	H.Equal(row.note.text, "", "one in your bags: no note")
	H.Equal(row.icon.texture, 5151, "the oil's icon")
	W.bags[0][5] = { itemID = 4402, itemName = "Small Flame Sac" }
	W.bags[1] = { [2] = { itemID = 6371, itemName = "Fire Oil" } }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(row.note.text, "None in your bags", "Fire Oil is for cooking")
	H.Equal(row.icon.texture, 5151, "the last oil's icon")
	W.bags[1][3] = { itemID = 20745, itemName = "Minor Mana Oil" }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(row.note.text, "", "a mana oil counts")
	W.weaponEnchants[0] = { Oil(W, 1800) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "weapon", "the oil on, the Firestone off")
end)

test("an oil running out shows the line without an event", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	W.weaponEnchants[0] = { Firestone(W, 3600), Oil(W, 5) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "on")
	W.Advance(6)
	H.Equal(Lines(W, reminders), "oil", "ran out")
end)

test("without the game's list, the oil's tooltip line counts; with neither, what it read last", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	W.enchantsHidden = true
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "\"Lesser Wizard Oil (30 min)\" on the tooltip")
	W.weaponEnchants[0] = { Firestone(W, 3600) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "oil", "only the Firestone's line")
	W.tooltipHidden = true
	W.weaponEnchants[0] = { Firestone(W, 3600), Oil(W, 1800) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "oil", "can't see the new oil yet: as read last")
	W.enchantsHidden = false
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "the game's list shows it")
	W.tooltipHidden = false
	W.tooltipExtra = { "Use: Restores 10 mana (3 Charges)" }
	W.weaponEnchants[0] = { Firestone(W, 3600) }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "oil", "with the list, the tooltip isn't asked")
end)

test("nothing about oil with a fishing pole or no weapon in hand", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	W.Wield(6256, FISHING_POLE)
	H.Equal(Lines(W, reminders), "none", "fishing pole")
	W.Wield(nil)
	H.Equal(Lines(W, reminders), "none", "no weapon")
	W.Wield(15000, STAFF)
	H.Equal(Lines(W, reminders), "weapon+oil", "the staff again, bare")
end)

test("with the Well Fed reminder on, a line while you aren't Well Fed, but not in a fight", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	H.Equal(Lines(W, reminders), "none", "Well Fed")
	W.playerBuffs[WELL_FED] = nil
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "food", "not Well Fed")
	H.Equal(reminders.frame.food.text.text, "Not Well Fed", "text")
	H.Equal(reminders.frame.food.icon.texture, FOOD_ICON, "the food icon")
	W.playerBuffs[EATING] = { duration = 30, expires = W.now + 30, icon = 133945 }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "food", "eating isn't Well Fed yet")
	W.playerBuffs[EATING] = nil
	-- Another food's buff, by its icon.
	W.spellNames[18192] = "Increased Agility"
	W.playerBuffs[18192] = { duration = 600, expires = W.now + 30, icon = FOOD_ICON }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "a food buff by its icon")
	W.EnterCombat()
	W.Advance(31)
	H.Equal(Lines(W, reminders), "none", "ran out in a fight: nothing until it's over")
	W.LeaveCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "food", "after the fight")
	W.EnterCombat()
	H.Equal(Lines(W, reminders), "none", "goes away when a fight starts")
end)

test("no Well Fed line when the game can't say what buffs you have", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	W.playerBuffs[WELL_FED] = nil
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "food", "not Well Fed")
	local byIndex = W.env.C_UnitAuras.GetAuraDataByIndex
	W.env.C_UnitAuras.GetAuraDataByIndex = function(...)
		local aura = byIndex(...)
		return aura and H.Secret(aura)
	end
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "buffs hidden")
	W.env.C_UnitAuras.GetAuraDataByIndex = nil
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "no way to ask")
end)

test("in a fight, the check says what Lockeye read of Well Fed before it", function()
	local W = Setup()
	ReadyToLevel(W)
	W.EnterCombat()
	W.Slash("reminders check")
	H.True(W.Printed("Well Fed reminder: you're Well Fed."), "as read before the fight")
end)

test("the leveling reminders are quiet in towns, turn off, and show in test mode once on", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	W.playerBuffs[WELL_FED] = nil
	W.weaponEnchants[0] = { Firestone(W, 3600) }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "oil+food", "both")
	W.resting = true
	W.Fire("PLAYER_UPDATE_RESTING")
	H.Equal(Lines(W, reminders), "none", "resting")
	W.resting = false
	W.Fire("PLAYER_UPDATE_RESTING")
	W.Slash("reminders oil off")
	H.Equal(Lines(W, reminders), "food", "no oil line")
	W.Slash("reminders food off")
	H.Equal(Lines(W, reminders), "none", "no Well Fed line")
	W.Slash("reminders oil on")
	W.Slash("reminders food on")
	W.Slash("reminders off")
	H.Equal(Lines(W, reminders), "none", "all off")
	W.Slash("reminders on")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+weapon+soulstone+oil+food", "test mode")
	W.Slash("reminders armor off")
	H.Equal(Lines(W, reminders), "weapon+soulstone+oil+food", "test mode, armor turned off")
end)

test("/lockeye reminders check says what Lockeye sees of your oil and Well Fed", function()
	local W = Setup()
	Ready(W)
	W.Slash("reminders check")
	H.True(W.Printed("No wizard oil or mana oil in your bags."), "no oil")
	H.True(W.Printed("Oil reminder: your weapon has no oil."), "the oil")
	H.True(W.Printed("Well Fed reminder: you're not Well Fed."), "Well Fed")
	H.True(W.Printed("Turned off in the options: oil, Well Fed."), "what's off")
	ReadyToLevel(W)
	W.Slash("reminders check")
	H.True(W.Printed("Oil in your bags: Lesser Wizard Oil"), "oil in your bags")
	H.True(W.Printed("Oil reminder: your weapon has an oil on it."), "an oil on")
	H.True(W.Printed("Well Fed reminder: you're Well Fed."), "Well Fed on")
	H.True(W.Printed("Your buffs: Demon Armor (1086), Well Fed (19705)"), "your buffs")
	W.Slash("reminders off")
	W.Slash("reminders check")
	H.True(W.Printed("Reminders are turned off in the options."), "all off")
end)

---------------------------------------------------------------------------
-- Other languages: spells and items by their IDs
---------------------------------------------------------------------------
test("in German, the stone, oil and Well Fed are found by their IDs", function()
	local W, reminders = Setup({ locale = "deDE" })
	W.spellNames[17951], W.spellNames[19705] = "Feuerstein herstellen", "Satt"
	W.known["Feuerstein herstellen"] = 3000
	W.Wield(15000, STAFF)
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "knows Feuerstein herstellen")
	local row = reminders.frame.weapon
	H.Equal(row.note.text, "None in your bags: make one", "none in your bags")
	W.bags[0] = { [3] = { itemID = 1254, itemName = "Geringer Feuerstein", iconFileID = 4242 } }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(row.note.text, "", "a Geringer Feuerstein in your bags")
	W.weaponEnchants[0] = { { kind = IMBUE, id = 1803, expires = W.now + 3600, name = "Feuerstein 1" } }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "the imbue")
	W.Slash("reminders oil on")
	H.Equal(Lines(W, reminders), "oil", "no oil")
	H.Equal(reminders.frame.oil.note.text, "None in your bags", "no oil in your bags")
	W.bags[0][4] = { itemID = 20746, itemName = "Geringes Zauberöl" }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(reminders.frame.oil.note.text, "", "a Geringes Zauberöl in your bags")
	-- Without the game's list, the German tooltip ("Feuerstein 1 (60 min)")
	-- isn't read as an oil or as no stone: as read before.
	W.enchantsHidden = true
	Settle(W)
	H.Equal(Lines(W, reminders), "oil", "as read before")
	W.enchantsHidden = false
	W.Slash("reminders food on")
	H.Equal(Lines(W, reminders), "oil+food", "not Satt")
	W.playerBuffs[19705] = { duration = 900, expires = W.now + 900 }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "oil", "Satt")
end)

test("knowing Create Firestone by its spell ID alone is enough", function()
	local W, reminders = Setup({ locale = "frFR" })
	W.knownSpellIDs[6366] = true
	W.Wield(15000, STAFF)
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "reminded")
end)

---------------------------------------------------------------------------
-- Spellstone
---------------------------------------------------------------------------
test("a Spellstone counts like a Firestone, and the line names the stones you make", function()
	local W, reminders = Setup()
	W.known["Create Spellstone"] = 5000
	W.Wield(15000, STAFF)
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "knows Create Spellstone")
	local row = reminders.frame.weapon
	H.Equal(row.text.text, "No Spellstone on your weapon", "a Spellstone")
	W.known["Create Firestone"] = 3000
	W.Fire("SPELLS_CHANGED")
	H.Equal(row.text.text, "No Firestone or Spellstone on your weapon", "both")
	W.bags[0] = { [2] = { itemID = 13602, itemName = "Greater Spellstone", iconFileID = 4343 } }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(row.note.text, "", "a Spellstone in your bags")
	H.Equal(row.icon.texture, 4343, "its icon")
	W.bags[0] = { [2] = { itemID = 99001, itemName = "Master Spellstone" } }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(row.note.text, "", "one Lockeye doesn't know by ID, by its English name")
	W.weaponEnchants[0] = { { kind = IMBUE, id = 2000, expires = W.now + 3600, name = "Spellstone 1" } }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "a Spellstone on")
	W.weaponEnchants[0] = { { kind = IMBUE, id = 2000, expires = W.now + 3600, name = "Spellstone 1", listed = false } }
	W.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W, reminders), "none", "its tooltip line, \"Spellstone 1 (60 min)\"")
end)

test("a Spellstone in your bags, or a stone on your weapon, turns the weapon line on", function()
	local W, reminders = Setup()
	W.bags[0] = { [2] = { itemID = 5522, itemName = "Spellstone" } }
	W.Fire("BAG_UPDATE_DELAYED")
	W.Wield(15000, STAFF)
	Settle(W)
	H.Equal(Lines(W, reminders), "weapon", "a Spellstone seen")
	H.Equal(reminders.frame.weapon.text.text, "No Spellstone on your weapon", "named")
	local W2, reminders2 = Setup()
	W2.Wield(15000, STAFF)
	W2.weaponEnchants[0] = { Firestone(W2, 60) }
	W2.Fire("WEAPON_ENCHANT_CHANGED")
	H.Equal(Lines(W2, reminders2), "none", "a stone on, never seen before")
	W2.Advance(61)
	H.Equal(Lines(W2, reminders2), "weapon", "it ran out")
end)

---------------------------------------------------------------------------
-- Soulstone
---------------------------------------------------------------------------
local SOULSTONE, SOULSTONE_BUFF = 16893, 20763

-- Ready, knowing Create Soulstone, with a Soulstone in your bags (and armor
-- that lasts through the cooldown).
local function ReadyToStone(W)
	Ready(W)
	W.playerBuffs[DEMON_ARMOR_2] = { duration = 7200, expires = W.now + 7200 }
	W.known["Create Soulstone"] = 3000
	W.bags[0][7] = { itemID = SOULSTONE, itemName = "Soulstone", iconFileID = 4545 }
	W.Fire("BAG_UPDATE_DELAYED")
	Settle(W)
end

test("a ready Soulstone shows a line saying to put it on yourself when you're alone", function()
	local W, reminders = Setup()
	Ready(W)
	H.Equal(Lines(W, reminders), "none", "you don't make Soulstones yet")
	local row = reminders.frame.soulstone
	W.known["Create Soulstone"] = 3000
	Settle(W)
	H.Equal(Lines(W, reminders), "soulstone", "knows Create Soulstone")
	H.Equal(row.note.text, "None in your bags: make one", "none made yet")
	ReadyToStone(W)
	H.Equal(Lines(W, reminders), "soulstone", "ready")
	H.Equal(row.text.text, "Soulstone ready", "text")
	H.Equal(row.note.text, "Put it on yourself", "alone")
	H.Equal(row.icon.texture, 4545, "the Soulstone's icon")
	W.playerBuffs[SOULSTONE_BUFF] = { duration = 1800, expires = W.now + 1800 }
	W.Fire("UNIT_AURA", "player")
	H.Equal(Lines(W, reminders), "none", "one on you already")
	W.playerBuffs[SOULSTONE_BUFF] = nil
	W.Fire("UNIT_AURA", "player")
	W.EnterCombat()
	H.Equal(Lines(W, reminders), "none", "not in a fight")
	W.LeaveCombat()
	Settle(W)
	H.Equal(Lines(W, reminders), "soulstone", "after the fight")
	W.Slash("reminders soulstone off")
	H.Equal(Lines(W, reminders), "none", "turned off")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+weapon", "test mode leaves it out when turned off")
end)

test("using a Soulstone hides the line for its 30-minute cooldown", function()
	local W, reminders = Setup()
	ReadyToStone(W)
	W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", SOULSTONE_BUFF)
	W.bags[0][7] = nil
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(Lines(W, reminders), "none", "used")
	W.Advance(29 * 60, 1)
	H.Equal(Lines(W, reminders), "none", "29 minutes later")
	W.Advance(61, 1)
	H.Equal(Lines(W, reminders), "soulstone", "30 minutes later")
	H.Equal(reminders.frame.soulstone.note.text, "None in your bags: make one", "none left")
	-- The game's cooldown on a Soulstone in your bags.
	W.bags[0][7] = { itemID = SOULSTONE, itemName = "Soulstone" }
	W.itemCooldowns[SOULSTONE] = { start = W.now - 600, duration = 1800 }
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(Lines(W, reminders), "none", "the game says 20 minutes left")
	-- The stone leaves your bags, and the game says no more: as it said.
	W.bags[0][7], W.itemCooldowns[SOULSTONE] = nil, nil
	W.Fire("BAG_UPDATE_DELAYED")
	H.Equal(Lines(W, reminders), "none", "remembered")
	W.Advance(20 * 60 + 1, 1)
	H.Equal(Lines(W, reminders), "soulstone", "its cooldown is up")
end)

test("the Soulstone's cooldown is kept for this character between sessions", function()
	local W, reminders = Setup()
	ReadyToStone(W)
	W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", SOULSTONE_BUFF)
	H.Equal(Lines(W, reminders), "none", "used")
	local W2 = H.NewWorld({ charVariables = W.env.LockeyeCharDB })
	H.LoadAddon(W2, ROOT)
	local reminders2 = W2.ns.modules.Reminders
	Settle(W2)
	H.Equal(Lines(W2, reminders2), "none", "still on cooldown next session")
	W2.Advance(31 * 60, 1)
	H.Equal(Lines(W2, reminders2), "soulstone", "ready")
end)

test("in a group, the Soulstone line names a healer who doesn't have one", function()
	local W, reminders = Setup()
	ReadyToStone(W)
	local note = reminders.frame.soulstone.note
	local ana, tom = { name = "Ana", role = "HEALER" }, { name = "Tom", role = "TANK" }
	W.SetGroup({ tom, ana })
	H.Equal(note.text, "Put it on Ana", "the healer")
	ana.buffs[20707] = { duration = 1800, expires = W.now + 1800 } -- from another warlock
	Settle(W)
	H.Equal(note.text, "Put it on yourself", "the healer has one")
	W.playerBuffs[SOULSTONE_BUFF] = { duration = 1800, expires = W.now + 1800 }
	W.Fire("UNIT_AURA", "player")
	H.Equal(note.text, "Put it on someone without one", "the healer and you have one")
	W.playerBuffs[SOULSTONE_BUFF] = nil
	W.SetGroup({ { name = "Bo" } })
	H.Equal(note.text, "Put it on your healer", "no roles picked")
	W.SetGroup({ { name = "Ana", role = "HEALER", dead = true }, { name = "Eve", role = "HEALER" } })
	H.Equal(note.text, "Put it on Eve", "not the dead one")
	W.SetGroup({ { name = "Tom", role = "TANK" }, { name = "Ana", role = "HEALER" } }, true)
	H.Equal(note.text, "Put it on Ana", "in a raid")
	W.SetGroup(nil)
	H.Equal(note.text, "Put it on yourself", "alone again")
end)

test("in a boss encounter, the Soulstone and Well Fed lines wait until the boss dies", function()
	local W, reminders = Setup()
	ReadyToLevel(W)
	W.known["Create Soulstone"] = 3000
	W.bags[0][7] = { itemID = SOULSTONE, itemName = "Soulstone", iconFileID = 4545 }
	W.Fire("BAG_UPDATE_DELAYED")
	Settle(W)
	H.Equal(Lines(W, reminders), "soulstone", "Soulstone ready, Well Fed")
	W.StartEncounter() -- out of combat, your buffs hidden
	Settle(W)
	H.Equal(Lines(W, reminders), "none", "Well Fed as read before; no Soulstone line")
	W.Slash("reminders check")
	H.True(W.Printed("In a boss fight your buffs can't be read, so Lockeye goes by what it saw before it."), "the check says why")
	H.True(W.Printed("Soulstone reminder: quiet in a fight."), "Soulstone quiet")
	H.True(W.Printed("Well Fed reminder: you're Well Fed."), "Well Fed as read before")
	W.playerBuffs[WELL_FED] = nil
	W.EndEncounter()
	H.Equal(Lines(W, reminders), "soulstone+food", "both after the boss dies")
end)

test("/lockeye reminders check says what Lockeye sees of your Soulstone and stones", function()
	local W = Setup()
	ReadyToStone(W)
	W.Slash("reminders check")
	H.True(W.Printed("Game language: enUS"), "the language")
	H.True(W.Printed("Soulstone in your bags: Soulstone"), "the Soulstone")
	H.True(W.Printed("You know Create Soulstone."), "the spell")
	H.True(W.Printed("No Spellstone in your bags."), "no Spellstone")
	H.True(W.Printed("Lockeye doesn't see Create Spellstone in your spellbook."), "no Create Spellstone")
	H.True(W.Printed("Soulstone cooldown: ready."), "ready")
	H.True(W.Printed("Soulstone reminder: your Soulstone is ready. Put it on yourself."), "the reminder")
	W.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", SOULSTONE_BUFF)
	W.Slash("reminders soulstone off")
	W.Slash("reminders check")
	H.True(W.Printed("Soulstone cooldown: 30 min left."), "on cooldown")
	H.True(W.Printed("Soulstone reminder: your Soulstone is on cooldown."), "why")
	H.True(W.Printed("Turned off in the options: Soulstone, oil, Well Fed."), "what's off")
end)

test("stays off for other classes", function()
	local W = H.NewWorld({ class = "PRIEST" })
	H.LoadAddon(W, ROOT)
	H.False(W.ns.modules.Reminders.enabled, "off")
	W.Wield(15000, STAFF)
	Settle(W)
end)

return tests
