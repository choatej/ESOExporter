/**
 * Remove what identifies the player from a normalized export. It follows exporters/python's
 * `redact.py`.
 *
 * An export holds character names, character ids, the server name and the nicknames the player gave
 * collectibles; no account name, and item links carry no maker's name. Names become "Character 1",
 * "Character 2" and so on, ids become "1", "2" (digits, so the result still validates);
 * `meta.server` and the nicknames are left out.
 */

import type { Export } from "./generated/models.ts";

/** A redacted copy of `data`. Characters are numbered in the order of their real ids. */
export function redact(data: Export): Export {
  const result = structuredClone(data);
  delete result.meta.server;
  for (const entry of Object.values(result.account?.topics ?? {})) {
    const { collectibles } = (entry as { data: { collectibles?: unknown } }).data;
    if (!Array.isArray(collectibles)) continue;
    for (const collectible of collectibles) delete (collectible as { nickname?: string }).nickname;
  }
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
