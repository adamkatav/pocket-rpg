# Art plan: AI-generated assets

Status: proposal. Order (Adam, 2026-11-28): **theme and design patterns first** (`pillars.md`), then assets.
First tool (Adam, 2026-11-28): **Gemini** image generation. Pixel-art specialists below are the fallback if Gemini cannot keep the style or the animation frames consistent.

## Goal
All art for a dark, ninja-like world, made with AI tools in one consistent pixel-art style, for a portrait phone screen. Budget: a few dollars.

## The hard parts (what the plan is built around)
1. **One style** across characters, enemies, backgrounds and UI.
2. **Animations** (idle, attack, hurt, defeat) that stay the same character from frame to frame.
3. **Clean pixel art**: exact grid, limited palette, transparent backgrounds.

## Tools (facts as listed by the vendors or reviews; to be checked in a pilot)
| Tool | What it does | Cost (as listed) |
|---|---|---|
| PixelLab | Pixel-art specialist: characters, 4/8-direction rotations, skeleton-based animation, tilesets; REST API with Python/JS SDKs | Free trial; from about $12/month; API priced per request |
| Retro Diffusion | Pixel-art models; animation endpoint returns sprite sheets (4-16 frames); also via Replicate and Scenario; has an MCP server | Credits per generation |
| General image models (e.g. Gemini or OpenAI image models) | Concept art, backgrounds, UI mock-ups; not pixel-exact, need post-processing | Per image, cents |

## Pipeline
1. **Style bible** (`assets/source/style.md`): fixed palette (for example 32 dark colours), sprite sizes, outline rule, light direction, a few approved reference images.
2. **Pilot** (a few dollars): with Gemini first: one hero with idle/attack/hurt, one enemy, one background, one UI panel. Adam picks the tool by looking at the results on his phone.
3. **Post-processing script** (Python, in the repo): remove background, snap to the palette, nearest-neighbour resize to the grid, trim/pad, pack sprite sheets, write Godot import settings. The same input always gives the same output.
4. **Asset list** from the content plan; batch generation by script; prompts and seeds saved in `assets/source/prompts.yaml` so every asset can be regenerated.
5. **Review page**: a static contact sheet that Adam opens on the phone to approve or reject; rejected items get regenerated.

## Rules
- Original designs only; no names of existing games, characters or artists in prompts.
- API keys: Adam creates the accounts and stores the keys in Bitwarden; scripts read them by name and never print them.
- Keep the licence terms of the chosen tool in `assets/source/LICENSES.md`.

## Decisions for Adam
1. World: a walkable top-down map, or a hub of illustrated screens (fewer and simpler assets)?
2. Fight view: side view (characters facing each other) or front view (enemies only, like classic Japanese RPGs)?
3. ~~Pilot tool~~: decided, Gemini first.
