# 0002: Hosting on Cloudflare Pages behind Zero Trust Access

Status: accepted (Adam, 2026-11-28); not yet set up (waits for the Cloudflare connector)

## Need
Adam plays the game on his phone as an installable PWA. Only he may reach it (the game is private).

## Decision
- Cloudflare Pages project serving `build/web` at **hollow.adamkatav.com**.
- A new Access application for that hostname, policy **"Owner only"** (same as the homelab apps: one-time PIN, session 720 h).
- The project's `*.pages.dev` addresses (production and previews) are also behind Access, so no address is public.
- Deploys use the claude.ai Cloudflare connector (Adam's choice); Adam authorizes it in claude.ai settings.

## Trade-offs
- Gives: free static hosting with compression and HTTPS, the same login as Adam's other apps, no server to run.
- Costs: the PWA must handle Access: the manifest link has `crossorigin="use-credentials"` (tools/export-web.sh); when the Access session expires, the app shows the Access login page. Updates reach the phone one launch late (the service worker serves the cached build first, then fetches the new one).

## Alternatives and why they lost
- Serving from the laptop over Tailscale: Adam does not want services on his machines for this.
- GitHub Pages: public (private Pages needs a paid plan).
