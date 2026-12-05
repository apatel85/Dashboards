# AGENTLOG — Dashboards (repo root)

## 2026-11-24 — v1.0.0 — Shared PIN gate rolled out to static apps
- **Request:** Ankit asked for a password gate on every hosted app: PIN for the apps, portfolio stays open.
- **Change:** Added shared `gate.js` at the repo root (served at /Dashboards/gate.js) and injected `<script src="/Dashboards/gate.js"></script>` into the `<head>` of 36 entry pages. The gate prompts for a 6-digit PIN, compares its SHA-256 hash (no plaintext PIN anywhere in the repo), and unlocks for the tab session via sessionStorage — one entry unlocks all apps on apatel85.github.io.
- **Excluded:** SelectedWork (portfolio, stays open per Ankit's pick); TradeDesk, PLDashboard, CricMaxConnect, WagWise (already gated by Supabase Auth).
- **Notes:** The PIN is a curtain, not a lock — a 6-digit hash is brute-forceable and the gate is client-side only. It keeps casual visitors out; it does not protect sensitive data.
- **Verification:** Live curl checks run after push — see main-chat report Nov 24, 2026.

## 2026-12-05 — Shared PIN changed (temporary)
- **Request:** Ankit asked to change the shared PIN for now (Dec 5).
- **Change:** `gate.js` PIN_HASH updated to the SHA-256 of the new PIN (no plaintext PIN anywhere in the repo). All 36 gated pages now unlock with the new PIN; session behavior unchanged (one entry per tab unlocks all gated apps).
- **Notes:** Temporary, deliberately weak PIN — Ankit will change it via the admin portal (in build). The PIN remains a curtain, not a lock.
- **Verification:** Live checks run after push — see main-chat report Dec 5, 2026.

## 2026-12-05 — Restored PIN gate tags on SavedReels + WeeklyStatDashboard
- **Found:** During the PinAdmin enumeration (Dec 5), both pages were found with no gate.js tag — lost in rebuilds (WeeklyStatDashboard Dec 2, SavedReels Dec 5), so both were ungated on live.
- **Change:** Re-inserted `<script src="/Dashboards/gate.js"></script>` as the first line in `<head>` of SavedReels/index.html and WeeklyStatDashboard/index.html (same placement as every other gated page). No other content touched.
- **Verification:** Live checks run after push — see main-chat report Dec 5, 2026.

## 2026-12-05 — PIN gate temporarily disabled (~1 hour)
- **Request:** Ankit asked to disable the PIN for ~1 hour (Dec 5 ~12:01 ET), then reactivate.
- **Change:** `gate.js` replaced with a no-op stub (no prompt, pages load normally). No other file touched; the PIN itself is unchanged and the previous gate.js will be restored by a scheduled job at ~13:02 ET.
- **Notes:** GitHub Pages may serve the cached real gate.js for up to ~10 minutes after this push.
- **Verification:** Live checks run after push — see main-chat report Dec 5, 2026.

## 2026-12-05 — PIN gate re-enabled after 1-hour disable

The temporary gate.js stub (commit ea4f6ca, ~12:01 ET) was replaced with the previous gate.js (commit e5e9867). The PIN itself never changed.
