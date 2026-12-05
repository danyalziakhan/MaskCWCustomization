local nativeSettings = nil

local configFileName = "config.json"
local settings = {
  cwCooldown = 25,
  cwPlusCooldown = 15,
  cwPlusPlusCooldown = 5,
  deactivatePreventionUptoFiveStars = false,
  allowInCombat = false,
}

local function LoadSettings()
  local file = io.open(configFileName, "r")
  if file ~= nil then
    local configStr = file:read("*a")
    file:close()
    local ok, loaded = pcall(json.decode, configStr)
    if ok and type(loaded) == "table" then
      for key, value in pairs(settings) do
        if type(loaded[key]) == type(value) then
          settings[key] = loaded[key]
        end
      end
    end
  end
end

local function SaveSettings()
  local file = io.open(configFileName, "w")
  if file ~= nil then
    local jconfig = json.encode(settings)
    file:write(jconfig)
    file:close()
  end
end

---@param recordNameArray any
local function ArrayRemove(recordNameArray)
  local newArray = TweakDB:GetFlat(recordNameArray)
  table.remove(newArray)
  TweakDB:SetFlat(recordNameArray, newArray)
end

---@param recordNameArray any
---@param element any
local function ArrayInsert(recordNameArray, element)
  local newArray = TweakDB:GetFlat(recordNameArray)
  table.insert(newArray, element)
  TweakDB:SetFlat(recordNameArray, newArray)
end

---@param recordNameArray any
---@param element any
---@param pos integer
local function ArrayInsertAtPos(recordNameArray, element, pos)
  local newArray = TweakDB:GetFlat(recordNameArray)
  table.insert(newArray, pos, element)
  TweakDB:SetFlat(recordNameArray, newArray)
end

local function IsRechargeModifier(id)
  local statType = TweakDB:GetFlat(TweakDBID.new(id, ".statType"))
  return statType ~= nil and tostring(statType) == tostring(TweakDBID.new("BaseStats.CWMaskRechargeDuration"))
end

local function IsCombatPrereq(id)
  local stateName = TweakDB:GetFlat(TweakDBID.new(id, ".stateName"))
  return stateName ~= nil and Game.NameToString(stateName) == "InCombat"
end

local function ArrayRemoveMatching(recordNameArray, predicate)
  local newArray = {}
  for _, id in ipairs(TweakDB:GetFlat(recordNameArray)) do
    if not predicate(id) then
      table.insert(newArray, id)
    end
  end
  TweakDB:SetFlat(recordNameArray, newArray)
end

local function CreateGameplayLogicPackageUIData(recordName, floatValues, iconPath, intValues, localizedDescription,
                                          localizedName, nameValues, stats)
  if TweakDB:GetRecord(recordName) == nil then
    TweakDB:CreateRecord(recordName, "gamedataGameplayLogicPackageUIData_Record")
    TweakDB:SetFlatNoUpdate(recordName .. ".floatValues", floatValues)
    TweakDB:SetFlatNoUpdate(recordName .. ".iconPath", iconPath)
    TweakDB:SetFlatNoUpdate(recordName .. ".intValues", intValues)
    TweakDB:SetFlatNoUpdate(recordName .. ".localizedDescription", localizedDescription)
    TweakDB:SetFlatNoUpdate(recordName .. ".localizedName", localizedName)
    TweakDB:SetFlatNoUpdate(recordName .. ".nameValues", nameValues)
    TweakDB:SetFlatNoUpdate(recordName .. ".stats", stats)
    TweakDB:Update(recordName)
    return true
  else
    TweakDB:SetFlat(recordName .. ".floatValues", floatValues)
    return false
  end
end

local function CreateConstantStatModifier(recordName, modifierType, statType, value)
  if TweakDB:GetRecord(recordName) == nil then
    TweakDB:CreateRecord(recordName, "gamedataConstantStatModifier_Record")
    TweakDB:SetFlatNoUpdate(recordName .. ".modifierType", modifierType)
    TweakDB:SetFlatNoUpdate(recordName .. ".statType", statType)
    TweakDB:SetFlatNoUpdate(recordName .. ".value", value)
    TweakDB:Update(recordName)
    return true
  else
    TweakDB:SetFlat(recordName .. ".value", value)
    return false
  end
end

local function CreateMaskCWGameplayLogicPackage(recordName, UIData)
  if TweakDB:GetRecord(recordName) == nil then
    TweakDB:CreateRecord(recordName, "gamedataGameplayLogicPackage_Record")
    TweakDB:SetFlatNoUpdate(recordName .. ".UIData", UIData)
    TweakDB:SetFlatNoUpdate(recordName .. ".animationWrapperOverrides", {})
    TweakDB:SetFlatNoUpdate(recordName .. ".effectors", {})
    TweakDB:SetFlatNoUpdate(recordName .. ".items", {})
    TweakDB:SetFlatNoUpdate(recordName .. ".stackable", false)
    TweakDB:SetFlatNoUpdate(recordName .. ".statPools", {})
    TweakDB:SetFlatNoUpdate(recordName .. ".stats", {})
    TweakDB:Update(recordName)
  else
    TweakDB:SetFlat(recordName .. ".UIData", UIData)
    TweakDB:SetFlat(recordName .. ".animationWrapperOverrides", {})
    TweakDB:SetFlat(recordName .. ".effectors", {})
    TweakDB:SetFlat(recordName .. ".items", {})
    TweakDB:SetFlat(recordName .. ".stackable", false)
    TweakDB:SetFlat(recordName .. ".statPools", {})
    TweakDB:SetFlat(recordName .. ".stats", {})
  end
end

-- CyberwareAction.UseCWMask_inline0
local function CreateCWMaskCombatPSMPrereq(recordName)
  if TweakDB:GetRecord(recordName) == nil then
    TweakDB:CreateRecord(recordName, "gamedataIPrereq_Record")
    TweakDB:SetFlatNoUpdate(recordName .. ".stateName", "InCombat")
    TweakDB:SetFlatNoUpdate(recordName .. ".isInState", false)
    TweakDB:SetFlatNoUpdate(recordName .. ".prereqClassName", "CombatPSMPrereq")
    TweakDB:Update(recordName)
  else
    TweakDB:SetFlat(recordName .. ".stateName", "InCombat")
    TweakDB:SetFlat(recordName .. ".isInState", false)
    TweakDB:SetFlat(recordName .. ".prereqClassName", "CombatPSMPrereq")
  end
end

local function SetTweak()
  -- base\gameplay\static_data\database\characters\player\player_base_stats.tweak
  -- {
  --   statType = "BaseStats.CWMaskRechargeDuration";
  --   modifierType = "Additive";
  --   value = 1500;
  -- } : ConstantStatModifier

  if CreateGameplayLogicPackageUIData("Items.MaskCWGameplayLogicPackageUIData", { settings.cwCooldown }, "cw_facemask", {}, "LocKey#93182", "", {}, {}) then
    CreateMaskCWGameplayLogicPackage("Items.MaskCWGameplayLogicPackage", "Items.MaskCWGameplayLogicPackageUIData")
    ArrayRemove("Items.MaskCW.OnEquip")
    ArrayInsert("Items.MaskCW.OnEquip", "Items.MaskCWGameplayLogicPackage")
  end

  if CreateGameplayLogicPackageUIData("Items.MaskCWPlusGameplayLogicPackageUIData", { settings.cwPlusCooldown }, "cw_facemask", {}, "LocKey#93182", "", {}, {}) then
    CreateMaskCWGameplayLogicPackage("Items.MaskCWPlusGameplayLogicPackage", "Items.MaskCWPlusGameplayLogicPackageUIData")
    ArrayRemove("Items.MaskCWPlus.OnEquip")
    ArrayInsert("Items.MaskCWPlus.OnEquip", "Items.MaskCWPlusGameplayLogicPackage")
  end

  if CreateGameplayLogicPackageUIData("Items.MaskCWPlusPlusGameplayLogicPackageUIData", { settings.cwPlusPlusCooldown }, "cw_facemask", {}, "LocKey#93182", "", {}, {}) then
    CreateMaskCWGameplayLogicPackage("Items.MaskCWPlusPlusGameplayLogicPackage",
      "Items.MaskCWPlusPlusGameplayLogicPackageUIData")
    ArrayRemove("Items.MaskCWPlusPlus.OnEquip")
    ArrayInsert("Items.MaskCWPlusPlus.OnEquip", "Items.MaskCWPlusPlusGameplayLogicPackage")
  end

  if CreateConstantStatModifier("Items.MaskCWCooldownConstantStatModifier", "Additive", "BaseStats.CWMaskRechargeDuration", -1500.000000 + settings.cwCooldown) then
    ArrayRemoveMatching("Items.MaskCW.statModifiers", IsRechargeModifier)
    ArrayInsert("Items.MaskCW.statModifiers", "Items.MaskCWCooldownConstantStatModifier")
  end

  if CreateConstantStatModifier("Items.MaskCWPlusCooldownConstantStatModifier", "Additive", "BaseStats.CWMaskRechargeDuration", -1500.000000 + settings.cwPlusCooldown) then
    ArrayRemoveMatching("Items.MaskCWPlus.statModifiers", IsRechargeModifier)
    ArrayInsert("Items.MaskCWPlus.statModifiers", "Items.MaskCWPlusCooldownConstantStatModifier")
  end

  if CreateConstantStatModifier("Items.MaskCWPlusPlusCooldownConstantStatModifier", "Additive", "BaseStats.CWMaskRechargeDuration", -1500.000000 + settings.cwPlusPlusCooldown) then
    ArrayRemoveMatching("Items.MaskCWPlusPlus.statModifiers", IsRechargeModifier)
    ArrayInsert("Items.MaskCWPlusPlus.statModifiers", "Items.MaskCWPlusPlusCooldownConstantStatModifier")
  end

  local hasCombatPrereq = false

  for _, id in ipairs(TweakDB:GetFlat("CyberwareAction.UseCWMask.instigatorPrereqs")) do
    if IsCombatPrereq(id) then
      hasCombatPrereq = true
    end
  end

  if settings.allowInCombat then
    if hasCombatPrereq then
      ArrayRemoveMatching("CyberwareAction.UseCWMask.instigatorPrereqs", IsCombatPrereq)
    end
  else
    if not hasCombatPrereq then
      CreateCWMaskCombatPSMPrereq("CyberwareAction.UseCWMaskCombatPSMPrereq")
      ArrayInsertAtPos("CyberwareAction.UseCWMask.instigatorPrereqs", "CyberwareAction.UseCWMaskCombatPSMPrereq", 1)
    end
  end
end

local function InitializeUI()
  nativeSettings = GetMod("nativeSettings")

  if nativeSettings == nil then return end

  if not nativeSettings.pathExists("/MaskCWCustomization") then
    nativeSettings.addTab(
      "/MaskCWCustomization",
      "Mask CW"
    )
  end

  -- This text is taken from Seijax's Weapon Handling Control
  -- https://www.nexusmods.com/cyberpunk2077/mods/11474
  nativeSettings.addSubcategory("/MaskCWCustomization/Disclaimer",
    "After changing the settings, you must reload the last save or checkpoint for the settings to be applied", 0)

  nativeSettings.addSubcategory("/MaskCWCustomization/Controls", "Behavioral Imprint-synced Faceplate Cyberware", 1)
  nativeSettings.addSubcategory("/MaskCWCustomization/Miscellaneous", "Miscellaneous", 2)

  -- Cooldown customization
  nativeSettings.addRangeInt(
    "/MaskCWCustomization/Controls",
    "Tier 5 Cooldown",
    "Changes the Cooldown of Tier 5 Cyberware",
    0,
    1500,
    1,
    settings.cwCooldown,
    25,
    function(value)
      settings.cwCooldown = value
      SetTweak()
      SaveSettings()
    end)

  nativeSettings.addRangeInt(
    "/MaskCWCustomization/Controls",
    "Tier 5+ Cooldown",
    "Changes the Cooldown of Tier 5+ Cyberware",
    0,
    600,
    1,
    settings.cwPlusCooldown,
    15,
    function(value)
      settings.cwPlusCooldown = value
      SetTweak()
      SaveSettings()
    end)

  nativeSettings.addRangeInt(
    "/MaskCWCustomization/Controls",
    "Tier 5++ Cooldown",
    "Changes the Cooldown of Tier 5++ Cyberware",
    0,
    300,
    1,
    settings.cwPlusPlusCooldown,
    5,
    function(value)
      settings.cwPlusPlusCooldown = value
      SetTweak()
      SaveSettings()
    end)

  -- Miscellaneous customization
  nativeSettings.addSwitch("/MaskCWCustomization/Miscellaneous", "Deactivate Prevention Up To Five Stars",
    "Disable the police even when there are five stars", settings.deactivatePreventionUptoFiveStars, false, function(state)
      settings.deactivatePreventionUptoFiveStars = state
      SetTweak()
      SaveSettings()
    end)

  nativeSettings.addSwitch("/MaskCWCustomization/Miscellaneous", "Allow In Combat",
    "Allow the use of Cyberware during the combat", settings.allowInCombat, false, function(state)
      settings.allowInCombat = state
      SetTweak()
      SaveSettings()
    end)
end

registerForEvent("onInit", function()
  LoadSettings()
  InitializeUI()

  Override('MaskCWCustomization.MaskCWCustomization', 'DeactivatePreventionUptoFiveStars;', function()
    return settings.deactivatePreventionUptoFiveStars
  end)

  Override('MaskCWCustomization.MaskCWCustomization', 'AllowInCombat;', function()
    return settings.allowInCombat
  end)

  SetTweak()
end)
