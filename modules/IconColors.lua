---@diagnostic disable: undefined-global
local _, ns = ...
local addon = ns.addon
local IconColors = {}
addon.IconColors = IconColors

local GetSafeName = ns.DisplayShared.GetSafeName
local GetSafeFrameValue = ns.DisplayShared.GetSafeFrameValue
local active = {}
local hooks = setmetatable({}, { __mode = "k" })

function IconColors:GetSettings()
    return addon.db and addon.db.profile and addon.db.profile.iconColors
end

function IconColors:GetRuleKey(class, spec, bar, button, spell)
    local key = table.concat({ class or "", spec or "", bar or "", button or "" }, "|")
    return spell and (key .. "|" .. spell) or key
end

-- The highest-ranked matching rule wins. Two rules with the same filters
-- share a key, so a valid ruleset cannot have two matching rules at one rank.
function IconColors:GetMatchingRules()
    local settings = self:GetSettings()
    if not (settings and settings.enabled and type(settings.rules) == "table" and next(settings.rules)) then return end
    local _, class = UnitClass("player")
    local spec = addon.Profiles:GetSpec()
    local rgb = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    local classColor = rgb and { rgb.r, rgb.g, rgb.b }
    local matching = {}
    for _, rule in pairs(settings.rules) do
        if type(rule) == "table" and (not rule.class or rule.class == class) and (not rule.spec or rule.spec == spec) then
            local color = rule.color
            if rule.classColor then color = classColor end
            if rule.original or (type(color) == "table" and type(color[1]) == "number"
                and type(color[2]) == "number" and type(color[3]) == "number") then
                matching[#matching + 1] = {
                    rule = rule, color = color,
                    rank = (rule.button and 16 or 0) + (rule.spell and 8 or 0) + (rule.bar and 4 or 0)
                        + (rule.spec and 2 or 0) + (rule.class and 1 or 0),
                }
            end
        end
    end
    table.sort(matching, function(a, b) return a.rank > b.rank end)
    return matching
end

function IconColors:GetColor(rules, bar, name, button)
    local spell
    for _, entry in ipairs(rules) do
        local rule = entry.rule
        if (not rule.bar or rule.bar == bar) and (not rule.button or rule.button == name) then
            if rule.spell and spell == nil then
                spell = addon.Keybinds:GetButtonSpellID(button) or false
            end
            if not rule.spell or rule.spell == spell then return not rule.original and entry.color or nil end
        end
    end
end

local function GetIcon(button, name)
    local ok, icon = pcall(function() return button.icon end)
    if not ok or not addon:IsValueAccessible(icon) then return end
    if not icon then
        ok, icon = pcall(function() return button.Icon end)
        if not ok or not addon:IsValueAccessible(icon) then return end
    end
    icon = icon or _G[name .. "Icon"]
    if not addon:IsValueAccessible(icon) or not icon or GetSafeFrameValue(icon, "IsForbidden") then return end
    if GetSafeFrameValue(icon, "GetObjectType") == "Texture" then return icon end
end

local function ReadColor(icon)
    local ok, r, g, b, a = pcall(function() return icon:GetVertexColor() end)
    if not ok then return end
    if not (addon:IsValueAccessible(r) and addon:IsValueAccessible(g)
        and addon:IsValueAccessible(b) and addon:IsValueAccessible(a)) then return end
    if type(r) == "number" and type(g) == "number" and type(b) == "number" and type(a) == "number" then
        return r, g, b, a
    end
end

local function WriteColor(icon, state, r, g, b, a)
    state.writing = true
    local ok = pcall(function() icon:SetVertexColor(r, g, b, a) end)
    state.writing = nil
    return ok
end

-- The widget can round the shade to 8-bit channels.
local function SameChannel(actual, desired)
    return math.abs(actual - desired) < 1 / 255
end

local function RefreshColor(icon, state)
    local r, g, b, a = ReadColor(icon)
    local applied = state.applied
    local ours = applied and r == applied[1] and g == applied[2] and b == applied[3] and a == applied[4]
    local color = state.color
    if not color then
        if ours then WriteColor(icon, state, 1, 1, 1, a) end
        state.applied = nil
        return
    end
    -- Usability, range and resource indicators take priority. Only shade a
    -- neutral icon and leave its alpha, desaturation, cooldown and mask alone.
    if not ours and (r ~= 1 or g ~= 1 or b ~= 1) then
        state.applied = nil
        return
    end
    if ours and SameChannel(r, color[1]) and SameChannel(g, color[2]) and SameChannel(b, color[3]) then return end
    if WriteColor(icon, state, color[1], color[2], color[3], a) then
        local rr, gg, bb, aa = ReadColor(icon)
        state.applied = rr and SameChannel(rr, color[1]) and SameChannel(gg, color[2])
            and SameChannel(bb, color[3]) and { rr, gg, bb, aa } or nil
    end
end

local function OnNativeColor(icon)
    local state = hooks[icon]
    if not state or state.writing or not state.color then return end
    state.applied = nil
    RefreshColor(icon, state)
end

local function EnsureHook(icon)
    local state = hooks[icon]
    if state then return state end
    if type(hooksecurefunc) ~= "function" or (InCombatLockdown and InCombatLockdown()) then return end
    local ok = pcall(hooksecurefunc, icon, "SetVertexColor", OnNativeColor)
    if not ok then return end
    state = {}
    hooks[icon] = state
    pcall(function()
        if icon.SetVertexColorFromBoolean then
            hooksecurefunc(icon, "SetVertexColorFromBoolean", function(self)
                local current = hooks[self]
                if current and current.color and not current.writing then RefreshColor(self, current) end
            end)
        end
    end)
    return state
end

local function Release(button)
    local icon = active[button]
    if not icon then return end
    local state = hooks[icon]
    state.color = nil
    RefreshColor(icon, state)
    active[button] = nil
end

function IconColors:Clear()
    for button in pairs(active) do Release(button) end
end

function IconColors:UpdateButton(button, rules)
    if not rules or #rules == 0 then return Release(button) end
    local name = GetSafeName(button)
    local color = name and not GetSafeFrameValue(button, "IsForbidden")
        and self:GetColor(rules, addon.Bars:GetBarInfo(name), name, button)
    local icon = color and GetIcon(button, name)
    if icon ~= active[button] then Release(button) end
    if not icon then return end
    local state = EnsureHook(icon)
    if not state then return end
    active[button] = icon
    state.color = color
    RefreshColor(icon, state)
end

function IconColors:UpdateAll(buttons)
    local rules = self:GetMatchingRules()
    if not rules or #rules == 0 then return self:Clear() end
    local seen = {}
    for _, button in ipairs(buttons or {}) do
        self:UpdateButton(button, rules)
        if active[button] then seen[button] = true end
    end
    for button in pairs(active) do
        if not seen[button] then Release(button) end
    end
end
