-- Records, at the data stage, the mod that first created each prototype.
-- (The lines are added in data-final-fixes as fixed tooltip fields, so nothing is saved in the save.)
-- No dependencies and a name starting with '0-', so this mod loads first, right after core.
-- The watch keeps running after the lines are added (data-final-fixes): prototypes that other mods
-- add or redefine later get their line again through lines.apply_late.
local lines = require("__0-entity-origin-tooltip__.lines")

local ORIGIN = {}
entity_origin_tooltip_origin = ORIGIN

-- Finds the outermost mod on the call stack (= the mod whose data.lua etc. is running now).
local function entry_mod()
  local found
  local level = 2
  while true do
    local info = debug.getinfo(level, "S")
    if not info then break end
    local m = info.source and info.source:match("^@__(.-)__/")
    if m then found = m end
    level = level + 1
  end
  return found
end

local function record(t, name)
  pcall(function()
    ORIGIN[t] = ORIGIN[t] or {}
    if ORIGIN[t][name] == nil then
      local mod = entry_mod()
      if mod then ORIGIN[t][name] = mod end
    end
  end)
end

-- Also records prototypes put in directly with data.raw[type][name] = ...
-- (Not called when an existing key is overwritten, so the first creator is kept.)
local function track(t, tbl)
  if getmetatable(tbl) ~= nil then
    log("[entity-origin-tooltip] data.raw." .. t .. " already has a metatable; direct assignments are not tracked")
    return
  end
  setmetatable(tbl, {
    __newindex = function(self, key, value)
      record(t, key)
      rawset(self, key, value)
      lines.apply_late(t, key, value)
    end,
  })
end

-- Prototypes that already exist at this point (from core) are counted as base.
for t, tbl in pairs(data.raw) do
  ORIGIN[t] = {}
  for name in pairs(tbl) do
    ORIGIN[t][name] = "base"
  end
  track(t, tbl)
end

-- When a new type table appears later (data.raw[new type] = {...}), it is watched too.
if getmetatable(data.raw) == nil then
  setmetatable(data.raw, {
    __newindex = function(self, t, tbl)
      rawset(self, t, tbl)
      if type(tbl) == "table" then
        for name in pairs(tbl) do record(t, name) end
        track(t, tbl)
        for name, proto in pairs(tbl) do lines.apply_late(t, name, proto) end
      end
    end,
  })
else
  log("[entity-origin-tooltip] data.raw already has a metatable; new prototype types are tracked only through data:extend")
end

-- Records prototypes registered with data:extend
local orig_extend = data.extend
data.extend = function(self, protos, ...)
  pcall(function()
    if type(protos) == "table" then
      for _, p in pairs(protos) do
        if type(p) == "table" and p.type and p.name
           and not (data.raw[p.type] and data.raw[p.type][p.name]) then
          record(p.type, p.name)
        end
      end
    end
  end)
  orig_extend(self, protos, ...)
  -- Add the lines only after everything in this call is in data.raw
  -- (so an item and the entity it places, registered together, don't both get a line)
  if entity_origin_tooltip_applied and type(protos) == "table" then
    for _, p in pairs(protos) do
      if type(p) == "table" and p.type and p.name and data.raw[p.type] then
        lines.apply_late(p.type, p.name, data.raw[p.type][p.name])
      end
    end
  end
end
