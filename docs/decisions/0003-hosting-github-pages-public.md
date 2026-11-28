# 0003: Hosting on GitHub Pages, public repository

Status: accepted (Adam, 2026-11-28). Supersedes 0002.

## Need
Adam plays the game on his phone as an installable PWA. A new version must go out by a push to this repository only (CI/CD), with no work on the homelab or on Cloudflare.

## Decision
- The repository is public.
- GitHub Actions (`.github/workflows/pages.yml`) runs the lint, the tests and the web export on each push to `main`, and publishes `build/web` to GitHub Pages: https://adamkatav.github.io/pocket-rpg/.
- The CI uses the official Godot web template (the SHA-512 is checked).

## Trade-offs
- Gives: free hosting with HTTPS, no per-file limit that the game reaches (100 MB on Pages), no credential to keep, deploys in about two minutes, no server.
- Costs:
  - Everybody can play the game and read the code. There is no login.
  - The repository has no license file, so the code is not open source; others may read it but not reuse it.
  - GitHub Pages caches files for 10 minutes and the headers cannot be set, so a new version can reach the phone up to about 10 minutes late (the in-game "New version ready" notice handles the rest).
  - The official template makes a 38 MB `godot.wasm` (about 10 MB to download compressed).

## Alternatives and why they lost
- Cloudflare Pages behind Access (0002): Pages refuses files over 25 MiB, and the engine is 30.6 MB even with a stripped custom template.
- Cloudflare R2 behind Access: private, but needs a new bucket, an Access app and an R2 token. Adam preferred no setup.
- Self-hosting on the homelab: it is outside this project's scope, and the homelab must be up.
- The custom template in CI: building it takes a long time. `tools/build-web-template.sh` stays for local use.
- The laptop runner (homelab decisions 0094, 0095) for CI: those runners are for private repositories only. On a public repository, a pull request can bring its own workflow and run it on the laptop. GitHub's runners are free for public repositories and need about a minute per release (Adam chose this, 2026-11-28).
