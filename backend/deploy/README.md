# Deploying to an Oracle Cloud "Always Free" VM

Full plan/reasoning: see the plan this was generated from. Quick reference for
what's already prepared here vs. what you still need to do by hand.

## Already done in this repo
- `backend/docker-compose.yml`: internal ports (5432, 6379, 8000, 3000) now bind to
  `127.0.0.1` only, not `0.0.0.0` — so they're unreachable from the internet even if
  the cloud firewall is ever misconfigured. Local dev is unaffected (`localhost`/
  `10.0.2.2` from the Android emulator both resolve to the host's loopback).
- Fixed the `app` healthcheck, which had two bugs: it hit the nonexistent `/health`
  route (the app has no route there — only `/api/v1/webhooks/health`, since
  `main.ts` sets a global `api/v1` prefix), and it used `http://localhost:3000`,
  which BusyBox `wget` resolves to `::1` (IPv6) first per the container's
  `/etc/hosts` — but Node only listens on `0.0.0.0` (IPv4-only), so it failed before
  ever falling back to IPv4. Now uses `http://127.0.0.1:3000/api/v1/webhooks/health`.
  Verified: `pos_app` now reports `healthy` instead of `unhealthy` in `docker ps`.
- `Caddyfile` — reverse proxy + automatic HTTPS config. Copy to the VM as
  `/etc/caddy/Caddyfile` (edit the domain first).
- `backup.sh` — daily Postgres dump + 14-day local retention. Copy to the VM as
  `/opt/pos-backups/backup.sh` and cron it.

## Still manual (can't be done from here)
1. Create the Oracle Cloud account + Ampere A1 VM (4 OCPU / 24GB, Ubuntu 22.04
   Arm64, reserved public IP). Watch for "out of host capacity" — retry across
   availability domains, or provision smaller and resize up later.
2. Oracle VCN Security List: open only 22 (SSH), 80, 443. Do not open
   3000/8000/5432/6379.
3. On the VM: fix the known Oracle-Ubuntu iptables default-drop quirk for 80/443
   (`iptables -L INPUT -n --line-numbers`, insert ACCEPT rules before the trailing
   DROP, then `netfilter-persistent save`).
4. Install Docker Engine + Compose v2 plugin (official Docker apt repo — multi-arch,
   works unmodified on Arm64).
5. Install Caddy (official Caddy apt repo), drop in `Caddyfile` with your real
   domain, point its DNS A record at the VM's public IP, `sudo systemctl enable
   --now caddy`.
6. Copy this repo's `backend/` to the VM, create a real `.env` from `.env.example`
   (strong `JWT_SECRET`, real webhook secrets), `docker compose up -d`.
7. `sudo cp backup.sh /opt/pos-backups/backup.sh && chmod +x` it, cron it daily,
   and periodically copy the dumps off-VM (Oracle Object Storage's separate 10GB
   free tier, or scp) — local backups alone don't survive VM loss.
8. `sudo systemctl enable docker` so the daemon (and therefore all
   `restart: unless-stopped` containers) comes back after a VM reboot.
9. In the Flutter app's "Connect to Backend" dialog, enter `https://pos.yourdomain.com`
   instead of the dev default — no code change needed, the stored URL drives both
   the HTTP client and the WebSocket client.
10. Update the webhook callback URLs registered in Talabat's/Noon's partner
    dashboards to the new public HTTPS URLs.

## Verification checklist once deployed
- `docker compose ps` — all 4 containers healthy (including `app`, now that its
  healthcheck path is fixed).
- `curl https://pos.yourdomain.com/api/v1/webhooks/health` — `{"status":"ok",...}`
  over valid TLS.
- Re-run a signed webhook test (HMAC over the raw body) against the public URL —
  confirms the proxy didn't alter the request body.
- Connect the Flutter app to the new URL, fire a webhook, confirm the order
  banner/sound still fires over the public WebSocket path.
- `sudo reboot` once, confirm `docker compose ps` comes back healthy on its own.
