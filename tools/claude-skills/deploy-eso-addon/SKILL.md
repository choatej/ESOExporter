---
name: deploy-eso-addon
description: Deploy an Elder Scrolls Online add-on to the game's AddOns folder, first backing up whatever it replaces to a folder outside the ESO directories. Use when asked to install, deploy, copy, push or update an ESO add-on in the game, or to back up an installed add-on before changing it.
---

# Deploy an ESO add-on (with backup)

<!-- Source of truth: tools/claude-skills/deploy-eso-addon in the ESOExporter repository.
     `tools/dev-setup.sh --install` offers to copy it to ~/.claude/skills; edit it there. -->

Wraps `scripts/deploy.sh`. Never copy over an installed add-on by hand; always go through the script so a backup exists.

## Backup layout (outside the ESO folders)

```text
~/eso-addon-backups/
  <AddonName>/
    original/            # first time the add-on was replaced
    20261108-224701/     # every later replacement (timestamp)
```

- No existing install -> nothing to back up (fresh install).
- First replacement -> `original/`. Later ones -> `YYYYmmdd-HHMMSS/`.
- The script refuses a backup root inside the ESO directory.

## Defaults

- AddOns folder: found automatically for the live client (`$ESO_LIVE_DIR/AddOns`, then
  `Documents` or `OneDrive/Documents` under `/mnt/c/Users/*` on WSL, `~/Documents` on macOS, the
  Steam Proton prefix on Linux). Override with `--addons-dir` or `ESO_ADDONS_DIR`; pass
  `.../pts/AddOns` for the PTS client.
- Backup root: `~/eso-addon-backups` (override with `--backup-root` or `ESO_BACKUP_ROOT`).

## Usage

Script path: `~/.claude/skills/deploy-eso-addon/scripts/deploy.sh`

1. **Preview first** when unsure: add `--dry-run`.
2. **Source dir is the add-on root**: the folder that directly contains `<AddonName>.txt`. The script checks for it.

   ```sh
   deploy.sh <AddonName> <source-dir>
   ```

   It backs up, then mirrors the source into `AddOns/<AddonName>` (files removed from the source are removed from the install).
3. **Projects with their own install command** (ESOExporter's `task deploy`, CharacterMarkdown's `task install:live`, which copies only a whitelist of files): back up first, then run the project's command.

   ```sh
   deploy.sh CharacterMarkdown --backup-only
   task install:live ESO_LIVE_ADDONS="<AddOns folder>"
   ```

4. Report the backup path to the user and tell them to type `/reloadui` in game. Only the user can run in-game steps.

## Rules

- Do not use symlinks for installs: the Windows game cannot follow Linux symlinks.
- Never delete or edit anything under the backup root.
- Do not touch `SavedVariables/`; it holds the user's data and is not part of a deploy.
- Do not commit machine-specific paths into a project; pass them as arguments or env vars.
