-- Reminders: a line on screen while your armor spell is off, and one while
-- the weapon in your main hand has no Firestone on it, so you can put them
-- back up before the next fight.
--
-- Both stay away in towns and inns (unless you turn that off), while you're
-- dead and on flights. The Firestone line also stays away:
--  * while you hold a fishing pole, or no weapon;
--  * until you know Create Firestone (or Lockeye has seen a Firestone in your
--    bags on this character), so a warlock who can't make one yet isn't told
--    to use one.
-- /lockeye reminders check prints what Lockeye sees of your weapons.
--
-- Armor: Demon Skin, Demon Armor or Fel Armor, whichever you know (any of them
-- on counts). Out of combat your buffs are read by name, which covers every
-- rank. In combat the game can keep your buffs' details from addons, so the
-- line goes by what was read before the fight, your own armor casts (which
-- stay readable), and the end time read before the fight.
--
-- Weapon: on Forever a Firestone ("Firestone 1 (2 hours)") and an oil
-- ("Lesser Wizard Oil (5 min)") can be on a weapon together. The game's list
-- of weapon enchants (C_Item.GetWeaponEnchantInfo) has the Firestone as an
-- imbue (kind 3; enchant 1803 for Firestone 1) and an oil as a temporary
-- enchant (kind 2), so an imbue on the main hand is the Firestone. Its line
-- on the weapon's tooltip (C_TooltipInfo.GetInventoryItem, where addons get
-- "Firestone 1 (2 |4hour:hours;)") also counts. When neither can be read,
-- Lockeye goes by what it read last. (The pink icon in the buff bar is the
-- game showing the weapon buff; there's no Firestone buff on you.)
local _, ns = ...
local L = ns.L

local Reminders = ns:NewModule("Reminders", {
	enabled = true,
	armor = true, -- remind me when my armor spell is off
	firestone = true, -- remind me when my weapon has no Firestone
	hideResting = true, -- not in towns and inns
	position = { x = 0, y = 230 }, -- center relative to the screen center: above your character
	scale = 1,
	color = { 1, 0.45, 0.2 },
})
Reminders.title = L["Reminders"]
Reminders.slashPrefix = "reminders"

-- The armor spells by the spell ID of their first rank (the game names them
-- in the client's language), English names as a fallback. The last one you
-- know is the one the reminder names.
local ARMORS = { { 687, "Demon Skin" }, { 706, "Demon Armor" }, { 28176, "Fel Armor" } }
-- Create Firestone's names (Forever calls the spell "Create Firestone"; some
-- clients put the rank in the name).
local CREATE_FIRESTONE = { "Create Firestone", "Create Firestone (Lesser)", "Create Firestone (Greater)", "Create Firestone (Major)" }
local MAIN_HAND_SLOT, OFF_HAND_SLOT = 16, 17 -- INVSLOT_MAINHAND, INVSLOT_OFFHAND
local MAIN_HAND = Enum and Enum.WeaponSlot and Enum.WeaponSlot.MainHand or 0
local OFF_HAND = Enum and Enum.WeaponSlot and Enum.WeaponSlot.OffHand or 1
local WEAPON = Enum and Enum.ItemClass and Enum.ItemClass.Weapon or 2
local FISHING_POLE = Enum and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole or 20
local IMBUE = Enum and Enum.ItemEnchantType and Enum.ItemEnchantType.Imbue or 3
local LAST_BAG = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
local CHECK_SECONDS = 1 -- buffs run out without always saying so
local FIRESTONE_ICON = "Interface\\Icons\\INV_Ammo_FireTar"
local ROW_HEIGHT = 28

local charDB -- LockeyeCharDB.firestone: { seen = true once a Firestone was in your bags, icon = its icon }
local state = {
	armorOff = false, -- what the last check found
	weaponBare = false,
	armor = nil, -- your armor spell: true on, false off, nil not read yet
	armorEnds = nil, -- when it runs out (GetTime), if known
	inBags = false, -- a Firestone is in your bags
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

-- Reads your armor from your buffs, out of combat. In combat it keeps what it
-- knew, and an armor known to have run out has run out.
function Reminders:ReadArmor(now, armors)
	if InCombatLockdown() then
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
-- Firestone
---------------------------------------------------------------------------
-- A Firestone in your bags (any rank: they all have "Firestone" in their name).
local function FindFirestone()
	if not (C_Container and C_Container.GetContainerNumSlots) then
		return nil
	end
	local wanted = L["Firestone"]:lower()
	for bag = 0, LAST_BAG do
		for slot = 1, ns.Readable(C_Container.GetContainerNumSlots(bag), 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local name = type(info) == "table" and Text(info.itemName)
			if name and name:lower():find(wanted, 1, true) then
				return info
			end
		end
	end
	return nil
end

-- Whether you know Create Firestone (any rank).
local function KnowsCreateFirestone()
	if not C_Spell.GetSpellInfo then
		return false
	end
	for _, name in ipairs(CREATE_FIRESTONE) do
		if ns.Readable(C_Spell.GetSpellInfo(L[name])) then -- by name: only spells you know
			return true
		end
	end
	return false
end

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

-- Whether the game lists an imbue on your main-hand weapon (on Forever, the
-- Firestone: "Enchant 1803, kind 3" for Firestone 1): true, false, or nil
-- when it won't say.
local function ImbueOnMainHand()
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
			elseif has and kind == IMBUE then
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

-- true when a Firestone is on your main-hand weapon, false when it isn't,
-- nil when the game won't say. An oil can be on along with it and doesn't
-- count either way.
local function FirestoneOn()
	-- The game lists the Firestone on your weapon as an imbue (an oil is a
	-- temporary enchant, an enchanter's enchant a permanent one).
	local imbue = ImbueOnMainHand()
	if imbue then
		return true
	end
	-- Its line on the weapon's tooltip, "Firestone 1 (2 hours)".
	local wanted = L["Firestone"]:lower()
	local buffs = TooltipBuffs()
	for _, text in ipairs(buffs or {}) do
		if text:lower():find(wanted, 1, true) then
			return true
		end
	end
	if imbue == false or buffs then
		return false
	end
	return nil
end

-- Whether to remind you about the Firestone, and why (for the log and the check).
function Reminders:WeaponState()
	if not (charDB and (charDB.seen or KnowsCreateFirestone())) then
		return false, "you don't make Firestones yet"
	end
	local hand = MainHand()
	if hand ~= "weapon" then
		return false, hand == "empty" and "no weapon in your main hand" or "a fishing pole in your hand"
	end
	local on = FirestoneOn()
	if on == nil then
		on = state.firestoneOn -- the game won't say right now: go by what it said last
		if on == nil then
			return false, "the game won't say what's on your weapon"
		end
	end
	state.firestoneOn = on
	if on then
		return false, "your weapon has a Firestone on it"
	end
	return true, "your weapon has no Firestone"
end

function Reminders:ReadBags()
	local info = FindFirestone()
	state.inBags = info ~= nil
	if info and charDB then
		if not charDB.seen then
			charDB.seen = true
			ns.Debug("Reminders: a Firestone in your bags, Firestone reminders on")
		end
		charDB.icon = ns.Readable(info.iconFileID) or charDB.icon
	end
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
	local armorOff = not quiet and db.armor and #armors > 0 and state.armor == false
	local weaponBare, why = self:WeaponState()
	weaponBare = weaponBare and not quiet and db.firestone
	if armorOff ~= state.armorOff or weaponBare ~= state.weaponBare or why ~= state.weaponWhy then
		ns.Debug("Reminders:", armorOff and "armor off;" or "armor fine;", "Firestone:", why,
			weaponBare and "(reminding)" or "")
		state.armorOff, state.weaponBare, state.weaponWhy, state.dirty = armorOff, weaponBare, why, true
	end
end

-- /lockeye reminders check: what Lockeye sees of your Firestone and weapon.
function Reminders:PrintCheck()
	local lines = {}
	local function Add(text)
		lines[#lines + 1] = text
	end
	local info = FindFirestone()
	Add(info and L["Firestone in your bags: %s"]:format(Text(info.itemName) or "?") or L["No Firestone in your bags."])
	Add(KnowsCreateFirestone() and L["You know Create Firestone."] or L["Lockeye doesn't see Create Firestone in your spellbook."])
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
				local left = ns.Readable(enchant.timeLeft)
				Add(L["  Enchant %s: kind %s (1 permanent, 2 temporary, 3 imbue), %s left, on: %s"]:format(
					tostring(ns.Readable(enchant.enchantID)), tostring(ns.Readable(enchant.enchantType)),
					type(left) == "number" and string.format("%d:%02d", math.floor(left / 60000), math.floor(left / 1000) % 60) or "?",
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
	if C_UnitAuras.GetAuraDataByIndex and not InCombatLockdown() then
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
	local _, why = self:WeaponState()
	Add(L["Firestone reminder: %s."]:format(why))
	local db = self.db
	if not (db.enabled and db.firestone) then
		Add(L["The Firestone reminder is turned off in the options."])
	elseif Away() then
		Add(L["Reminders are quiet while you're dead or on a flight."])
	elseif db.hideResting and ns.Readable(IsResting(), false) then
		Add(L["Reminders are quiet in towns and inns (/lockeye reminders resting off shows them there)."])
	elseif InCombatLockdown() then
		Add(L["In combat your buffs can't be read, so Lockeye goes by what it saw before the fight."])
	end
	for _, line in ipairs(lines) do
		ns.Print(line)
		ns.Debug("Reminders check:", line)
	end
end

---------------------------------------------------------------------------
-- The lines
---------------------------------------------------------------------------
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
	frame.armor = CreateRow(frame)
	frame.weapon = CreateRow(frame)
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
	for _, row in ipairs({ frame.armor, frame.weapon }) do
		ns.Media.ApplyFont(row.text, "Default", 13, "OUTLINE")
		row.text:SetTextColor(db.color[1], db.color[2], db.color[3])
	end
	ns.Frames.UpdateMover(frame)
	ns.Frames.ApplyPosition(self, frame)
	self:Refresh()
end

-- Which lines to show: the real ones, or both as a sample.
function Reminders:Lines()
	local sample = state.test or state.preview or ns:IsUnlocked()
	return sample or state.armorOff, sample or state.weaponBare
end

function Reminders:Render()
	local frame = self.frame
	local showArmor, showWeapon = self:Lines()
	local rows = {}
	if showArmor then
		local row = frame.armor
		local name = self.armorName or SpellName(706, "Demon Armor")
		row.icon:SetTexture(C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(self.armorID or 706) or nil)
		row.text:SetText(L["No %s on you"]:format(name))
		row.note:SetText("")
		rows[#rows + 1] = row
	end
	frame.armor:SetShown(showArmor and true or false)
	if showWeapon then
		local row = frame.weapon
		row.icon:SetTexture(charDB and charDB.icon or FIRESTONE_ICON)
		row.text:SetText(L["No Firestone on your weapon"])
		row.note:SetText(state.weaponBare and not state.inBags and L["None in your bags: make one"] or "")
		rows[#rows + 1] = row
	end
	frame.weapon:SetShown(showWeapon and true or false)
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
		{ type = "toggle", label = L["When my weapon has no Firestone"], key = "firestone", slash = "firestone" },
		{ type = "toggle", label = L["Not in towns and inns"], key = "hideResting", slash = "resting" },
		{ type = "button", label = L["Say what Lockeye sees of my weapon"], slash = "check", func = function()
			self:PrintCheck()
		end },
		{ type = "color", label = L["Text color"], key = "color", slash = "color" },
		{ type = "note", text = L["The Firestone reminder starts once you know Create Firestone. It stays quiet while you hold a fishing pole. An oil can be on your weapon along with a Firestone, so it doesn't count."] },
		{ type = "header", label = L["Position & Size"] },
	}
	for _, spec in ipairs(ns.Frames.PositionOptions(self)) do
		controls[#controls + 1] = spec
	end
	return {
		{
			name = L["Reminders"],
			keys = { "enabled", "armor", "firestone", "hideResting", "color", "position", "scale" },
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
	if type(LockeyeCharDB.firestone) ~= "table" then
		LockeyeCharDB.firestone = {}
	end
	charDB = LockeyeCharDB.firestone
end

function Reminders:ShouldEnable()
	return ns.IsWarlock()
end

function Reminders:OnEnable()
	self:CreateFrame()
	local events = ns.CreateEventFrame(self)
	for _, event in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "WEAPON_ENCHANT_CHANGED",
		"PLAYER_UPDATE_RESTING", "PLAYER_ENTERING_WORLD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
		"PLAYER_REGEN_ENABLED", "SPELLS_CHANGED" }) do
		events:RegisterEvent(event)
	end
	events:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
	events:RegisterUnitEvent("UNIT_AURA", "player")
	events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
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

for _, event in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "WEAPON_ENCHANT_CHANGED", "UNIT_INVENTORY_CHANGED",
	"PLAYER_UPDATE_RESTING", "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_REGEN_ENABLED", "SPELLS_CHANGED", "UNIT_AURA" }) do
	Reminders[event] = function(self)
		self:Refresh()
	end
end

-- Casting your armor puts it on, even in combat when your buffs can't be read.
function Reminders:UNIT_SPELLCAST_SUCCEEDED(_, _, spellID)
	if IsArmor(spellID) then
		state.armor, state.armorEnds = true, nil
		self:Refresh()
	end
end

-- For the tests.
Reminders.state = state
