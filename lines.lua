-- Adds and removes source lines (used by data-final-fixes and, after it, by the watch in data.lua)
local C = require("__0-entity-origin-tooltip__.constants")

local L = {}

local function origin()
  return entity_origin_tooltip_origin or {}
end

-- Types that get a line: the non-entity types + every entity type except the skipped ones. Built on first use.
local ENTITY_TYPES, TARGET_TYPES
local function types()
  if TARGET_TYPES then return ENTITY_TYPES, TARGET_TYPES end
  ENTITY_TYPES, TARGET_TYPES = {}, {}
  if defines and defines.prototypes and defines.prototypes.entity then
    for t in pairs(defines.prototypes.entity) do
      if not C.SKIP_ENTITY_TYPES[t] then ENTITY_TYPES[t] = true end
    end
  else
    log("[entity-origin-tooltip] defines.prototypes.entity is not available; entities get no source line")
  end
  for _, t in pairs(C.NON_ENTITY_TYPES) do TARGET_TYPES[t] = true end
  for t in pairs(ENTITY_TYPES) do TARGET_TYPES[t] = true end
  return ENTITY_TYPES, TARGET_TYPES
end

-- Whether a value was made by this mod (has the shape of C.value).
-- When another mod copies a whole prototype, this value is copied with it, so it is found by its shape.
local function is_our_value(v)
  return type(v) == "table"
    and v[1] == "" and v[2] == "[color=" .. C.COLOR .. "]" and v[4] == "[/color]"
    and type(v[3]) == "table" and v[3][1] == "?"
    and type(v[3][2]) == "table" and type(v[3][2][1]) == "string"
    and v[3][2][1]:sub(1, 9) == "mod-name."
end

-- Removes every line of this mod from a prototype (including lines copied in from another one)
local function strip(proto)
  local fields = proto.custom_tooltip_fields
  if type(fields) == "table" then
    for i = #fields, 1, -1 do
      if type(fields[i]) == "table" and is_our_value(fields[i].value) then
        table.remove(fields, i)
      end
    end
    if next(fields) == nil then proto.custom_tooltip_fields = nil end
  end
  -- technology: unwrap {"?", {"", original description, "\n", line}, line} back to the original description
  local d = proto.localised_description
  while type(d) == "table" and d[1] == "?" and is_our_value(d[3])
        and type(d[2]) == "table" and d[2][1] == "" do
    d = d[2][2]
    proto.localised_description = d
  end
end

-- Technology tooltips don't draw custom_tooltip_fields,
-- so the source mod name is added at the end of the description instead.
-- Without localised_description the engine treats a trailing "-<number>" in the name as the level and
-- looks up the description without it, even when a key with the level exists
-- (logistics-2 -> technology-description.logistics; base sets automation-2's description explicitly).
local function add_to_description(proto, name, mod)
  local value = C.value(mod)
  local base = proto.localised_description
  if not base then
    local stripped = name:gsub("%-%d+$", "")
    base = {"technology-description." .. stripped}
  end
  -- with a description: "description + newline + source"; without a description key: the source only
  proto.localised_description = {"?", {"", base, "\n", value}, value}
end

-- Whether an entity named name exists and gets a line
local function entity_has_line(name)
  if type(name) ~= "string" then return false end
  local ORIGIN = origin()
  for et in pairs((types())) do
    if data.raw[et] and data.raw[et][name] and ORIGIN[et] and ORIGIN[et][name] then
      return true
    end
  end
  return false
end

-- Items that place an entity or tile with a line get no line of their own
-- (the item tooltip and Factoriopedia already show the entity's line, so it isn't shown twice).
local function places_lined_thing(proto)
  local ORIGIN = origin()
  local tile = type(proto.place_as_tile) == "table" and proto.place_as_tile.result
  if type(tile) == "string" and data.raw["tile"] and data.raw["tile"][tile]
     and ORIGIN["tile"] and ORIGIN["tile"][tile] then
    return true
  end
  return entity_has_line(proto.place_result) or entity_has_line(proto.plant_result)
end

-- Adds the line to one prototype (again). Any line of this mod already on it is removed first.
local function apply(t, name, proto)
  local entity_types, target_types = types()
  if not target_types[t] or type(proto) ~= "table" then return end
  strip(proto)
  local ORIGIN = origin()
  local mod = ORIGIN[t] and ORIGIN[t][name]
  if not mod then
    -- log prototypes that get no line because their source is unknown (for diagnosis)
    log("[entity-origin-tooltip] no origin recorded: " .. t .. "/" .. name)
    return
  end
  if t == "technology" then
    add_to_description(proto, name, mod)
  elseif entity_types[t] or not places_lined_thing(proto) then
    proto.custom_tooltip_fields = proto.custom_tooltip_fields or {}
    table.insert(proto.custom_tooltip_fields, {
      name = C.NAME,
      value = C.value(mod),
      order = 255,
    })
  end
end

-- data-final-fixes: adds the line to every prototype and marks that later ones are handled too.
function L.apply_all()
  local _, target_types = types()
  for t in pairs(target_types) do
    for name, proto in pairs(data.raw[t] or {}) do
      apply(t, name, proto)
    end
  end
  entity_origin_tooltip_applied = true
end

-- After apply_all, adds the line (again) to prototypes that other mods add or redefine.
-- A line copied in from another prototype is removed and replaced with this prototype's real source.
function L.apply_late(t, name, proto)
  if not entity_origin_tooltip_applied then return end
  local ok, err = pcall(function()
    apply(t, name, proto)

    -- entity or tile created late: remove the line already on items that place it (so it isn't shown twice)
    local entity_types = types()
    if entity_types[t] or t == "tile" then
      for _, it in pairs(C.NON_ENTITY_TYPES) do
        for _, item in pairs(data.raw[it] or {}) do
          local places = item.place_result == name or item.plant_result == name
            or (t == "tile" and type(item.place_as_tile) == "table" and item.place_as_tile.result == name)
          if places then strip(item) end
        end
      end
    end
  end)
  if not ok then log("[entity-origin-tooltip] late apply failed for " .. t .. "/" .. tostring(name) .. ": " .. tostring(err)) end
end

return L
