-- Tests for the reminders: your armor spell is off, or your weapon has no Firestone.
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

-- Which lines show: "armor", "weapon", both ("armor+weapon") or "none".
local function Lines(W, reminders)
	local frame = reminders.frame
	if not frame:IsShown() then
		return "none"
	end
	local shown = {}
	if frame.armor:IsShown() then
		shown[#shown + 1] = "armor"
	end
	if frame.weapon:IsShown() then
		shown[#shown + 1] = "weapon"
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
	H.True(W.Printed("Firestone reminder: your weapon has a Firestone on it."), "why it's quiet")
	W.Wield(6256, FISHING_POLE)
	W.Slash("reminders check")
	H.True(W.Printed("Firestone reminder: a fishing pole in your hand."), "fishing")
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

test("/lockeye test shows both lines", function()
	local W, reminders = Setup()
	Settle(W)
	W.Slash("test")
	H.Equal(Lines(W, reminders), "armor+weapon", "test mode")
	W.Slash("test")
	H.Equal(Lines(W, reminders), "none", "off again")
end)

test("stays off for other classes", function()
	local W = H.NewWorld({ class = "PRIEST" })
	H.LoadAddon(W, ROOT)
	H.False(W.ns.modules.Reminders.enabled, "off")
	W.Wield(15000, STAFF)
	Settle(W)
end)

return tests
