---@diagnostic disable: undefined-global
local _, ns = ...
local addon = ns.addon
local Options = addon.Options
local function T(key) return addon.L[key] or key end
local ANY = "*"
local DEFAULT_COLOR = { .25, 1, .65 }
local scope = {}

local function settings()
    return addon.IconColors:GetSettings()
end

local function rules()
    local options = settings()
    return type(options.rules) == "table" and options.rules or {}
end

local function ruleKey()
    return addon.IconColors:GetRuleKey(scope.class, scope.spec, scope.bar, scope.button, scope.spell)
end

local function selectedRule()
    return rules()[ruleKey()]
end

local function refreshIcons()
    if addon:IsReady() then addon.Core:FullUpdate() end
end

local function saveRule(treatment, color)
    local entries = rules()
    if treatment ~= "inherit" then
        entries[ruleKey()] = {
            class = scope.class, spec = scope.spec, bar = scope.bar, button = scope.button, spell = scope.spell,
            original = treatment == "original" or nil, classColor = treatment == "class" or nil,
            color = color and { unpack(color) },
        }
    else
        entries[ruleKey()] = nil
    end
    settings().rules = entries
    refreshIcons()
end

local function classList()
    local names, ids = {}, {}
    local playerName, playerClass, playerID = UnitClass("player")
    local count = GetNumClasses and GetClassInfo and GetNumClasses() or 0
    for id = 1, count do
        local name, token, classID = GetClassInfo(id)
        if token then names[token], ids[token] = name, classID or id end
    end
    if playerClass and not names[playerClass] then
        names[playerClass], ids[playerClass] = playerName, playerID
    end
    names[ANY] = T("Any Class")
    return names, ids
end

local function specList(class, savedSpec)
    local names = { [ANY] = T("Any Specialization") }
    if not class then return names end
    local _, ids = classList()
    local classID = ids[class]
    local api = C_SpecializationInfo
    local countSpecs = api and api.GetNumSpecializationsForClassID or GetNumSpecializationsForClassID
    if classID and countSpecs and GetSpecializationInfoForClassID then
        local ok, count = pcall(countSpecs, classID)
        if ok and type(count) == "number" and addon:IsValueAccessible(count) then
            for index = 1, count do
                local found, id, name = pcall(GetSpecializationInfoForClassID, classID, index)
                if found and addon:IsValueAccessible(id) and addon:IsValueAccessible(name)
                    and type(id) == "number" and type(name) == "string" then names[id] = name end
            end
        end
    end
    local _, playerClass = UnitClass("player")
    if class == playerClass then
        local id, name = addon.Profiles:GetSpec()
        if id and name then names[id] = name end
    end
    if savedSpec and not names[savedSpec] then
        names[savedSpec] = tostring(savedSpec)
        if GetSpecializationInfoForSpecID then
            local ok, id, name = pcall(GetSpecializationInfoForSpecID, savedSpec)
            if ok and addon:IsValueAccessible(id) and addon:IsValueAccessible(name) and id == savedSpec then
                names[savedSpec] = name or names[savedSpec]
            end
        end
    end
    return names
end

local function barList()
    local names = { [ANY] = T("Any Bar") }
    for _, bar in ipairs(addon.Bars:GetBarList()) do names[bar.key] = bar.label end
    if scope.bar and not names[scope.bar] then names[scope.bar] = scope.bar end
    return names
end

local function buttonList()
    local names = { [ANY] = T("Any Button") }
    if scope.bar then
        for _, button in ipairs(addon.Bars:GetButtonsOnBar(scope.bar)) do
            local name = ns.DisplayShared.GetSafeName(button)
            if name then
                local key = addon.Keybinds:GetFullBindingText(button)
                names[name] = key and key ~= "" and (key .. "  ·  " .. name) or name
            end
        end
    end
    if scope.button and not names[scope.button] then names[scope.button] = scope.button end
    return names
end

local function spellLabel(id)
    return addon.Keybinds:GetSpellName(id) or string.format(T("Spell #%d"), id)
end

local function spellList()
    local names = { [ANY] = T("Any Spell") }
    local buttons = scope.bar and addon.Bars:GetButtonsOnBar(scope.bar) or addon.Bars:GetAllButtons()
    for _, button in ipairs(buttons) do
        local id = addon.Keybinds:GetButtonSpellID(button)
        if id and not names[id] then names[id] = spellLabel(id) end
    end
    if scope.spell and not names[scope.spell] then names[scope.spell] = spellLabel(scope.spell) end
    return names
end

local TREATMENT = { inherit = T("Inherit"), tint = T("Tint Icon"), class = T("Class Color"), original = T("Original Icon") }

local function getTreatment(rule)
    if not rule then return "inherit" end
    if rule.original then return "original" end
    if rule.classColor then return "class" end
    return "tint"
end

local function sortNames(values)
    local order = { ANY }
    for key in pairs(values) do
        if key ~= ANY then order[#order + 1] = key end
    end
    table.sort(order, function(a, b)
        if a == ANY then return b ~= ANY end
        if b == ANY then return false end
        if values[a] ~= values[b] then return values[a] < values[b] end
        return tostring(a) < tostring(b)
    end)
    return order
end

local function ruleList()
    local names = { [ANY] = T("Choose a Rule") }
    local classes, bars, specs = classList(), barList(), {}
    for key, rule in pairs(rules()) do
        if type(rule) == "table" then
            local parts = {}
            if rule.class then parts[#parts + 1] = classes[rule.class] or rule.class end
            if rule.spec then
                local class = rule.class or ANY
                specs[class] = specs[class] or specList(rule.class)
                parts[#parts + 1] = specs[class][rule.spec] or tostring(rule.spec)
            end
            if rule.bar then parts[#parts + 1] = bars[rule.bar] or rule.bar end
            if rule.button then parts[#parts + 1] = rule.button end
            if rule.spell then parts[#parts + 1] = spellLabel(rule.spell) end
            local label = #parts > 0 and table.concat(parts, "  ·  ") or T("All Action Buttons")
            names[key] = label .. "  ·  " .. TREATMENT[getTreatment(rule)]
        end
    end
    return names
end

local function scopeOption(field, label, order, values, dependsOn, reset)
    return {
        type = "select", name = label, order = order, width = "full",
        values = values, sorting = function() return sortNames(values()) end,
        disabled = dependsOn and function() return not scope[dependsOn] end or nil,
        get = function() return scope[field] or ANY end,
        set = function(_, value)
            scope[field] = value ~= ANY and value or nil
            if reset then scope[reset] = nil end
        end,
    }
end

function Options:EditIconColor(button, followSpell)
    local name = ns.DisplayShared.GetSafeName(button)
    if not name then return end
    if followSpell then
        local spell = addon.Keybinds:GetButtonSpellID(button)
        if not spell then return end
        scope = { spell = spell }
    else
        scope = { bar = addon.Bars:GetBarInfo(name), button = name }
    end
    local panel = ns.OptionsKit and ns.OptionsKit.Panel
    if panel then panel:Open("iconColors") end
end

function Options.Groups.iconColors()
    return {
        type = "group", name = T("Icon Colors"), order = 2.8,
        desc = T("Apply a tint to your action button icons."),
        args = {
            enabled = {
                type = "toggle", order = 1, width = "full", name = T("Enable Icon Colors"),
                get = function() return settings().enabled end,
                set = function(_, value) settings().enabled = value; refreshIcons() end,
            },
            saved = {
                type = "select", order = 2, width = "full", name = T("Saved Icon Rules"),
                values = ruleList, sorting = function() return sortNames(ruleList()) end,
                get = function() return selectedRule() and ruleKey() or ANY end,
                set = function(_, key)
                    local rule = rules()[key]
                    scope = rule and {
                        class = rule.class, spec = rule.spec, bar = rule.bar, button = rule.button, spell = rule.spell,
                    } or {}
                end,
            },
            rule = {
                type = "group", inline = true, order = 3, name = T("Match Buttons"),
                args = {
                    class = scopeOption("class", T("Class"), 1, classList, nil, "spec"),
                    spec = scopeOption("spec", T("Specialization"), 2, function() return specList(scope.class, scope.spec) end, "class"),
                    bar = scopeOption("bar", T("Bar"), 3, barList, nil, "button"),
                    button = scopeOption("button", T("Button"), 4, buttonList, "bar"),
                    spell = scopeOption("spell", T("Spell"), 5, spellList),
                    priority = {
                        type = "description", order = 6, width = "full",
                        name = T("All selected filters must match. When rules overlap, button comes first, then spell, bar, specialization and class."),
                    },
                    treatment = {
                        type = "select", order = 7, name = T("Icon Treatment"),
                        desc = T("Inherit removes this rule. Original Icon keeps the game's artwork even when a broader rule applies."),
                        values = TREATMENT,
                        sorting = { "inherit", "tint", "class", "original" },
                        get = function() return getTreatment(selectedRule()) end,
                        set = function(_, value)
                            local rule = selectedRule()
                            local custom = rule and rule.color
                            saveRule(value, custom or (value == "tint" and DEFAULT_COLOR or nil))
                        end,
                    },
                    color = {
                        type = "color", order = 8, name = T("Icon Tint"),
                        desc = T("The tint shades the existing artwork. The bar's own range and usability colors take priority."),
                        disabled = function() return getTreatment(selectedRule()) ~= "tint" end,
                        get = function()
                            local rule = selectedRule()
                            return unpack(rule and rule.color or DEFAULT_COLOR)
                        end,
                        set = function(_, r, g, b) saveRule("tint", { r, g, b }) end,
                    },
                },
            },
        },
    }
end
