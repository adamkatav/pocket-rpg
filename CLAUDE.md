# pocket-rpg

A small turn-based RPG for Adam's phone, built with **Godot 4.7** (GDScript) and played as a **PWA** from GitHub Pages (decision 0003; every push to `main` deploys). Adam decides direction and content; Claude proposes options with trade-offs, writes the code and docs, and tests.

## Start here
- `docs/goals.md` (goals and limits), `docs/plan.md` (planning steps), `docs/decisions/` (one record per technology decision), `docs/art-plan.md` (AI asset pipeline).
- Open work: GitHub issues of this repo.

## Rules
- Original game: own world, story, characters and art. Never copy characters, story, art, levels or names of existing games (e.g. Sinjid). Do not use existing game, artist or franchise names in image prompts.
- Phone first, **portrait first** (360x640 base, scales to any phone); landscape later. Touch only: every action is a tap; drags never trigger purchases or choices.
- No audio for now.
- Never print or commit secrets (API keys for image tools live in Bitwarden; read them by name).
- No changes to Cloudflare, DNS, Access or other outside services without Adam's explicit yes for that exact change.
- Each technology decision gets a record in `docs/decisions/NNNN-title.md` (need, trade-offs, why alternatives lost).

## Commands
| What | Command |
|---|---|
| Tests (headless) | `tools/test.sh` |
| Lint and format check | `tools/lint.sh` (`gdformat <file>` fixes formatting) |
| Web/PWA export | `tools/export-web.sh` -> `build/web/` |
| Phone screenshot of the web build | `node tools/phone-shot.mjs build/phone.png` (Pixel 7 portrait; prints the browser console) |
| Run the game window | `godot --path .` |

Tools: `godot` (4.7.2, in `~/.local/bin`), export templates in `~/.local/share/godot/export_templates/4.7.2.stable/`, `gdformat`/`gdlint` (gdtoolkit 4), Playwright in `tools/node_modules`.

## Conventions
- GDScript with static types; tests in `tests/test_*.gd` (methods `test_*`, use `runner.check(ok, message)`).
- Game data (stats, items, skills, prices) as data files, not hard-coded, so balancing needs no code changes.
- Pixel art: nearest filter, pixel snapping on (project settings). Asset sources (prompts, seeds, palette) are kept in `assets/source/`.
