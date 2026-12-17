# Changelog

Format based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versions follow [SemVer](https://semver.org/).

## [1.8.0] - 2026-12-16

- **Panic level is now a dropdown in Options**: *Panic level that postpones automatic backups*
  (Off, 25%, 50% default, 75%, 100%). It used to be fixed at 50%. "Off" ignores panic only;
  zombies, bleeding, fire and low health still postpone the automatic backup.
- **Fixed: the mod and the script didn't talk on newer game builds** (Flatpak Steam included).
  The mod writes its files to `Zomboid/mod_storage/<mod id>/`, but the script read and wrote
  `Zomboid/Lua/`, so automatic backups never started, F8 showed "script parado" and the
  auto-restore on death never got its request. The script now uses whichever of the two folders
  the mod last wrote to.

## [1.7.0] - 2026-11-12

### Added
- **Backup icon on screen.** A floppy disk, as on the mod cover, split in 5 parts. Each minute of
  the cycle lights one part; when all 5 are lit the automatic backup is taken and the disk turns
  fully coloured and pulses. Click it to back up now; drag it to move it. The first run after each
  update puts it in the centre of the screen; after that it keeps the place you left it.
- **Messages under the icon**: "Backup requested" when you click it, "Backup completed" when a
  backup finishes, and the start message (version and interval) for 7 seconds when the game loads.
- **"What's new" window**, once per version, with an *Open on Workshop* button that opens the
  mod's Steam Workshop page.

### Changed
- **The automatic cycle starts at the first movement of each game session** and counts real time
  from there. It doesn't pause while the character stands still, and it restarts after every backup.
- **Failed automatic backups (Linux script)** are retried every 30 seconds, at most 10 times, and
  then wait for the next cycle. Failures and warnings (such as "the save kept changing") go to the
  log only, not to the screen.
- The start message appears under the icon instead of as a desktop notification.

## [1.6.0] - 2026-11-07

### Changed
- **Load-list entries load straight in.** Loading `<world>-BACKUP-5min` (etc.) no longer asks
  to restore and restarts the game: you just play that moment. Backups taken there (automatic,
  F8, F7) go to the original world's list, and when the game closes the played entry becomes
  the original world (the previous one is kept in `replaced`). Not done if the character died
  in the entry or the original world was played after it. If several entries of one world were
  played, the most recent wins. Restoring a backup removes that world's entries first.
- **Go back offsets in minutes/hours count play time.** The mod counts real seconds played in
  the save (`tempo_jogo` in the backup details); `-5min`, `-10min`, `-1h` (Load list and F9)
  use it, so a short session no longer makes them all land on the previous session's last
  backup (and get merged, leaving only `-5min` and `-1d`). `-1d` stays calendar time. Backups
  without `tempo_jogo` (older than 1.6) use calendar time.
- `pzbackup_estado.txt` line 4: the folder where the character died, so a death inside a
  Load-list entry never removes the (alive) original world.

## [1.5.0] - 2026-11-06

### Added
- **Go back buttons in the F9 window**: *-5 min*, *-10 min*, *-1 h*, *-1 day* select the
  newest backup at least that much older than the world's newest one (the loaded world in
  game, the selected backup's world from the main menu). Greyed out when there's no backup
  that old. Restoring still goes through *Restore* and its confirmation.
- **Quick-restore entries in the game's *Load* list**: `<world>-BACKUP-5min`, `-10min`,
  `-1h`, `-1d` for each world with a backup in the last 7 days. Loading one asks to restore
  that backup into the original world (same flow as F9); nothing played inside an entry is
  kept, and F8 is disabled there. The entries are full copies, refreshed while the game is
  closed, listed for the mod in `Zomboid/Lua/pzbackup_atalhos.txt`, and marked with a
  `.pzbackup_atalho` file — folders without it are never replaced or removed. Backups an
  entry points to are kept by the rotation until the next refresh. Settings: `SHORTCUTS` /
  `$Shortcuts`, `SHORTCUT_DAYS` / `$ShortcutDays`.

### Changed
- `KEEP_HOURLY` / `$KeepHourly` default 24 → 26, so a backup about one day old is still
  around for *-1 day*.

## [1.4.1] - 2026-10-20

### Fixed
- **Console spam on B42.** The character details and the danger check probed B41 method
  names (`getPanic`, `getProfession`, `ProfessionFactory`) inside `pcall`, but Project
  Zomboid logs every Lua error to `console.txt` even when it is caught, so the log filled
  with stack traces every ~2 s.
- Stat percentages (hunger, thirst, tiredness, panic) now use each stat's real range from
  the game instead of guessing whether the value is a 0..1 fraction.

### Changed
- **B42 only.** The mod calls the B42 API directly; the B41 fallbacks and defensive probes
  (stats, profession, mod options, UI, language, timestamps) were removed.

## [1.4.0] - 2026-10-18

### Added
- **Pinned backups.** *Pin* / *Unpin* button in the F9 window (`[PIN]` tag in the list).
  Pinned backups are never removed by the rotation and don't count toward `KEEP` / `$Keep`.
  From a terminal: `pz-backup.sh pin N` / `unpin N` (Windows: `pz-backup.ps1 pin N`).
  Pins are stored in `BackupsSaves/.pinned`.
- **Backup details in the F9 window**, up to 8 color-coded lines for the selected backup:
  character and profession, days survived, zombie kills; in-game date and time; health %,
  bites, scratches and lacerations (red **BITTEN!**); approximate vanilla town, coordinates
  and floor, indoors/outdoors/in a vehicle; hunger, thirst, tiredness and panic; 3 best
  skills, strength, fitness and weight. Every field is read defensively (B41 and B42 API
  names), and a field the game doesn't provide is simply left out. `list` and the terminal
  restore show a summary with health and a *BITTEN* flag.
- **Mod check on restore.** Each backup stores the mod list active when it was taken. The F9
  window says whether it matches the mods active now, and the confirm dialog names the mods
  that are only in the backup or only active now. The terminal restore lists them with `-`/`+`.
- **Safe auto-restore.** When you die, the auto-restore picks the newest backup that is
  **not bitten** and **not taken within the death margin** (default 60 s; option *Margin
  before death*: off, 30 s, 1, 2, 5 min). The log says how many were skipped. The mod now
  writes the time of death (line 3 of `pzbackup_estado.txt`); deaths are kept in
  `BackupsSaves/.deaths`.
- **Automatic backups wait during danger**: zombies chasing or within 8 tiles on the same
  floor, panic ≥ 50%, bleeding, on fire, health < 25%. Retries every `DANGER_RETRY` (20 s)
  and logs when it resumes. The final backup is skipped if the game closed in danger.
  F7/F8 never wait. Option *Postpone automatic backups while in danger* (on).
- **Colored backup list with a legend**: red = bitten, yellow = danger at backup time /
  right before a death / health < 50% / failed verification, green = normal, grey = no
  details. The confirm dialog warns about bitten and right-before-death backups.
- **Notes**: **F7** backs up with a note; **Note** button in F9 names any backup; terminal
  `note N "text"`. Shown in the list and the details (max 60 characters).
- **Save safety**: waits until the save stops changing (`QUIET_SECONDS`, 3 s, up to 30 s)
  before copying; verifies each copy (files and sizes, plus `players.db` `quick_check` on
  Linux) and copies again once if the game wrote in the middle; marks failures.
- **Backup before a game update**: when Steam's build number of Project Zomboid changes,
  every world gets a **pinned** backup before the new version opens it
  (`UPDATE_BACKUP`, origin tag `[ATUALIZACAO]`).
- **Low disk space**: automatic backups pause below `MIN_FREE_MB` (1024) with a warning at
  most every 30 min; F7/F8 still try.
- **Tiered retention**: besides the `KEEP` newest, 1 per hour of the last `KEEP_HOURLY`
  (24) hours and 1 per in-game day of the last `KEEP_GAME_DAYS` (14) game days.
- **Incremental backups**: unchanged files are hard links to the previous backup
  (`rsync --link-dest` on Linux, `CreateHardLink` on Windows/NTFS; full copy otherwise).
  Details show size and MB new.
- Details panel also shows how the backup was made (source, size, MB new), the danger at
  backup time, the distance to a death and the note.
- New mod ↔ script files: `pzbackup_info.txt` (mod → script, `key=value`, refreshed every
  10 in-game minutes and before each F8), `pzbackup_fixar.txt` (mod → script) and
  `pzbackup_detalhes.txt` (script → mod, `name|pinned|key=value|...`). The script passes
  every field through, so future fields only need a mod update. Details are kept in
  `BackupsSaves/.info/`.
- Workshop description rewritten: every feature explained on its own, in both languages.

- **Version everywhere**: options page "PZ Backup X.Y.Z" with a version title; F9 window
  shows `mod X | script Y` (red when they differ); warning on game start when mod and
  script versions differ; `pz-backup.sh version` / `pz-backup.ps1 version`; the script's
  heartbeat (`pzbackup_ativo.txt`) carries its version on line 2; version in the Workshop
  description footer and in `console.txt`.
- `tools/bump-version.sh X.Y.Z` sets the version in all 9 places (mod.info,
  `PZBackup_Version.lua`, both scripts, README, LEIAME, CHANGELOG `[Unreleased]` →
  `[X.Y.Z] - date` + release link); `--check` verifies them. `prepare-workshop.sh` refuses
  to build the upload folder when versions differ.
- `tools/publish.sh`: after downloading the patch and the release zip, does everything up
  to the Workshop "Update" click — applies the patch (or replaces/updates an older delivery
  of the same version), checks versions, pushes commit and tag to Forgejo, creates the
  GitHub release with the zip once the mirror has the tag (`gh`), installs the new
  `pz-backup.sh` locally and builds the Workshop folder. Safe to run again.

### Changed
- The F9 window is larger (720×700) to fit the legend, the details and the *Pin* / *Note* buttons.
- LEIAME: fixed the outdated language line in the feature table.
- Windows: the per-world rotation no longer uses `-Filter`, so world names with `[` `]`
  are matched correctly.

### Compatibility
- `pzbackup_lista.txt` keeps its `name|label` format: a v1.4 script works with a v1.3 mod
  and vice versa (without the new features until both are updated).
- Backups made before v1.4 show *No details*; they restore normally and can be pinned.

## [1.3.0] - 2026-10-18

### Changed
- **Language now follows the game by default.** The *Portugues (pt-BR)* checkbox became a
  **Language** list in *Options → Mods → PZ Backup*: **Automatic (game language)** (default),
  **English** or **Portugues (pt-BR)**. With *Automatic*, a game in Portuguese (`PT`/`PTBR`)
  shows the mod in Portuguese; any other language shows it in English.
- The script still follows the mod (`idioma=pt|en` in `pzbackup_config.txt`, now the resolved
  language); `LANGUAGE` / `$Language` still forces one.
- `console.txt` logs both the mod language and the detected game language.

### Upgrading
- Your old checkbox choice isn't carried over: the list starts on *Automatic*. If you play the
  game in English but want the mod in Portuguese (or the opposite), pick it once in the list.

## [1.2.0] - 2026-10-18

### Changed
- **English is now the main language** of the whole project. Portuguese (pt-BR) became an option:
  *Options → Mods → PZ Backup → Portugues (pt-BR)*. The mod no longer follows the game's language.
- Scripts speak English by default (or Portuguese if the option is ticked); `LANGUAGE`
  forces one or the other. Confirmations accept `y` or `s`.
- English file and folder names: `install.sh`, `install.bat`, `files/`,
  `files/windows/install-windows.ps1`, `workshop/prepare-workshop.sh`,
  `PZBackupRestore.lua`, `PZBackup_Strings.lua`.
- Installers in English. Windows shortcuts: *PZ Backup - Save now* and *PZ Backup - Restore*
  (the old Portuguese ones are removed on reinstall).
- English commands: `game`, `clean` and `choose` (Windows). The old `jogo`, `limpar` and
  `escolher` still work — your Steam launch option doesn't need to change.
- English script settings: `INTERVAL`, `KEEP`, `KEEP_REPLACED`, `REMOVE_DEAD`, `SOUND`,
  `LANGUAGE` (on Windows: `$Interval`, `$Keep`, `$KeepReplaced`, `$RemoveDead`, `$Sound`,
  `$Language`). If you had changed any value, redo it in the new file.
- The `BackupsSaves/substituidos` folder is now `BackupsSaves/replaced`; the old one is
  migrated automatically on the first run.
- Mod messages in `console.txt` are in English (`[PZBackup] loaded ...`).

### Added
- `tools/update-from-zip.sh` (for maintainers): copies a downloaded repository zip into the
  local git repo, shows `git status`, builds the Workshop folder and can reinstall/commit.
- `prepare-workshop.sh` options: `--ascii` (strip accents), `--minimal` (one-line
  description) and `--public`; it also reports the description size and warns when `id=` is missing.

### Fixed
- Workshop upload failing with "error requesting Steam to update the item": the description
  had an emoji and special symbols that the game doesn't pass cleanly to Steam. The Workshop
  text now uses plain ASCII symbols (`-`, `->`); `--ascii` also strips accents if needed.

## [1.1.1] - 2026-10-18

### Fixed
- Game language detection: the mod looked for "PT" anywhere in the text returned by the
  game and could show the F9 window (and everything else) in Portuguese with the game in English.
  It now compares the exact language code (`PT`/`PTBR` = Portuguese, anything else = English).
- The detected language is logged to `console.txt`.

## [1.1.0] - 2026-10-18

### Added
- **Mod in English and Portuguese**: follows the game's language (options, windows, death panel, warnings).
- **"View log" button** in the F9 window and in *Options → Mods*: last 150 lines, newest
  on top, colored by type (backup, restore, failure).
- `pz-backup.sh log` / `pz-backup.ps1 log` command.
- Script messages in PT or EN according to the game's language (`IDIOMA` forces one);
  `[RESTORE]`/`[CLEANUP]` tags in English.
- "How it works" and "Died? Now what?" diagrams (PT and EN) in `docs/img/`.

### Changed
- New cover and icon, colorful and in the game's mood (original art).
- README (EN), LEIAME (PT-BR) and Workshop description rewritten: more detailed and
  less like a fridge manual.

## [1.0.1] - 2026-10-16

### Changed
- **Mod ID is now `PZBackupAHLR`** (was `PZBackupAhlr`). Existing users need to
  re-enable it in their saves (*Load → save → Mods*); mod options go back to defaults.
- Workshop description: Build line updated (tested on 42.21.0) and duplicate Mod ID
  removed — the game adds `Workshop ID` and `Mod ID` by itself.
- Links to the Workshop page in the README and LEIAME.

### Fixed
- `preparar-workshop.sh` (now `prepare-workshop.sh`) also copies `mod.info` to the root of
  the mod folder; without it the Workshop upload failed ("missing a mod.info file").

## [1.0.0] - 2026-10-16

First public release.

### Added
- Automatic backup every 5 minutes while the game is open, plus a final backup on exit.
- Manual backup with the **F8** key (mod) or a system shortcut (`pz-backup.sh save`).
- In-game restore window (**F9** or *Options → Mods*): the game closes, restores and reopens.
- Auto-restore on death: 10 s countdown, restores the world's latest backup and
  reopens the game — just click *Continue*. Can be turned off in the mod options.
- Death protection: no backup is made while the character is dead.
- Removal of the dead character's save when the game closes (moved to `substituidos/`).
  Can be turned off in the mod options.
- Retention: 10 backups per world and 5 replaced saves.
- Log with the source of each action: `[AUTO]`, `[MOD]`, `[MANUAL]`, `[FINAL]`, `[RESTAURO]`, `[LIMPEZA]`.
- Sound alerts (Linux: beeps generated with Python; Windows: system sounds).
- Installers for Linux (native and Flatpak Steam) and Windows 10/11.
- In-game warning, with the repository address, when the script isn't installed.

[1.8.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.8.0
[1.7.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.7.0
[1.6.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.6.0
[1.5.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.5.0
[1.4.1]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.4.1
[1.4.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.4.0
[1.3.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.3.0
[1.2.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.2.0
[1.1.1]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.1.1
[1.1.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.1.0
[1.0.1]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.0.1
[1.0.0]: https://github.com/ahlrodrigues/PZBackup/releases/tag/v1.0.0
