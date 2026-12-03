# Source Mod Tooltip Simplification

A Factorio 2.1 mod that shows **only the mod that originally created** an object in its tooltip, instead of the full list of every mod that changed it.

![Before: a long list of mods in the tooltip. After: one line with the source mod.](thumbnail.png)

- Mod portal: https://mods.factorio.com/mod/0-entity-origin-tooltip
- Internal name: `0-entity-origin-tooltip`

## What it covers

- Every entity: buildings, vehicles, rails, enemies, trees, rocks, resources, the character, corpses and more
- Items, fluids, recipes, tiles, virtual signals and decoratives
- Planets, space locations, space connections and asteroid chunks
- Technologies (the line is added at the end of the description)

The mod name is shown in blue, using the mod's own localized name when it has one.

## Required setting

Turn off **Settings → Interface → Show mod owners in tooltip**. Otherwise the game's own mod list and this line both appear.

## Removing the mod

The line is added to prototypes, not saved on entities, so you can disable or remove the mod at any time.

Saves from 1.1.0 or older had a line saved on each entity. When you load such a save with 1.2.0, those lines are removed once.

## How it works

1. **Recording the source** (`data.lua`): the mod has no dependencies and its name starts with `0-`, so it loads first, right after `core`. It wraps `data:extend` and watches `data.raw`. When a prototype is registered for the first time, it records which mod's file made that call. Everything that exists before this point is counted as `base`.
2. **Adding the line** (`data-final-fixes.lua` → `lines.lua`): each prototype gets one `custom_tooltip_fields` entry with its source. Technologies get the line at the end of `localised_description` instead.
   - Items that place an entity, tile or plant get no line of their own. Their tooltip already shows the entity's line.
   - Ghosts, items on the ground and effect-only entities (fire, stickers, explosions, projectiles and similar) get no line. Ghosts and ground items show the line of what is inside them.
3. **Later changes**: after this mod's `data-final-fixes`, the watch in `data.lua` keeps running. When another mod adds or redefines a prototype with `data:extend`, the line is added again with the right source. A line copied in from another prototype is removed first.

### Known limits

- If a mod that loads later changes `custom_tooltip_fields` or a technology's `localised_description` directly, without `data:extend`, that line can be lost.
- Factorio gives the mod no way to know who created a prototype, so the source comes from the call stack. A library that registers prototypes on behalf of another mod is counted as that other mod. That is the intended result.

## License

MIT. See [LICENSE](LICENSE).
