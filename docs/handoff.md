# Handoff

Updated 2026-11-28.

## State
- Playable from start to end with placeholder art: title, story, shrine hub, gate (5 areas x 6 stages), side-view fights, Ren (stats, gear, skill tree), merchant, lantern spirit.
- Balance: `godot --headless --path . -s tools/simulate.gd -- 5`; the bot finishes in ~56 fights.
- Tested in a Pixel 7 browser with `tools/play.mjs` (taps by game coordinates).
- Web: the Back gesture closes menus instead of leaving the app; new builds show "New version ready - tap to reload" (not during fights). The build number is on the title screen.

## Next
1. **Deploy** (decision 0003): every push to `main` publishes to https://adamkatav.github.io/pocket-rpg/ through `.github/workflows/pages.yml`. Check the run with `gh run list`.
2. Playtest feedback from Adam; balance from real play.
3. Art pass with Gemini (docs/art-plan.md) when the game is final.
