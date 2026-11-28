# 0001: Godot 4 as the engine

Status: accepted (Adam, 2026-11-28)

## Need
An engine for a small turn-based phone RPG, delivered as a PWA from a static site behind Cloudflare Access, with art made by AI tools.

## Decision
Godot 4.7 (standard build, GDScript), web export as a single-threaded PWA, Compatibility renderer.

## Trade-offs
- Gives: a full editor and scene system, built-in UI, animation and tween tools, a PWA option in the web export, free and open source; runs on Adam's Fedora machine; Claude can work headless (tests, export) from the command line.
- Costs: the web export is larger than a JavaScript engine and starts slower on phones. Measured on the empty project (2026-11-28): 39 MB on disk, almost all `index.wasm` (38 MB); about 9.7 MB with gzip -9 (Cloudflare compresses on the way; brotli not measured). The service worker caches it after the first load. Single-threaded export avoids special server headers (no COOP/COEP) but uses one CPU thread. Scenes are text files, but some editing is easier in the editor GUI.

## Alternatives and why they lost
- Phaser (TypeScript): lighter web build, but Adam chose Godot.
- RPG Maker MZ: built-in RPG systems and assets, but no Linux editor, landscape default, and asset licences tied to the engine.
- Unity: heavy WebGL on phones; we already know its web and layout pain points from the Android port.
