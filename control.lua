-- All source lines are fixed tooltip fields added in data-final-fixes (nothing is saved in the save).
-- At runtime the mod only removes, once, the lines that older versions saved on each entity.
-- Turn off the game's "Show mod owners in tooltip" setting.

local MOD_NAME = "0-entity-origin-tooltip"

-- Tooltip field id used by older versions
local FIELD_ID = 947310

-- Saved lines are removed when updating from a version below this one
local CLEAR_BEFORE = "1.2.0"

-- Compares version strings such as "1.1.3": true when a < b
local function version_less(a, b)
  local pa, pb = {}, {}
  for n in a:gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
  for n in b:gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
  for i = 1, math.max(#pa, #pb) do
    local x, y = pa[i] or 0, pb[i] or 0
    if x ~= y then return x < y end
  end
  return false
end

local function clear_all()
  local count = 0
  for _, surface in pairs(game.surfaces) do
    for _, entity in pairs(surface.find_entities_filtered{}) do
      local ok, had = pcall(function()
        if entity.valid and entity.get_tooltip_field(FIELD_ID) then
          entity.clear_tooltip_field(FIELD_ID)
          return true
        end
        return false
      end)
      if ok and had then count = count + 1 end
    end
  end
  log("[entity-origin-tooltip] removed " .. count .. " saved source lines from an older version")
end

script.on_configuration_changed(function(data)
  local change = data.mod_changes and data.mod_changes[MOD_NAME]
  if change and change.old_version and version_less(change.old_version, CLEAR_BEFORE) then
    clear_all()
  end
end)
