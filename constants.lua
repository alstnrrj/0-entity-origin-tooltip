-- Values shared by the data and control stages
local C = {}

-- Color of the source mod name (blue). Change only this value to recolor it.
C.COLOR = "#6ec3f5"

-- Label in front of the line. Left empty (""), only the mod name is shown.
C.NAME = ""

-- How the mod name is shown:
--   1) the translation the game or the mod provides (mod-name.<mod>), e.g. Krastorio 2
--   2) otherwise the internal name as it is
function C.value(mod)
  return {
    "", "[color=" .. C.COLOR .. "]",
    {"?", {"mod-name." .. mod}, mod},
    "[/color]",
  }
end

-- Prototype types that are not entities and get a source line in their tooltip.
-- Entities (buildings, enemies, trees, ...) are added automatically: every type in defines.prototypes.entity.
C.NON_ENTITY_TYPES = {
  -- items
  "item", "ammo", "capsule", "gun", "module", "armor", "tool", "repair-tool",
  "rail-planner", "item-with-entity-data", "item-with-inventory",
  "item-with-label", "item-with-tags", "space-platform-starter-pack",
  "spidertron-remote", "blueprint", "blueprint-book",
  "deconstruction-item", "upgrade-item", "copy-paste-tool", "selection-tool",
  -- fluids, recipes, tiles, virtual signals, decoratives
  "fluid", "recipe", "tile", "virtual-signal", "optimized-decorative",
  -- space: asteroid chunks, planets, space locations, space connections
  "asteroid-chunk", "planet", "space-location", "space-connection",
  -- technologies (added at the end of the description)
  "technology",
}

-- Entity types that get no line. Ghosts and items on the ground only hold something else, so a
-- fixed line would show base on every one of them (a ghost shows the line of what is inside it).
-- Effect-only entities (fire, stickers, explosions, projectiles, ...) are left out too: they are drawn
-- inside the "effect" part of a weapon's or enemy's tooltip, so the line would appear there once more.
C.SKIP_ENTITY_TYPES = {
  ["entity-ghost"] = true, ["tile-ghost"] = true,
  ["item-entity"] = true, ["item-request-proxy"] = true,
  ["deconstructible-tile-proxy"] = true,
  -- effect-only
  ["fire"] = true, ["sticker"] = true, ["stream"] = true, ["beam"] = true,
  ["explosion"] = true, ["projectile"] = true, ["artillery-projectile"] = true,
  ["smoke-with-trigger"] = true, ["particle-source"] = true, ["artillery-flare"] = true,
  ["highlight-box"] = true, ["speech-bubble"] = true, ["arrow"] = true,
}

return C
