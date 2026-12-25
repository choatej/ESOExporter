<!-- GENERATED from schema/v1/tree.json by tools/scripts/gen_topics_doc.py. Do not edit. -->

# Topics

Every group and topic ESOExporter can save, with the id to type after `/eox save`. The
[user guide](USER_GUIDE.md#save-your-data) explains saving.

- `/eox save character.stats.offense` saves one topic.
- `/eox save character.stats` saves a group: everything under it.
- `/eox save character.stats account.currency` saves several.

Naming an id saves it whether or not it is switched on, and removes nothing. A later bare
`/eox save` removes what is switched off, including anything you saved by name.

In the table:

- **Settings label** is the name on the settings screen. A group is a submenu there, with its own
  *Include* checkbox.
- **Default** says whether a topic is switched on when you have changed nothing.
- **Large** topics can add megabytes to the saved file.

## Account

Shared by all the characters of the game account.

| Id | Settings label | Kind | Default | Large | Notes |
|---|---|---|---|---|---|
| `account` | Account | Group |  |  |  |
| `account.currency` | Currencies | Topic | On |  |  |
| `account.inventory` | Account storage | Group |  |  |  |
| `account.inventory.bank` | Bank | Topic | Off | Yes |  |
| `account.inventory.house_storage` | House storage | Topic | Off | Yes | Saved by itself when you are in a house you own. |
| `account.inventory.furnishing_vault` | Furnishing vault | Topic | Off | Yes | Saved by itself when you are in a house you own. |
| `account.inventory.craft_bag` | Craft bag | Topic | Off | Yes |  |
| `account.achievements` | Achievements | Topic | Off | Yes |  |
| `account.collectibles` | Collectibles | Topic | Off | Yes |  |
| `account.guilds` | Guild memberships | Topic | On |  |  |
| `account.housing` | Houses | Topic | On |  |  |
| `account.companions` | Companions unlocked | Topic | On |  |  |

## Character

Saved for the character you are playing.

| Id | Settings label | Kind | Default | Large | Notes |
|---|---|---|---|---|---|
| `character` | Character | Group |  |  |  |
| `character.identity` | Identity | Topic | On |  | Race, class, level, alliance and gender. |
| `character.stats` | Stats | Group |  |  |  |
| `character.stats.resources` | Health, magicka and stamina, with attribute points | Topic | On |  |  |
| `character.stats.offense` | Offensive stats | Topic | On |  |  |
| `character.stats.defense` | Defensive stats | Topic | On |  |  |
| `character.stats.advanced` | Advanced stats | Topic | On |  |  |
| `character.equipment` | Equipment | Group |  |  |  |
| `character.equipment.worn` | Worn gear | Topic | On |  |  |
| `character.equipment.quickslots` | Quickslots | Topic | On |  |  |
| `character.effects` | Active effects | Topic | On |  | Buffs and debuffs active at save time: mundus, food, curses. |
| `character.wheels` | Wheels | Group |  |  |  |
| `character.wheels.ally` | Ally wheel | Topic | On |  |  |
| `character.wheels.memento` | Memento wheel | Topic | On |  |  |
| `character.wheels.emote` | Emote wheel | Topic | On |  |  |
| `character.wheels.tool` | Tool wheel | Topic | On |  |  |
| `character.skills` | Skills | Group |  |  |  |
| `character.skills.lines` | Skill lines | Topic | On |  |  |
| `character.skills.bars` | Skill bars | Topic | On |  |  |
| `character.champion_points` | Champion points | Group |  |  |  |
| `character.champion_points.assigned` | Assigned points | Topic | On |  |  |
| `character.champion_points.slotted` | Slotted stars | Topic | On |  |  |
| `character.currency` | Carried currencies | Topic | On |  |  |
| `character.titles` | Titles | Topic | On |  |  |
| `character.antiquities` | Antiquities | Topic | Off | Yes |  |
| `character.crafting` | Crafting knowledge | Group |  |  |  |
| `character.crafting.recipes` | Recipes | Topic | Off | Yes |  |
| `character.crafting.research` | Trait research | Topic | On |  |  |
| `character.crafting.motifs` | Motifs and lore library | Topic | Off | Yes |  |
| `character.progression` | Experience and enlightenment | Topic | On |  |  |
| `character.quests` | Quests | Group |  |  |  |
| `character.quests.journal` | Quest journal | Topic | On |  |  |
| `character.quests.completed` | Completed quests | Topic | Off | Yes |  |
| `character.pvp` | Alliance War rank and campaign | Topic | On |  |  |
| `character.companion` | Summoned companion | Topic | On |  |  |
| `character.inventory` | Character inventory | Group |  |  |  |
| `character.inventory.backpack` | Backpack | Topic | Off | Yes |  |
