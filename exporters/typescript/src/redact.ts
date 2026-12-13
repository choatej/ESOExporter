/**
 * Remove what identifies the player from a normalized export. It follows exporters/python's
 * `redact.py`.
 *
 * An export holds character names, character ids, the server name, guild names and ids, and the
 * nicknames the player gave collectibles, houses and companions; no account name, and item links
 * carry no maker's name. Characters become "Character 1", "Character 2" and so on with ids "1",
 * "2" (digits, so the result still validates), guilds become "Guild 1" and so on the same way, and
 * `meta.server` and the nicknames are left out.
 */

import type { Export } from "./generated/models.ts";

// The lists whose records can carry a nickname.
const NICKNAMED = ["collectibles", "houses", "companions"] as const;

type Named = { nickname?: string; name?: string; id?: number };

/** Drop nicknames, and number the guilds in place of their names and ids. */
function redactAccount(data: Export): void {
  for (const entry of Object.values(data.account?.topics ?? {})) {
    const topic = (entry as { data: Partial<Record<string, unknown>> }).data;
    const records = (key: string) => {
      const value = topic[key];
      return Array.isArray(value) ? (value as Named[]) : [];
    };
    for (const key of NICKNAMED) for (const record of records(key)) delete record.nickname;
    records("guilds").forEach((guild, index) => {
      guild.name = `Guild ${index + 1}`;
      guild.id = index + 1;
    });
  }
}

/** A redacted copy of `data`. Characters are numbered in the order of their real ids. */
export function redact(data: Export): Export {
  const result = structuredClone(data);
  delete result.meta.server;
  redactAccount(result);
  const characters = result.characters;
  if (characters) {
    const ids = Object.keys(characters).sort((a, b) => (BigInt(a) < BigInt(b) ? -1 : 1));
    result.characters = Object.fromEntries(
      ids.map((id, index) => [
        String(index + 1),
        { ...characters[id]!, name: `Character ${index + 1}` },
      ]),
    );
  }
  return result;
}
