local _, NS = ...
-- Parts that ZENIAL UI owns. ZenialUI.Owns(feature) says whether ZenialUI shows that part itself; Crit then
-- steps back. The answer is read here only; Core re-reads it at login, at ADDON_LOADED "ZenialUI" and whenever
-- ZenialUI reports a change.
local O = {}
NS.Owns = O

O.FEATURES = {"critTexts", "killStreak", "procCards", "logColors"}
O.state = {}

-- true only for a ZenialUI with the known interface that answers exactly true.
function O.Read(env, feature)
    local ui = type(env) == "table" and env.ZenialUI
    if type(ui) ~= "table" or not ui.OwnsVersion or type(ui.Owns) ~= "function" or type(feature) ~= "string" then return false end
    local ok, owned = pcall(ui.Owns, feature)
    return ok and owned == true
end

-- Reads all features again; true when an answer changed.
function O.Refresh(env)
    local changed = false
    for _, feature in ipairs(O.FEATURES) do
        local owned = O.Read(env, feature)
        if O.state[feature] ~= owned then changed = true end
        O.state[feature] = owned
    end
    return changed
end

function O.Is(feature) return O.state[feature] == true end

-- Registers fn at ZenialUI once per ZenialUI table; false when there is nothing to register at.
function O.Hook(env, fn)
    local ui = type(env) == "table" and env.ZenialUI
    if type(ui) ~= "table" or not ui.OwnsVersion or type(ui.OnOwnsChanged) ~= "function" then return false end
    if O.hooked == ui then return true end
    local ok = pcall(ui.OnOwnsChanged, fn)
    if ok then O.hooked = ui end
    return ok
end

-- The ZenialUI marker: its store holds the backup of the combat log filter that Crit made.
function O.AdoptedBackup(env)
    local db = type(env) == "table" and env.ZenialUIDB
    local global = type(db) == "table" and db.global
    return type(global) == "table" and global.adoptedCritBackup == true
end

-- feature: a name, a list of names (one owned part is enough) or a function that returns either (or nil).
local function anyOwned(feature)
    if type(feature) == "function" then feature = feature() end
    if type(feature) == "table" then
        for _, name in ipairs(feature) do if O.Is(name) then return true end end
        return false
    end
    return feature ~= nil and O.Is(feature)
end
O.AnyOwned = anyOwned

-- Form helpers: a row of an owned part is disabled; its own `enabled` still decides when it says no.
function O.Lock(feature, spec)
    local own = spec.enabled
    spec.enabled = function()
        if anyOwned(feature) then return false end
        if own then return own() end
        return true
    end
    return spec
end

-- One short line while the part is owned, nothing otherwise.
function O.Note(feature)
    return function() return anyOwned(feature) and "Runs in ZenialUI." or "" end
end
