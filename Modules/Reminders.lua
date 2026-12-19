-- Reminders: a line on screen while your armor spell is off, one while Soul
-- Link is off (once you know it), one while the weapon in your main hand has
-- no Firestone or Spellstone on it, and one when your Soulstone is ready to
-- use again, so you can put them back up before the next fight. Also one
-- while you have no Healthstone (once you know Create Healthstone), and one
-- while you're low on Soul Shards. For leveling, two more you turn on in the options
-- (off at first): one while your weapon has no oil, and one while you aren't
-- Well Fed.
--
-- All of them stay away in towns and inns (unless you turn that off), while
-- you're dead and on flights. The weapon lines also stay away while you hold
-- a fishing pole, or no weapon. The stone line waits until you know Create
-- Firestone or Create Spellstone (or Lockeye has seen a stone in your bags or
-- on your weapon on this character), so a warlock who can't make one yet
-- isn't told to use one. The Well Fed and Soulstone lines stay away in
-- fights. /lockeye reminders check prints what Lockeye sees.
--
-- Languages: spells and items are found by their IDs, which are the same in
-- every language (the game gives their names in the client's language). The
-- English names are only a fallback, and the weapon's tooltip, whose lines
-- are in the client's language, is only read in English.
--
-- Armor: Demon Skin, Demon Armor or Fel Armor, whichever you know (any of them
-- on counts). Out of combat your buffs are read by name, which covers every
-- rank. In combat, and all through a boss encounter even out of combat, the
-- game keeps your buffs from addons (ns.AurasHidden), so the line goes by
-- what was read before, your own armor casts (which stay readable), and the
-- end time read before.
--
-- Demonic Sacrifice: the talent that sacrifices your demon for a buff (one
-- per demon). A line while none of those buffs is on you, saying to sacrifice
-- your demon, or to summon one first. Read like the armor; in fights its end
-- time counts, and a demon out means it's gone (summoning one ends it). If you
-- know Soul Link too, the Soul Link line goes instead, and stays quiet while a
-- sacrifice buff is on you.
--
-- Healthstone and Soul Shards: counted in your bags, by item ID or English
-- name. Both lines stay away in fights; the Healthstone one notes when you
-- have no Soul Shard to make one, and the Soul Shard one starts once one has
-- been in your bags on this character.
--
-- Soul Link: the Demonology talent, a buff on you while your demon is out.
-- Read like the armor; in fights, a demon that's gone or dead takes Soul Link
-- with it (the line shows then, so you can link the next one), and your own
-- Soul Link cast puts it on. With no demon out, the line says to summon one.
--
-- Weapon: on Forever the Firestone and the Spellstone are weapon buffs, and
-- an oil ("Lesser Wizard Oil (5 min)") can be on a weapon along with one. The
-- game's list of weapon enchants (C_Item.GetWeaponEnchantInfo) has the stone
-- as an imbue (kind 3; enchant 1803 for Firestone 1) and an oil as a
-- temporary enchant (kind 2), so an imbue on the main hand is the stone. Its
-- line on the weapon's tooltip (C_TooltipInfo.GetInventoryItem, where addons
-- get "Firestone 1 (2 |4hour:hours;)") also counts. When neither can be read,
-- Lockeye goes by what it read last. (The pink icon in the buff bar is the
-- game showing the weapon buff; there's no Firestone buff on you.)
--
-- Oil: a temporary enchant (kind 2) in that same list. When the game won't
-- give the list, a timed line on the weapon's tooltip that isn't the stone's
-- counts, and when it shows neither, what it read last.
--
-- Well Fed: read from your buffs out of combat, by its name or its icon (the
-- same for every food's Well Fed).
--
-- Soulstone: using one has a 30-minute cooldown, shared by every Soulstone.
-- Lockeye reads it from a Soulstone in your bags, and remembers when you used
-- one (for when there's none left in your bags). When it's up, the line says
-- who to put it on: a healer in your group who doesn't have one (another
-- warlock may have put one on already), else you.
local _, ns = ...
local L = ns.L

local Reminders = ns:NewModule("Reminders", {
	enabled = true,
	armor = true, -- remind me when my armor spell is off
	soullink = true, -- remind me when Soul Link is off (once I know it)
	sacrifice = true, -- remind me when I haven't sacrificed my demon (once I know Demonic Sacrifice)
	firestone = true, -- remind me when my weapon has no Firestone or Spellstone
	soulstone = true, -- remind me when my Soulstone is ready
	healthstone = true, -- remind me when I have no Healthstone (once I know Create Healthstone)
	shards = true, -- remind me when I'm low on Soul Shards
	shardsMin = 3, -- fewer Soul Shards than this is low
	oil = false, -- for leveling: remind me when my weapon has no oil
	food = false, -- for leveling: remind me when I'm not Well Fed
	hideResting = true, -- not in towns and inns
	position = { x = 0, y = 230 }, -- center relative to the screen center: above your character
	scale = 1,
	color = { 1, 0.45, 0.2 },
})
Reminders.title = L["Reminders"]
Reminders.slashPrefix = "reminders"

-- Spells by spell ID, every rank, with the English name as a fallback. The
-- last armor you know is the one the reminder names.
local ARMORS = { { 687, "Demon Skin" }, { 706, "Demon Armor" }, { 28176, "Fel Armor" } }
local SOUL_LINK = { { 19028, "Soul Link" } } -- the talent; its buff has the same name
local DEMONIC_SACRIFICE = { { 18788, "Demonic Sacrifice" } }
-- Its buffs, one per demon: Imp, Voidwalker, Succubus, Felhunter.
local SACRIFICE_BUFFS = { { 18789, "Burning Wish" }, { 18790, "Fel Stamina" }, { 18791, "Touch of Shadow" },
	{ 18792, "Fel Energy" } }
local CREATE_FIRESTONE = { { 6366, "Create Firestone (Lesser)" }, { 17951, "Create Firestone" },
	{ 17952, "Create Firestone (Greater)" }, { 17953, "Create Firestone (Major)" } }
local CREATE_SPELLSTONE = { { 2362, "Create Spellstone" }, { 17727, "Create Spellstone (Greater)" },
	{ 17728, "Create Spellstone (Major)" } }
local CREATE_SOULSTONE = { { 693, "Create Soulstone (Minor)" }, { 20752, "Create Soulstone (Lesser)" },
	{ 20755, "Create Soulstone" }, { 20756, "Create Soulstone (Greater)" }, { 20757, "Create Soulstone (Major)" } }
local CREATE_HEALTHSTONE = { { 6201, "Create Healthstone (Minor)" }, { 6202, "Create Healthstone (Lesser)" },
	{ 5699, "Create Healthstone" }, { 11729, "Create Healthstone (Greater)" }, { 11730, "Create Healthstone (Major)" } }
-- The buff a Soulstone puts on someone, every rank (using one casts it).
local SOULSTONE_BUFFS = { 20707, 20762, 20763, 20764, 20765 }
local WELL_FED = 19705 -- a Well Fed buff, for the name in the client's language
-- Items by item ID, with part of the English name as a fallback.
local FIRESTONES = { ids = { [1254] = true, [13699] = true, [13700] = true, [13701] = true }, names = { "Firestone" } }
local SPELLSTONES = { ids = { [5522] = true, [13602] = true, [13603] = true }, names = { "Spellstone" } }
local SOULSTONES = { ids = { [5232] = true, [16892] = true, [16893] = true, [16895] = true, [16896] = true }, names = { "Soulstone" } }
-- Every Healthstone, with the ones Improved Healthstone makes.
local HEALTHSTONES = { ids = { [5512] = true, [5511] = true, [5509] = true, [5510] = true, [9421] = true,
	[19004] = true, [19005] = true, [19006] = true, [19007] = true, [19008] = true, [19009] = true, [19010] = true,
	[19011] = true, [19012] = true, [19013] = true }, names = { "Healthstone" } }
local SOUL_SHARDS = { ids = { [6265] = true }, names = { "Soul Shard" } }
local OILS = { ids = { [20744] = true, [20745] = true, [20746] = true, [20747] = true, [20748] = true, [20749] = true,
	[20750] = true, [23123] = true }, names = { "Wizard Oil", "Mana Oil" } }

local SOULSTONE_COOLDOWN = 30 * 60
local MAIN_HAND_SLOT, OFF_HAND_SLOT = 16, 17 -- INVSLOT_MAINHAND, INVSLOT_OFFHAND
local MAIN_HAND = Enum and Enum.WeaponSlot and Enum.WeaponSlot.MainHand or 0
local OFF_HAND = Enum and Enum.WeaponSlot and Enum.WeaponSlot.OffHand or 1
local WEAPON = Enum and Enum.ItemClass and Enum.ItemClass.Weapon or 2
local FISHING_POLE = Enum and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole or 20
local IMBUE = Enum and Enum.ItemEnchantType and Enum.ItemEnchantType.Imbue or 3
local TEMPORARY = Enum and Enum.ItemEnchantType and Enum.ItemEnchantType.Temporary or 2
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
local CHECK_SECONDS = 1 -- buffs run out without always saying so
local FIRESTONE_ICON = "Interface\\Icons\\INV_Ammo_FireTar"
local SOULSTONE_ICON = "Interface\\Icons\\Spell_Shadow_SoulGem"
local SOUL_LINK_ICON = "Interface\\Icons\\Spell_Shadow_GatherShadows"
local SACRIFICE_ICON = "Interface\\Icons\\Spell_Shadow_PsychicScream"
local HEALTHSTONE_ICON = "Interface\\Icons\\INV_Stone_04"
local SOUL_SHARD_ICON = "Interface\\Icons\\INV_Misc_Gem_Amethyst_02"
local OIL_ICON = "Interface\\Icons\\INV_Potion_105"
local WELL_FED_ICON = 136000 -- Interface\Icons\Spell_Misc_Food, every Well Fed's icon
local ROW_HEIGHT = 28

-- Kept per character (LockeyeCharDB):
local charDB -- .firestone: { seen = a Firestone was in your bags, spellstone = a Spellstone was,
--              imbue = a stone was on your weapon, icon = the last stone's icon }
local oilDB -- .oil: { icon = the icon of the last oil in your bags }
local soulDB -- .soulstone: { seen = one was in your bags, readyAt = when its cooldown ends (time()), icon }
local healthDB -- .healthstone: { icon = the last Healthstone's icon }
local shardDB -- .shards: { seen = a Soul Shard was in your bags }
local state = {
	sig = nil, -- what the last check found, to tell when it changes
	armorOff = false,
	weaponBare = false,
	soulReady = false,
	oilBare = false,
	unfed = false,
	armor = nil, -- your armor spell: true on, false off, nil not read yet
	armorEnds = nil, -- when it runs out (GetTime), if known
	soulLink = nil, -- Soul Link: true on, false off, nil not read yet
	linkOff = false,
	linkNote = nil, -- "Summon a demon first" while no demon is out
	sacrifice = nil, -- a Demonic Sacrifice buff: true on, false off, nil not read yet
	sacrificeEnds = nil, -- when it runs out (GetTime), if known
	sacrificeOff = false,
	sacrificeNote = nil,
	fed = nil, -- Well Fed: true on, false off, nil not read yet
	inBags = false, -- a Firestone or Spellstone is in your bags
	soulInBags = false,
	healthInBags = false, -- a Healthstone is in your bags
	healthOff = false,
	shards = 0, -- Soul Shards in your bags
	shardsLow = false,
	oilInBags = false,
	stoneName = "Firestone", -- "Firestone", "Spellstone" or "Firestone or Spellstone"
	soulNote = nil, -- who to put your Soulstone on
	nextCheck = 0,
	test = false,
	preview = false,
}

local function Text(value)
	value = ns.Readable(value)
	return type(value) == "string" and value ~= "" and value or nil
end

local function SpellName(id, fallback)
	return C_Spell.GetSpellName and Text(C_Spell.GetSpellName(id)) or fallback
end

local function English()
	return (ns.locale or "enUS"):sub(1, 2) == "en"
end

-- Whether you know any of these spells: by spell ID, by its name in your
-- language, or by its English name.
local function Knows(spells)
	for _, spell in ipairs(spells) do
		if C_SpellBook and C_SpellBook.IsSpellKnown then
			local ok, known = pcall(C_SpellBook.IsSpellKnown, spell[1])
			if ok and ns.Readable(known) then
				return true
			end
		end
		if C_Spell.GetSpellInfo then
			for _, name in ipairs({ SpellName(spell[1], spell[2]), L[spell[2]] }) do
				if ns.Readable(C_Spell.GetSpellInfo(name)) then -- by name: only spells you know
					return true
				end
			end
		end
	end
	return false
end

-- Whether a bag item is of this kind: by item ID, or by its English name.
local function IsKind(info, kind)
	local itemID, name = ns.Readable(info.itemID), Text(info.itemName)
	if itemID and kind.ids[itemID] then
		return true
	end
	if name then
		name = name:lower()
		for _, part in ipairs(kind.names) do
			if name:find(L[part]:lower(), 1, true) then
				return true
			end
		end
	end
	return false
end

-- Calls fn(info) for each item in your bags.
local function EachInBags(fn)
	if not (C_Container and C_Container.GetContainerNumSlots) then
		return
	end
	for bag = 0, LAST_BAG do
		for slot = 1, ns.Readable(C_Container.GetContainerNumSlots(bag), 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if type(info) == "table" and fn(info) then
				return
			end
		end
	end
end

-- The first item in your bags of this kind.
local function FindInBags(kind)
	local found
	EachInBags(function(info)
		if IsKind(info, kind) then
			found = info
			return true
		end
	end)
	return found
end

-- How many items of this kind are in your bags.
local function CountInBags(kind)
	local count = 0
	EachInBags(function(info)
		if IsKind(info, kind) then
			count = count + ns.Readable(info.stackCount, 1)
		end
	end)
	return count
end

---------------------------------------------------------------------------
-- Armor
---------------------------------------------------------------------------
-- The armor spells you know, in the order above: { { id =, name = }, ... }.
local function KnownArmors()
	local list = {}
	for _, armor in ipairs(ARMORS) do
		local name = SpellName(armor[1], armor[2])
		if C_Spell.GetSpellInfo and ns.Readable(C_Spell.GetSpellInfo(name)) then -- by name: only spells you know
			list[#list + 1] = { id = armor[1], name = name }
		end
	end
	return list
end

local function IsArmor(spellID)
	if spellID == nil or ns.IsSecret(spellID) then
		return false
	end
	local name = C_Spell.GetSpellName and Text(C_Spell.GetSpellName(spellID))
	for _, armor in ipairs(ARMORS) do
		if spellID == armor[1] or (name and name == SpellName(armor[1], armor[2])) then
			return true
		end
	end
	return false
end

-- Reads your armor from your buffs, out of combat. While the game hides your
-- buffs (in combat, or a boss encounter) it keeps what it knew, and an armor
-- known to have run out has run out.
function Reminders:ReadArmor(now, armors)
	if ns.AurasHidden() then
		if state.armor and state.armorEnds and now >= state.armorEnds then
			state.armor, state.armorEnds = false, nil
		end
		return
	end
	if not C_UnitAuras.GetAuraDataBySpellName then
		state.armor, state.armorEnds = nil, nil -- can't tell
		return
	end
	for _, armor in ipairs(armors) do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", armor.name, "HELPFUL")
		aura = ok and ns.Readable(aura) or nil
		if type(aura) == "table" then
			local expires = ns.Readable(aura.expirationTime)
			state.armor = true
			state.armorEnds = type(expires) == "number" and expires > 0 and expires or nil
			return
		end
	end
	state.armor, state.armorEnds = false, nil
end

---------------------------------------------------------------------------
-- Soul Link
---------------------------------------------------------------------------
local function SoulLinkName()
	return SpellName(SOUL_LINK[1][1], L[SOUL_LINK[1][2]])
end

-- Whether a spell ID from a cast is this spell (by ID, or by name for other ranks).
local function IsSpell(spells, spellID)
	if spellID == nil or ns.IsSecret(spellID) then
		return false
	end
	return spellID == spells[1][1]
		or (C_Spell.GetSpellName and Text(C_Spell.GetSpellName(spellID))) == SpellName(spells[1][1], L[spells[1][2]])
end

local function IsSoulLink(spellID)
	return IsSpell(SOUL_LINK, spellID)
end

-- Whether your demon is out: true, false (none, or dead), nil when the game won't say.
local function DemonOut()
	local exists = UnitExists("pet")
	if ns.IsSecret(exists) then
		return nil
	end
	if not exists then
		return false
	end
	return not ns.Readable(UnitIsDeadOrGhost("pet"), false)
end

-- Reads Soul Link from your buffs. While the game hides them (in combat, or
-- a boss encounter) it keeps what it knew; a demon that's gone takes Soul
-- Link with it either way.
function Reminders:ReadSoulLink(demon)
	if demon == false then
		state.soulLink = false
		return
	end
	if ns.AurasHidden() or not C_UnitAuras.GetAuraDataBySpellName then
		return
	end
	local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", SoulLinkName(), "HELPFUL")
	if not ok or ns.IsSecret(aura) then
		return -- can't tell
	end
	state.soulLink = type(aura) == "table"
end

-- Reads your Demonic Sacrifice buff. While the game hides your buffs it keeps
-- what it knew, a buff known to have run out has run out, and a demon out
-- means it's gone.
function Reminders:ReadSacrifice(now, demon)
	if ns.AurasHidden() or not C_UnitAuras.GetAuraDataBySpellName then
		if demon == true or (state.sacrifice and state.sacrificeEnds and now >= state.sacrificeEnds) then
			state.sacrifice, state.sacrificeEnds = false, nil
		end
		return
	end
	for _, buff in ipairs(SACRIFICE_BUFFS) do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", SpellName(buff[1], L[buff[2]]), "HELPFUL")
		if not ok or ns.IsSecret(aura) then
			return -- can't tell
		end
		if type(aura) == "table" then
			local expires = ns.Readable(aura.expirationTime)
			state.sacrifice = true
			state.sacrificeEnds = type(expires) == "number" and expires > 0 and expires or nil
			return
		end
	end
	state.sacrifice, state.sacrificeEnds = false, nil
end

local function SacrificeWhy(demon)
	if state.sacrifice == true then
		return L["a Demonic Sacrifice buff is on you"]
	elseif state.sacrifice == false then
		return demon == true and L["your demon is out, not sacrificed"] or L["no Demonic Sacrifice buff on you"]
	end
	return L["Lockeye can't tell yet"]
end

local function SoulLinkWhy(demon)
	if state.soulLink == true then
		return L["Soul Link is on you"]
	elseif state.soulLink == false then
		return demon == false and L["no demon out, so no Soul Link"] or L["no Soul Link on you"]
	end
	return L["Lockeye can't tell yet"]
end

---------------------------------------------------------------------------
-- Well Fed
---------------------------------------------------------------------------
-- Your Well Fed buff: its aura, false when you aren't Well Fed, nil when the
-- game won't say. Any food's Well Fed counts, by its name or its icon.
local function WellFed()
	if not C_UnitAuras.GetAuraDataByIndex then
		return nil
	end
	local wanted, english = SpellName(WELL_FED, L["Well Fed"]), L["Well Fed"]
	for i = 1, 40 do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
		if not ok or ns.IsSecret(aura) then
			return nil
		end
		if aura == nil then
			return false -- the end of your buffs
		end
		if type(aura) == "table" then
			local name = Text(aura.name)
			if name == wanted or name == english or ns.Readable(aura.icon) == WELL_FED_ICON then
				return aura
			end
		end
	end
	return false
end

-- Reads Well Fed from your buffs, out of combat (you can't eat in a fight, so
-- the line stays away there anyway). Not while the game hides your buffs.
function Reminders:ReadFood()
	if ns.AurasHidden() then
		return
	end
	local aura = WellFed()
	if aura == nil then
		state.fed = nil
	else
		state.fed = aura and true or false
	end
end

---------------------------------------------------------------------------
-- Firestone, Spellstone and oil
---------------------------------------------------------------------------
-- What your main hand holds: "weapon", "fishing pole" or "empty", and its item ID.
local function MainHand()
	local itemID = ns.Readable(GetInventoryItemID("player", MAIN_HAND_SLOT))
	if not itemID then
		return "empty"
	end
	local classID, subclassID = select(6, C_Item.GetItemInfoInstant(itemID))
	if classID == WEAPON and subclassID == FISHING_POLE then
		return "fishing pole", itemID
	end
	return "weapon", itemID
end

-- The buffs and enchants on a weapon slot, as the game lists them, or nil
-- when it won't say.
local function WeaponEnchants(slot)
	if not (C_Item and C_Item.GetWeaponEnchantInfo) then
		return nil
	end
	local ok, enchants = pcall(C_Item.GetWeaponEnchantInfo, slot)
	enchants = ok and ns.Readable(enchants) or nil
	return type(enchants) == "table" and enchants or nil
end

-- Whether the game lists an enchant of this kind on your main-hand weapon:
-- true, false, or nil when it won't say. On Forever a Firestone or Spellstone
-- is an imbue ("Enchant 1803, kind 3" for Firestone 1), an oil a temporary enchant.
local function KindOnMainHand(wantedKind)
	local enchants = WeaponEnchants(MAIN_HAND)
	if not enchants then
		return nil
	end
	local unknown = false
	for _, enchant in pairs(enchants) do
		if type(enchant) == "table" then
			local has, kind = ns.Readable(enchant.hasEnchant), ns.Readable(enchant.enchantType)
			if has == nil or kind == nil then
				unknown = true
			elseif has and kind == wantedKind then
				return true
			end
		end
	end
	if unknown then
		return nil
	end
	return false
end

-- The weapon buffs on your main-hand weapon's tooltip, written the game's
-- way: "Firestone 1 (2 hours)", "Lesser Wizard Oil (5 min)". Nil when the
-- game won't show the tooltip's text.
local function TooltipBuffs()
	if not (C_TooltipInfo and C_TooltipInfo.GetInventoryItem) then
		return nil
	end
	local ok, data = pcall(C_TooltipInfo.GetInventoryItem, "player", MAIN_HAND_SLOT)
	data = ok and ns.Readable(data) or nil
	if type(data) ~= "table" or type(data.lines) ~= "table" then
		return nil
	end
	local buffs, readable = {}, false
	for _, line in ipairs(data.lines) do
		if type(line) == "table" and line.leftText == nil and line.args and TooltipUtil and TooltipUtil.SurfaceArgs then
			pcall(TooltipUtil.SurfaceArgs, line) -- older clients keep the text in args
		end
		local text = type(line) == "table" and Text(line.leftText)
		if text then
			readable = true
			-- Drop color codes, and write "|4hour:hours;" (the game's singular and
			-- plural) as its plural.
			text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|4[^:;]*:([^;]*);", "%1"):match("^%s*(.-)%s*$")
			if text:match("%(%d+%s*[^%d%s%)]+%)$") then -- ends with the time left, like "(5 min)"
				buffs[#buffs + 1] = text
			end
		end
	end
	return readable and buffs or nil
end

-- The tooltip's weapon buffs, in English only (the lines are in the client's
-- language, and Lockeye knows the stones' English names only).
local function EnglishTooltipBuffs()
	return English() and TooltipBuffs() or nil
end

local function IsStoneLine(text)
	text = text:lower()
	return text:find(L["Firestone"]:lower(), 1, true) ~= nil or text:find(L["Spellstone"]:lower(), 1, true) ~= nil
end

-- true when a Firestone or Spellstone is on your main-hand weapon, false when
-- not, nil when the game won't say. An oil can be on along with it and
-- doesn't count either way.
local function StoneOn()
	-- The game lists the stone on your weapon as an imbue (an oil is a
	-- temporary enchant, an enchanter's enchant a permanent one).
	local imbue = KindOnMainHand(IMBUE)
	if imbue then
		return true
	end
	-- Its line on the weapon's tooltip, "Firestone 1 (2 hours)".
	local buffs = EnglishTooltipBuffs()
	for _, text in ipairs(buffs or {}) do
		if IsStoneLine(text) then
			return true
		end
	end
	if imbue == false or buffs then
		return false
	end
	return nil
end

-- true when an oil is on your main-hand weapon, false when there's none, nil
-- when the game won't say. The game's list says it best; only when it won't
-- give the list, a timed line on the tooltip that isn't the stone's counts.
local function OilOn()
	local listed = KindOnMainHand(TEMPORARY)
	if listed ~= nil then
		return listed
	end
	local buffs = EnglishTooltipBuffs()
	if not buffs then
		return nil
	end
	for _, text in ipairs(buffs) do
		if not IsStoneLine(text) then
			return true
		end
	end
	return false
end

local function HandWhy(hand)
	return hand == "empty" and "no weapon in your main hand" or "a fishing pole in your hand"
end

-- Which stones you make (know the spell, or had one in your bags): fire, spell.
local function Stones()
	return (charDB and charDB.seen) or Knows(CREATE_FIRESTONE), (charDB and charDB.spellstone) or Knows(CREATE_SPELLSTONE)
end

-- Whether to remind you about the Firestone or Spellstone, and why (for the
-- log and the check).
function Reminders:WeaponState()
	if charDB and not charDB.imbue and KindOnMainHand(IMBUE) then
		charDB.imbue = true
		ns.Debug("Reminders: a stone on your weapon, weapon reminders on")
	end
	local fire, spell = Stones()
	state.stoneName = fire and spell and "Firestone or Spellstone" or spell and "Spellstone" or "Firestone"
	if not (fire or spell or (charDB and charDB.imbue)) then
		return false, "you don't make Firestones or Spellstones yet"
	end
	local hand = MainHand()
	if hand ~= "weapon" then
		return false, HandWhy(hand)
	end
	local on = StoneOn()
	if on == nil then
		on = state.firestoneOn -- the game won't say right now: go by what it said last
		if on == nil then
			return false, "the game won't say what's on your weapon"
		end
	end
	state.firestoneOn = on
	if on then
		return false, ("your weapon has a %s on it"):format(state.stoneName)
	end
	return true, ("your weapon has no %s"):format(state.stoneName)
end

-- Whether to remind you about the oil, and why.
function Reminders:OilState()
	local hand = MainHand()
	if hand ~= "weapon" then
		return false, HandWhy(hand)
	end
	local on = OilOn()
	if on == nil then
		on = state.oilOn -- the game won't say right now: go by what it said last
		if on == nil then
			return false, "the game won't say what's on your weapon"
		end
	end
	state.oilOn = on
	if on then
		return false, "your weapon has an oil on it"
	end
	return true, "your weapon has no oil"
end

local function FoodWhy()
	if state.fed == nil then
		return "Lockeye can't read your buffs"
	end
	return state.fed and "you're Well Fed" or "you're not Well Fed"
end

---------------------------------------------------------------------------
-- Soulstone
---------------------------------------------------------------------------
-- Seconds left on your Soulstone's cooldown (0 when it's ready). Read from
-- the game for the Soulstones, else from when Lockeye saw you use one.
function Reminders:SoulstoneCooldown(now)
	if C_Container and C_Container.GetItemCooldown then
		for itemID in pairs(SOULSTONES.ids) do
			local ok, start, duration = pcall(C_Container.GetItemCooldown, itemID)
			start, duration = ok and ns.Readable(start), ok and ns.Readable(duration)
			if type(start) == "number" and type(duration) == "number" and start > 0 and duration > 1.5 then
				local left = start + duration - now
				if left > 0 then
					if soulDB then
						soulDB.readyAt = time() + left -- kept for when there's none in your bags
					end
					return left
				end
			end
		end
	end
	local left = soulDB and soulDB.readyAt and soulDB.readyAt - time() or 0
	return left > 0 and left or 0
end

-- Whether this unit has a Soulstone on it: true, false, or nil when the game won't say.
local function HasSoulstone(unit)
	if ns.AurasHidden() or not C_UnitAuras.GetAuraDataBySpellName then
		return nil
	end
	local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, SpellName(SOULSTONE_BUFFS[1], L["Soulstone Resurrection"]), "HELPFUL")
	if not ok or ns.IsSecret(aura) then
		return nil
	end
	return aura ~= nil
end

-- Who to put your Soulstone on, as the line's note: a healer in your group
-- without one, else you. Nil when you're alone and have one on already.
local function SoulstoneTarget()
	local mine = HasSoulstone("player")
	if not IsInGroup() then
		return mine ~= true and L["Put it on yourself"] or nil
	end
	local raid = IsInRaid()
	local count = ns.Readable(GetNumGroupMembers(), 0)
	local healers = 0
	for i = 1, raid and count or count - 1 do
		local unit = (raid and "raid" or "party") .. i
		if ns.Readable(UnitGroupRolesAssigned(unit)) == "HEALER" and not ns.Readable(UnitIsUnit(unit, "player"), false)
			and not ns.Readable(UnitIsDeadOrGhost(unit), false) then
			healers = healers + 1
			if HasSoulstone(unit) ~= true then
				local name = Text((UnitName(unit)))
				return name and L["Put it on %s"]:format(name) or L["Put it on your healer"]
			end
		end
	end
	if healers == 0 then
		return L["Put it on your healer"] -- the group hasn't picked roles: Lockeye can't tell who heals
	end
	return mine ~= true and L["Put it on yourself"] or L["Put it on someone without one"]
end

-- Whether to say your Soulstone is ready, and why.
function Reminders:SoulstoneState(now)
	state.soulNote = nil
	if not ((soulDB and soulDB.seen) or Knows(CREATE_SOULSTONE)) then
		return false, "you don't make Soulstones yet"
	end
	if self:SoulstoneCooldown(now) > 0 then
		return false, "your Soulstone is on cooldown"
	end
	local target = SoulstoneTarget()
	if not target then
		return false, "you have a Soulstone on you"
	end
	state.soulNote = target
	return true, "your Soulstone is ready"
end

local function IsSoulstoneUse(spellID)
	if spellID == nil or ns.IsSecret(spellID) then
		return false
	end
	local name = C_Spell.GetSpellName and Text(C_Spell.GetSpellName(spellID))
	for _, id in ipairs(SOULSTONE_BUFFS) do
		if spellID == id or (name and name == SpellName(id)) then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Your bags
---------------------------------------------------------------------------
function Reminders:ReadBags()
	local fire, spell = FindInBags(FIRESTONES), FindInBags(SPELLSTONES)
	state.inBags = fire ~= nil or spell ~= nil
	if charDB then
		if fire and not charDB.seen then
			charDB.seen = true
			ns.Debug("Reminders: a Firestone in your bags, weapon reminders on")
		end
		if spell and not charDB.spellstone then
			charDB.spellstone = true
			ns.Debug("Reminders: a Spellstone in your bags, weapon reminders on")
		end
		local stone = fire or spell
		charDB.icon = stone and ns.Readable(stone.iconFileID) or charDB.icon
	end
	local soul = FindInBags(SOULSTONES)
	state.soulInBags = soul ~= nil
	if soul and soulDB then
		if not soulDB.seen then
			soulDB.seen = true
			ns.Debug("Reminders: a Soulstone in your bags, Soulstone reminders on")
		end
		soulDB.icon = ns.Readable(soul.iconFileID) or soulDB.icon
	end
	local oil = FindInBags(OILS)
	state.oilInBags = oil ~= nil
	if oil and oilDB then
		oilDB.icon = ns.Readable(oil.iconFileID) or oilDB.icon
	end
	local health = FindInBags(HEALTHSTONES)
	state.healthInBags = health ~= nil
	if health and healthDB then
		healthDB.icon = ns.Readable(health.iconFileID) or healthDB.icon
	end
	state.shards = CountInBags(SOUL_SHARDS)
	if state.shards > 0 and shardDB and not shardDB.seen then
		shardDB.seen = true
		ns.Debug("Reminders: a Soul Shard in your bags, Soul Shard reminders on")
	end
end

---------------------------------------------------------------------------
-- Healthstone and Soul Shards
---------------------------------------------------------------------------
-- Whether to remind you to make a Healthstone, and why (for the log and the check).
function Reminders:HealthstoneState()
	if not Knows(CREATE_HEALTHSTONE) then
		return false, L["you don't make Healthstones yet"]
	elseif state.healthInBags then
		return false, L["you have a Healthstone"]
	end
	return true, L["no Healthstone in your bags"]
end

-- Whether you're low on Soul Shards, and why.
function Reminders:ShardState()
	if not (shardDB and shardDB.seen) then
		return false, L["no Soul Shard has been in your bags yet"]
	elseif state.shards >= self.db.shardsMin then
		return false, L["%d in your bags"]:format(state.shards)
	end
	return true, L["%d in your bags, fewer than %d"]:format(state.shards, self.db.shardsMin)
end

---------------------------------------------------------------------------
-- When to remind you
---------------------------------------------------------------------------
local function Away()
	return ns.Readable(UnitIsDeadOrGhost("player"), false) or ns.Readable(UnitOnTaxi("player"), false)
end

function Reminders:Check(now)
	state.nextCheck = now + CHECK_SECONDS
	local db = self.db
	local armors = KnownArmors()
	self.armorName = #armors > 0 and armors[#armors].name or nil
	self.armorID = #armors > 0 and armors[#armors].id or nil
	if db.armor and #armors > 0 then
		self:ReadArmor(now, armors)
	end
	local quiet = not db.enabled or Away() or (db.hideResting and ns.Readable(IsResting(), false))
	local fighting = ns.AurasHidden() -- in combat or a boss encounter
	local armorOff = not quiet and db.armor and #armors > 0 and state.armor == false
	local knowsLink, knowsSacrifice = Knows(SOUL_LINK), Knows(DEMONIC_SACRIFICE)
	local demon -- true, false (none), nil (can't tell, or neither talent)
	if knowsLink or knowsSacrifice then
		demon = DemonOut()
	end
	if knowsSacrifice then
		self:ReadSacrifice(now, demon)
	end
	local sacrificed = knowsSacrifice and state.sacrifice == true -- your demon is sacrificed on purpose
	local sacrificeOff, sacrificeWhy = false, "off"
	if db.sacrifice then
		if not knowsSacrifice then
			sacrificeWhy = L["you don't know Demonic Sacrifice"]
		elseif knowsLink then
			sacrificeWhy = L["you know Soul Link too, so the Soul Link line goes instead"]
		else
			sacrificeWhy = SacrificeWhy(demon)
			sacrificeOff = not quiet and state.sacrifice == false
			state.sacrificeNote = demon == true and L["Sacrifice your demon"]
				or demon == false and L["Summon a demon, then sacrifice it"] or nil
		end
	end
	local linkOff, linkWhy = false, "off"
	if db.soullink then
		if not knowsLink then
			linkWhy = L["you don't know Soul Link"]
		elseif sacrificed then
			linkWhy = L["your demon is sacrificed"]
		else
			self:ReadSoulLink(demon)
			linkWhy = SoulLinkWhy(demon)
			linkOff = not quiet and state.soulLink == false
			state.linkNote = demon == false and L["Summon a demon first"] or nil
		end
	end
	local weaponBare, why = self:WeaponState()
	weaponBare = weaponBare and not quiet and db.firestone
	local soulReady, soulWhy = false, "off"
	if db.soulstone then
		if fighting then
			soulWhy = state.soulWhy or "in a fight" -- whose buffs can't be read: as before the fight, hidden
		else
			soulReady, soulWhy = self:SoulstoneState(now)
		end
		soulReady = soulReady and not quiet and not fighting
	end
	local healthOff, healthWhy = false, "off"
	if db.healthstone then
		healthOff, healthWhy = self:HealthstoneState()
		healthOff = healthOff and not quiet and not fighting
	end
	local shardsLow, shardsWhy = false, "off"
	if db.shards then
		shardsLow, shardsWhy = self:ShardState()
		shardsLow = shardsLow and not quiet and not fighting
	end
	local oilBare, oilWhy = false, "off"
	if db.oil then
		oilBare, oilWhy = self:OilState()
		oilBare = oilBare and not quiet
	end
	local unfed = false
	if db.food then
		self:ReadFood()
		unfed = not quiet and not fighting and state.fed == false
	end
	local sig = table.concat({ tostring(armorOff), linkWhy, tostring(linkOff), sacrificeWhy, tostring(sacrificeOff), tostring(weaponBare), why, state.stoneName,
		tostring(soulReady), soulWhy, state.soulNote or "", tostring(healthOff), healthWhy, tostring(shardsLow), shardsWhy,
		tostring(oilBare), oilWhy, tostring(unfed) }, "|")
	if sig ~= state.sig then
		ns.Debug("Reminders:", armorOff and "armor off;" or "armor fine;", "Soul Link:", linkWhy .. ";", "Demonic Sacrifice:",
			sacrificeWhy .. ";", "stone:", why .. ";",
			"Soulstone:", soulWhy,
			state.soulNote and "(" .. state.soulNote .. ");" or ";", "Healthstone:", healthWhy .. ";", "Soul Shards:",
			shardsWhy .. ";", "oil:", oilWhy .. ";", unfed and "not Well Fed" or "food fine")
		state.sig, state.dirty = sig, true
		state.armorOff, state.linkOff, state.weaponBare, state.weaponWhy = armorOff, linkOff, weaponBare, why
		state.linkWhy, state.sacrificeWhy = linkWhy, sacrificeWhy
		state.soulReady, state.soulWhy, state.oilBare, state.oilWhy, state.unfed = soulReady, soulWhy, oilBare, oilWhy, unfed
		state.healthOff, state.shardsLow, state.sacrificeOff = healthOff, shardsLow, sacrificeOff
	end
end

-- /lockeye reminders check: what Lockeye sees of your stones, oil, weapon and buffs.
function Reminders:PrintCheck()
	local lines = {}
	local function Add(text)
		lines[#lines + 1] = text
	end
	Add(L["Game language: %s"]:format(tostring(ns.locale)))
	for _, kind in ipairs({
		{ FIRESTONES, CREATE_FIRESTONE, "Firestone", "Create Firestone" },
		{ SPELLSTONES, CREATE_SPELLSTONE, "Spellstone", "Create Spellstone" },
		{ SOULSTONES, CREATE_SOULSTONE, "Soulstone", "Create Soulstone" },
		{ HEALTHSTONES, CREATE_HEALTHSTONE, "Healthstone", "Create Healthstone" },
	}) do
		local info = FindInBags(kind[1])
		Add(info and L["%s in your bags: %s"]:format(L[kind[3]], Text(info.itemName) or "?")
			or L["No %s in your bags."]:format(L[kind[3]]))
		Add(Knows(kind[2]) and L["You know %s."]:format(L[kind[4]])
			or L["Lockeye doesn't see %s in your spellbook."]:format(L[kind[4]]))
	end
	Add(L["Soul Shards in your bags: %d."]:format(CountInBags(SOUL_SHARDS)))
	local knowsLink, demon = Knows(SOUL_LINK), DemonOut()
	Add(knowsLink and L["You know %s."]:format(SoulLinkName())
		or L["Lockeye doesn't see %s in your spellbook."]:format(SoulLinkName()))
	Add(Knows(DEMONIC_SACRIFICE) and L["You know %s."]:format(SpellName(18788, L["Demonic Sacrifice"]))
		or L["Lockeye doesn't see %s in your spellbook."]:format(SpellName(18788, L["Demonic Sacrifice"])))
	Add(demon == true and L["Your demon is out."] or demon == false and L["No demon out."]
		or L["Lockeye can't tell whether your demon is out."])
	local oil = FindInBags(OILS)
	Add(oil and L["Oil in your bags: %s"]:format(Text(oil.itemName) or "?") or L["No wizard oil or mana oil in your bags."])
	local left = self:SoulstoneCooldown(GetTime())
	Add(left > 0 and L["Soulstone cooldown: %d min left."]:format(math.ceil(left / 60)) or L["Soulstone cooldown: ready."])
	for _, slot in ipairs({ { MAIN_HAND, MAIN_HAND_SLOT, L["Main hand"] }, { OFF_HAND, OFF_HAND_SLOT, L["Off hand"] } }) do
		local itemID = ns.Readable(GetInventoryItemID("player", slot[2]))
		if itemID then
			local name = C_Item.GetItemInfo and Text((C_Item.GetItemInfo(itemID))) or tostring(itemID)
			local classID, subclassID = select(6, C_Item.GetItemInfoInstant(itemID))
			Add(L["%s: %s (item %d, class %s, subclass %s)"]:format(slot[3], name, itemID, tostring(classID), tostring(subclassID)))
		else
			Add(L["%s: empty"]:format(slot[3]))
		end
		local enchants = WeaponEnchants(slot[1])
		if enchants == nil then
			Add(L["  The game won't list its buffs."])
		elseif next(enchants) == nil then
			Add(L["  No buffs or enchants on it."])
		else
			for _, enchant in pairs(enchants) do
				local timeLeft = ns.Readable(enchant.timeLeft)
				Add(L["  Enchant %s: kind %s (1 permanent, 2 temporary, 3 imbue), %s left, on: %s"]:format(
					tostring(ns.Readable(enchant.enchantID)), tostring(ns.Readable(enchant.enchantType)),
					type(timeLeft) == "number" and string.format("%d:%02d", math.floor(timeLeft / 60000), math.floor(timeLeft / 1000) % 60) or "?",
					tostring(ns.Readable(enchant.hasEnchant))))
			end
		end
		if slot[1] == MAIN_HAND then
			local buffs = TooltipBuffs()
			if buffs == nil then
				Add(L["  The game won't show its tooltip."])
			elseif #buffs == 0 then
				Add(L["  Its tooltip lists no weapon buffs."])
			else
				Add(L["  Its tooltip lists: %s"]:format(table.concat(buffs, "; ")))
			end
			-- Every line of the tooltip as the game gives it to addons, color codes shown.
			local ok, data = pcall(C_TooltipInfo and C_TooltipInfo.GetInventoryItem or error, "player", MAIN_HAND_SLOT)
			data = ok and ns.Readable(data) or nil
			for i, line in ipairs(type(data) == "table" and type(data.lines) == "table" and data.lines or {}) do
				local text = type(line) == "table" and ns.Readable(line.leftText)
				Add(L["  Tooltip line %d: %s"]:format(i, type(text) == "string" and text:gsub("|", "||") or tostring(text)))
			end
		end
	end
	if C_UnitAuras.GetAuraDataByIndex and not ns.AurasHidden() then
		local names = {}
		for i = 1, 40 do
			local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
			aura = ok and ns.Readable(aura) or nil
			if type(aura) ~= "table" then
				break
			end
			local name = Text(aura.name)
			if name then
				names[#names + 1] = name .. " (" .. tostring(ns.Readable(aura.spellId)) .. ")"
			end
		end
		Add(L["Your buffs: %s"]:format(#names > 0 and table.concat(names, ", ") or L["none"]))
	end
	self:Check(GetTime())
	Add(L["Soul Link reminder: %s."]:format(state.linkWhy or "?"))
	Add(L["Demonic Sacrifice reminder: %s."]:format(state.sacrificeWhy or "?"))
	local _, why = self:WeaponState()
	Add(L["Weapon stone reminder: %s."]:format(why))
	if ns.AurasHidden() then
		Add(L["Soulstone reminder: quiet in a fight."])
	else
		local _, soulWhy = self:SoulstoneState(GetTime())
		Add(L["Soulstone reminder: %s."]:format(soulWhy) .. (state.soulNote and " " .. state.soulNote .. "." or ""))
	end
	local _, healthWhy = self:HealthstoneState()
	Add(L["Healthstone reminder: %s."]:format(healthWhy))
	local _, shardsWhy = self:ShardState()
	Add(L["Soul Shard reminder: %s."]:format(shardsWhy))
	local _, oilWhy = self:OilState()
	Add(L["Oil reminder: %s."]:format(oilWhy))
	self:ReadFood()
	Add(L["Well Fed reminder: %s."]:format(FoodWhy()))
	local db = self.db
	local off = {}
	for _, reminder in ipairs({ { "armor", L["armor"] }, { "soullink", L["Soul Link"] }, { "sacrifice", L["Demonic Sacrifice"] }, { "firestone", L["Firestone or Spellstone"] },
		{ "soulstone", L["Soulstone"] }, { "healthstone", L["Healthstone"] }, { "shards", L["Soul Shards"] }, { "oil", L["oil"] }, { "food", L["Well Fed"] } }) do
		if not db[reminder[1]] then
			off[#off + 1] = reminder[2]
		end
	end
	if not db.enabled then
		Add(L["Reminders are turned off in the options."])
	elseif #off > 0 then
		Add(L["Turned off in the options: %s."]:format(table.concat(off, ", ")))
	end
	if Away() then
		Add(L["Reminders are quiet while you're dead or on a flight."])
	elseif db.hideResting and ns.Readable(IsResting(), false) then
		Add(L["Reminders are quiet in towns and inns (/lockeye reminders resting off shows them there)."])
	elseif InCombatLockdown() then
		Add(L["In combat your buffs can't be read, so Lockeye goes by what it saw before the fight."])
	elseif ns.AurasHidden() then
		Add(L["In a boss fight your buffs can't be read, so Lockeye goes by what it saw before it."])
	end
	for _, line in ipairs(lines) do
		ns.Print(line)
		ns.Debug("Reminders check:", line)
	end
end

---------------------------------------------------------------------------
-- The lines
---------------------------------------------------------------------------
local ROWS = { "armor", "soullink", "sacrifice", "weapon", "soulstone", "healthstone", "shards", "oil", "food" }

local function CreateRow(frame)
	local row = CreateFrame("Frame", nil, frame)
	row:SetSize(240, ROW_HEIGHT)
	row.iconEdge = row:CreateTexture(nil, "ARTWORK")
	row.icon = row:CreateTexture(nil, "ARTWORK", nil, 1)
	row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	row.icon:SetSize(24, 24)
	row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)
	row.iconEdge:SetPoint("TOPLEFT", row.icon, "TOPLEFT", -1, 1)
	row.iconEdge:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 1, -1)
	row.iconEdge:SetColorTexture(0, 0, 0, 0.9)
	row.text = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	row.text:SetJustifyH("LEFT")
	row.note = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmallOutline")
	row.note:SetPoint("TOPLEFT", row.icon, "RIGHT", 6, -2)
	row.note:SetJustifyH("LEFT")
	row.note:SetTextColor(0.75, 0.75, 0.75)
	row:Hide()
	return row
end

function Reminders:CreateFrame()
	local frame = CreateFrame("Frame", "LockeyeRemindersFrame", UIParent)
	frame:SetFrameStrata("HIGH")
	frame:SetSize(240, ROW_HEIGHT * 2)
	frame:Hide()
	for _, name in ipairs(ROWS) do
		frame[name] = CreateRow(frame)
	end
	ns.Frames.MakeMovable(self, frame, L["Reminders"])
	self.frame = frame

	-- Checks once a second, shown or not.
	self.ticker = CreateFrame("Frame")
	self.ticker:SetScript("OnUpdate", function()
		ns.Guard("Reminders", self.OnUpdate, self, GetTime())
	end)
end

function Reminders:ApplyLayout()
	local frame, db = self.frame, self.db
	frame:SetScale(db.scale)
	for _, name in ipairs(ROWS) do
		local row = frame[name]
		ns.Media.ApplyFont(row.text, "Default", 13, "OUTLINE")
		row.text:SetTextColor(db.color[1], db.color[2], db.color[3])
	end
	ns.Frames.UpdateMover(frame)
	ns.Frames.ApplyPosition(self, frame)
	self:Refresh()
end

-- Which lines to show: armor, Soul Link, Demonic Sacrifice, stone, Soulstone, Healthstone, Soul
-- Shards, oil, Well Fed. The real ones, or a sample of each one that's turned
-- on (Soul Link's and the Healthstone's once you know the spell, the Soul
-- Shards' once one has been in your bags).
function Reminders:Lines()
	local db = self.db
	local sample = state.test or state.preview or ns:IsUnlocked()
	return (sample and db.armor) or state.armorOff, (sample and db.soullink and Knows(SOUL_LINK)) or state.linkOff,
		(sample and db.sacrifice and Knows(DEMONIC_SACRIFICE) and not Knows(SOUL_LINK)) or state.sacrificeOff,
		(sample and db.firestone) or state.weaponBare,
		(sample and db.soulstone) or state.soulReady,
		(sample and db.healthstone and Knows(CREATE_HEALTHSTONE)) or state.healthOff,
		(sample and db.shards and shardDB ~= nil and shardDB.seen) or state.shardsLow, (sample and db.oil) or state.oilBare, (sample and db.food) or state.unfed
end

function Reminders:Render()
	local frame = self.frame
	local showArmor, showLink, showSacrifice, showWeapon, showSoul, showHealth, showShards, showOil, showFood = self:Lines()
	local rows = {}
	local function Show(row, shown, icon, text, note)
		if shown then
			row.icon:SetTexture(icon)
			row.text:SetText(text)
			row.note:SetText(note or "")
			rows[#rows + 1] = row
		end
		row:SetShown(shown and true or false)
	end
	Show(frame.armor, showArmor, C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(self.armorID or 706) or nil,
		L["No %s on you"]:format(self.armorName or SpellName(706, "Demon Armor")))
	Show(frame.soullink, showLink, C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(SOUL_LINK[1][1]) or SOUL_LINK_ICON,
		L["No %s on you"]:format(SoulLinkName()), state.linkOff and state.linkNote)
	Show(frame.sacrifice, showSacrifice, C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(18788) or SACRIFICE_ICON,
		L["No %s on you"]:format(SpellName(18788, L["Demonic Sacrifice"])), state.sacrificeOff and state.sacrificeNote)
	Show(frame.weapon, showWeapon, charDB and charDB.icon or FIRESTONE_ICON, L["No %s on your weapon"]:format(L[state.stoneName]),
		state.weaponBare and not state.inBags and L["None in your bags: make one"])
	Show(frame.soulstone, showSoul, soulDB and soulDB.icon or SOULSTONE_ICON, L["Soulstone ready"],
		state.soulReady and (not state.soulInBags and L["None in your bags: make one"] or state.soulNote))
	Show(frame.healthstone, showHealth, healthDB and healthDB.icon or HEALTHSTONE_ICON, L["No Healthstone in your bags"],
		state.healthOff and state.shards == 0 and L["No Soul Shards to make one"])
	Show(frame.shards, showShards, SOUL_SHARD_ICON, L["Low on Soul Shards"],
		state.shards == 0 and L["None left"] or L["%d left"]:format(state.shards))
	Show(frame.oil, showOil, oilDB and oilDB.icon or OIL_ICON, L["No oil on your weapon"],
		state.oilBare and not state.oilInBags and L["None in your bags"])
	Show(frame.food, showFood, WELL_FED_ICON, L["Not Well Fed"])
	for i, row in ipairs(rows) do
		row.text:ClearAllPoints()
		if row.note:GetText() ~= "" then
			row.text:SetPoint("BOTTOMLEFT", row.icon, "RIGHT", 6, -1)
		else
			row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
		end
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
	end
	frame:SetHeight(math.max(#rows, 1) * ROW_HEIGHT)
	return #rows > 0
end

function Reminders:OnUpdate(now)
	if now >= state.nextCheck then
		self:Check(now)
	end
	if state.dirty then
		state.dirty = false
		local shown = self:Render()
		if shown ~= self.frame:IsShown() then
			self.frame:SetShown(shown)
		end
	end
end

function Reminders:Refresh()
	if self.frame then
		state.nextCheck, state.dirty = 0, true
		self:OnUpdate(GetTime())
	end
end

function Reminders:SetTestMode(enabled)
	state.test = enabled
	self:Refresh()
end

function Reminders:SetPreview(enabled)
	if state.preview ~= enabled then
		state.preview = enabled
		self:Refresh()
	end
end

function Reminders:OnUnlockChanged()
	self:ApplyLayout()
end

---------------------------------------------------------------------------
-- Options
---------------------------------------------------------------------------
function Reminders:OnOptionChanged()
	self:ApplyLayout()
end

function Reminders:GetOptionSections()
	local controls = {
		{ type = "toggle", label = L["Show reminders"], key = "enabled", slash = "enabled" },
		{ type = "toggle", label = L["When my armor spell is off"], key = "armor", slash = "armor" },
		{ type = "toggle", label = L["When my Soul Link is off"], key = "soullink", slash = "soullink" },
		{ type = "toggle", label = L["When I haven't sacrificed my demon"], key = "sacrifice", slash = "sacrifice" },
		{ type = "toggle", label = L["When my weapon has no Firestone or Spellstone"], key = "firestone", slash = "firestone" },
		{ type = "toggle", label = L["When my Soulstone is ready"], key = "soulstone", slash = "soulstone" },
		{ type = "toggle", label = L["When I have no Healthstone"], key = "healthstone", slash = "healthstone" },
		{ type = "toggle", label = L["When I'm low on Soul Shards"], key = "shards", slash = "shards" },
		{ type = "range", label = L["Low means fewer than"], key = "shardsMin", min = 1, max = 10, step = 1, slash = "shardsmin" },
		{ type = "toggle", label = L["Not in towns and inns"], key = "hideResting", slash = "resting" },
		{ type = "button", label = L["Say what Lockeye sees of my stones and buffs"], slash = "check", func = function()
			self:PrintCheck()
		end },
		{ type = "color", label = L["Text color"], key = "color", slash = "color" },
		{ type = "note", text = L["The Soul Link line starts once you know Soul Link, and shows in fights too: your demon dying or going away breaks the link. With no demon out, it says to summon one. The Demonic Sacrifice line starts once you know Demonic Sacrifice (and not Soul Link), while none of its buffs is on you."] },
		{ type = "note", text = L["The weapon line starts once you know Create Firestone or Create Spellstone, and stays quiet while you hold a fishing pole. An oil can be on your weapon along with a stone, so it doesn't count. The Soulstone line shows out of fights when its 30-minute cooldown is up, and says who to put it on: a healer in your group who doesn't have one, or you."] },
		{ type = "note", text = L["The Healthstone line starts once you know Create Healthstone, and the Soul Shard line once a Soul Shard has been in your bags. Both stay away in fights."] },
		{ type = "header", label = L["For leveling"] },
		{ type = "toggle", label = L["When my weapon has no oil"], key = "oil", slash = "oil" },
		{ type = "toggle", label = L["When I'm not Well Fed"], key = "food", slash = "food" },
		{ type = "note", text = L["Both are off at first. Any wizard oil or mana oil counts, and a Firestone or Spellstone doesn't. Well Fed is the buff from buff food; that line stays away in fights."] },
		{ type = "header", label = L["Position & Size"] },
	}
	for _, spec in ipairs(ns.Frames.PositionOptions(self)) do
		controls[#controls + 1] = spec
	end
	return {
		{
			name = L["Reminders"],
			keys = { "enabled", "armor", "soullink", "sacrifice", "firestone", "soulstone", "healthstone", "shards", "shardsMin", "oil", "food", "hideResting", "color", "position", "scale" },
			controls = controls,
		},
	}
end

---------------------------------------------------------------------------
-- Module hooks and events
---------------------------------------------------------------------------
function Reminders:OnInitialize()
	if type(LockeyeCharDB) ~= "table" then
		LockeyeCharDB = {}
	end
	for _, key in ipairs({ "firestone", "oil", "soulstone", "healthstone", "shards" }) do
		if type(LockeyeCharDB[key]) ~= "table" then
			LockeyeCharDB[key] = {}
		end
	end
	charDB, oilDB, soulDB = LockeyeCharDB.firestone, LockeyeCharDB.oil, LockeyeCharDB.soulstone
	healthDB, shardDB = LockeyeCharDB.healthstone, LockeyeCharDB.shards
end

function Reminders:ShouldEnable()
	return ns.IsWarlock()
end

function Reminders:OnEnable()
	self:CreateFrame()
	local events = ns.CreateEventFrame(self)
	for _, event in ipairs({ "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "PLAYER_EQUIPMENT_CHANGED", "WEAPON_ENCHANT_CHANGED",
		"PLAYER_UPDATE_RESTING", "PLAYER_ENTERING_WORLD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "GROUP_ROSTER_UPDATE",
		"PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "SPELLS_CHANGED" }) do
		events:RegisterEvent(event)
	end
	events:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
	events:RegisterUnitEvent("UNIT_AURA", "player")
	events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	events:RegisterUnitEvent("UNIT_PET", "player")
	-- When a boss encounter starts or ends (the game hides your buffs through
	-- one). pcall in case a build doesn't have one of them.
	for _, event in ipairs({ "ADDON_RESTRICTION_STATE_CHANGED", "ENCOUNTER_START", "ENCOUNTER_END" }) do
		pcall(events.RegisterEvent, events, event)
	end
	self.events = events
	self:ReadBags()
	self:ApplyLayout()
end

function Reminders:OnSettingsReset()
	self:ApplyLayout()
end

function Reminders:BAG_UPDATE_DELAYED()
	self:ReadBags()
	self:Refresh()
end
Reminders.PLAYER_ENTERING_WORLD = Reminders.BAG_UPDATE_DELAYED

for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "WEAPON_ENCHANT_CHANGED", "UNIT_INVENTORY_CHANGED", "BAG_UPDATE_COOLDOWN",
	"PLAYER_UPDATE_RESTING", "PLAYER_ALIVE", "PLAYER_UNGHOST", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED",
	"PLAYER_REGEN_DISABLED", "SPELLS_CHANGED", "UNIT_AURA", "ADDON_RESTRICTION_STATE_CHANGED", "ENCOUNTER_START",
	"ENCOUNTER_END", "UNIT_PET" }) do
	Reminders[event] = function(self)
		self:Refresh()
	end
end

-- Casting your armor, Soul Link or Demonic Sacrifice puts it on, even in
-- combat when your buffs can't be read.
-- Using a Soulstone starts its 30-minute cooldown.
function Reminders:UNIT_SPELLCAST_SUCCEEDED(_, _, spellID)
	if IsArmor(spellID) then
		state.armor, state.armorEnds = true, nil
		self:Refresh()
	elseif IsSoulLink(spellID) then
		state.soulLink = true
		self:Refresh()
	elseif IsSpell(DEMONIC_SACRIFICE, spellID) then
		state.sacrifice, state.sacrificeEnds = true, nil
		self:Refresh()
	elseif IsSoulstoneUse(spellID) then
		if soulDB then
			soulDB.readyAt = time() + SOULSTONE_COOLDOWN
		end
		ns.Debug("Reminders: you used a Soulstone (spell", tostring(spellID) .. "), ready again in 30 min")
		self:Refresh()
	end
end

-- For the tests.
Reminders.state = state
