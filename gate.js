/* Dashboards shared PIN gate — v2 (Supabase-backed).
 *
 * Client-side curtain, not a lock. It keeps casual visitors out of the
 * static apps. The PIN is stored only as a SHA-256 hash; a 6-digit PIN
 * hash is brute-forceable, so this must never guard sensitive data.
 * Apps with real user data use Supabase Auth instead (TradeDesk,
 * PLDashboard, CricMaxConnect, WagWise).
 *
 * How v2 works:
 *   * On load it reads the `pin_config` table from Supabase
 *     (public read, anon key — the key is public by design, RLS is the
 *     boundary). One row per app slug, plus a 'global' row.
 *   * The app slug is the first path segment after /Dashboards/
 *     (e.g. /Dashboards/DealFinder/index.html -> "DealFinder";
 *     /Dashboards/ or /Dashboards/index.html -> "home").
 *   * Effective PIN = the app's own row if present, else the 'global'
 *     row, else the baked-in FALLBACK_HASH below.
 *   * Disable-all switch: the `pin_control` table (one row, id = 1)
 *     can turn the PIN off for every app at once — either until a
 *     time (then it comes back on by itself) or forever (until
 *     re-enabled in the portal). While disabled, pages load with no
 *     prompt and no PIN check. If the control row cannot be read,
 *     the gate stays ON (fail closed).
 *   * On ANY fetch failure (table missing, network down, non-200,
 *     timeout after 3s) it falls back to FALLBACK_HASH, so the apps
 *     never lock out because Supabase is unreachable.
 *   * Session unlock: the SHA-256 of the entered PIN is kept in
 *     sessionStorage. One entry per tab unlocks every app sharing
 *     that PIN. Changing a PIN in the PinAdmin portal re-locks tabs
 *     that unlocked with the old PIN.
 *   * Legacy v1 tabs stored the literal 'unlocked' flag; that flag is
 *     honoured only while the effective PIN is still the fallback
 *     hash (the only PIN that existed under v1).
 *
 * PINs are managed in the PinAdmin portal (Google sign-in, admin only):
 * https://apatel85.github.io/Dashboards/PinAdmin/
 */
(function () {
  'use strict';
  if (window.__dashboardsGateLoaded) return;
  window.__dashboardsGateLoaded = true;

  var SUPABASE_URL = 'https://iknfvddnevudpjtyxkbh.supabase.co';
  var SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlrbmZ2ZGRuZXZ1ZHBqdHl4a2JoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczMzMwNzQsImV4cCI6MjA5MjkwOTA3NH0.Ry5ggZ5kH9lfGFpv5zfkJoZeITvneukMRV7H0yUMtwE';
  /* Baked-in fallback = the CURRENT gate.js hash from main (Dec 5, 2026).
   * Used whenever Supabase cannot be reached, and whenever no row
   * exists for this app or for 'global'. */
  var FALLBACK_HASH = '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92';
  var FETCH_TIMEOUT_MS = 3000;

  var KEY_HASH = 'dashboards-gate-hash'; /* v2: SHA-256 hex of the entered PIN */
  var KEY_LEGACY = 'dashboards-gate';    /* v1: literal 'unlocked' flag */

  /* Hide page content immediately so nothing flashes before the prompt. */
  var hideStyle = document.createElement('style');
  hideStyle.id = 'dashboards-gate-hide';
  hideStyle.textContent = 'body{visibility:hidden !important}';
  (document.head || document.documentElement).appendChild(hideStyle);

  function slugFromPath() {
    var parts = window.location.pathname.split('/').filter(function (s) { return s.length > 0; });
    if (parts.length && parts[0].toLowerCase() === 'dashboards') parts.shift();
    var first = parts.length ? parts[0] : '';
    if (!first || first.toLowerCase() === 'index.html') return 'home';
    return first;
  }

  /* Returns a Promise of { slug: hash } rows, or null on ANY failure
   * (caller falls back to FALLBACK_HASH). Never rejects. */
  function fetchConfig() {
    if (typeof fetch !== 'function') return Promise.resolve(null);
    var controller = null;
    var timer = null;
    try {
      if (window.AbortController) {
        controller = new AbortController();
        timer = setTimeout(function () { try { controller.abort(); } catch (e) {} }, FETCH_TIMEOUT_MS);
      }
    } catch (e) {}
    var url = SUPABASE_URL + '/rest/v1/pin_config?select=app_slug,pin_hash';
    var opts = { headers: { 'apikey': SUPABASE_ANON_KEY, 'Accept': 'application/json' } };
    if (controller) opts.signal = controller.signal;
    return fetch(url, opts).then(function (res) {
      if (timer) clearTimeout(timer);
      if (!res.ok) throw new Error('config fetch HTTP ' + res.status);
      return res.json();
    }).then(function (rows) {
      var map = {};
      (rows || []).forEach(function (r) {
        if (r && r.app_slug && r.pin_hash) map[r.app_slug] = r.pin_hash;
      });
      return map;
    }).catch(function () {
      if (timer) clearTimeout(timer);
      return null;
    });
  }

  /* Returns a Promise of the pin_control row { disabled_until,
   * disabled_forever }, or null on ANY failure (caller treats null
   * as "not disabled" — the gate stays on). Never rejects. */
  function fetchControl() {
    if (typeof fetch !== 'function') return Promise.resolve(null);
    var controller = null;
    var timer = null;
    try {
      if (window.AbortController) {
        controller = new AbortController();
        timer = setTimeout(function () { try { controller.abort(); } catch (e) {} }, FETCH_TIMEOUT_MS);
      }
    } catch (e) {}
    var url = SUPABASE_URL + '/rest/v1/pin_control?select=disabled_until,disabled_forever&id=eq.1';
    var opts = { headers: { 'apikey': SUPABASE_ANON_KEY, 'Accept': 'application/json' } };
    if (controller) opts.signal = controller.signal;
    return fetch(url, opts).then(function (res) {
      if (timer) clearTimeout(timer);
      if (!res.ok) throw new Error('control fetch HTTP ' + res.status);
      return res.json();
    }).then(function (rows) {
      var r = (rows || [])[0] || null;
      if (!r) return null;
      return { disabled_until: r.disabled_until || null, disabled_forever: !!r.disabled_forever };
    }).catch(function () {
      if (timer) clearTimeout(timer);
      return null;
    });
  }

  /* Same rule as the PinAdmin portal: forever, or an until-time
   * still ahead. A past until-time means "not disabled". */
  function isDisabled(control) {
    if (!control) return false;
    if (control.disabled_forever) return true;
    if (control.disabled_until) {
      var until = Date.parse(control.disabled_until);
      if (!isNaN(until) && until > Date.now()) return true;
    }
    return false;
  }

  function sha256Hex(str) {
    var subtle = window.crypto && window.crypto.subtle;
    if (!subtle || !subtle.digest) return Promise.reject(new Error('crypto.subtle unavailable'));
    return subtle.digest('SHA-256', new TextEncoder().encode(str)).then(function (buf) {
      return Array.prototype.map.call(new Uint8Array(buf), function (b) {
        return ('0' + b.toString(16)).slice(-2);
      }).join('');
    });
  }

  function buildOverlay(effectiveHash) {
    var style = document.createElement('style');
    style.textContent = [
      '#dashboards-gate{position:fixed;inset:0;z-index:2147483647;display:flex;align-items:center;justify-content:center;background:#111827;padding:24px;box-sizing:border-box;font-family:system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;}',
      '#dashboards-gate .dg-card{background:#ffffff;color:#111827;border-radius:12px;padding:32px 28px;width:100%;max-width:340px;text-align:center;box-shadow:0 20px 60px rgba(0,0,0,.45);box-sizing:border-box;}',
      '#dashboards-gate h1{font-size:20px;margin:0 0 8px;font-weight:700;}',
      '#dashboards-gate p{font-size:14px;color:#4b5563;margin:0 0 20px;line-height:1.5;}',
      '#dashboards-gate input{width:100%;box-sizing:border-box;font-size:24px;letter-spacing:8px;text-align:center;padding:12px;border:1px solid #d1d5db;border-radius:8px;outline:none;}',
      '#dashboards-gate input:focus{border-color:#2563eb;box-shadow:0 0 0 3px rgba(37,99,235,.25);}',
      '#dashboards-gate button{width:100%;margin-top:16px;padding:12px;font-size:16px;font-weight:600;color:#ffffff;background:#2563eb;border:0;border-radius:8px;cursor:pointer;}',
      '#dashboards-gate button:active{background:#1d4ed8;}',
      '#dashboards-gate .dg-error{display:none;color:#dc2626;font-size:13px;margin:12px 0 0;}',
      '#dashboards-gate .dg-error.show{display:block;}'
    ].join('\n');
    (document.head || document.documentElement).appendChild(style);

    var overlay = document.createElement('div');
    overlay.id = 'dashboards-gate';
    overlay.innerHTML =
      '<div class="dg-card">' +
        '<h1>Enter PIN</h1>' +
        '<p>This app is protected. Enter the 6-digit PIN to continue.</p>' +
        '<form id="dg-form" autocomplete="off">' +
          '<input id="dg-pin" type="password" inputmode="numeric" pattern="[0-9]*" maxlength="6" autocomplete="off" aria-label="6-digit PIN" />' +
          '<p class="dg-error" id="dg-error" role="alert"></p>' +
          '<button type="submit">Unlock</button>' +
        '</form>' +
      '</div>';
    document.documentElement.appendChild(overlay);

    var form = document.getElementById('dg-form');
    var input = document.getElementById('dg-pin');
    var error = document.getElementById('dg-error');

    function fail(message) {
      error.textContent = message;
      error.classList.add('show');
      input.value = '';
      input.focus();
    }

    function submit() {
      var value = input.value.trim();
      if (!/^\d{6}$/.test(value)) {
        fail('Enter the 6-digit PIN.');
        return;
      }
      sha256Hex(value).then(function (hex) {
        if (hex === effectiveHash) {
          try {
            sessionStorage.setItem(KEY_HASH, hex);
            sessionStorage.removeItem(KEY_LEGACY);
          } catch (e) {}
          overlay.remove();
          hideStyle.remove();
        } else {
          fail('Incorrect PIN \u2014 try again.');
        }
      }).catch(function () {
        fail('This page needs a secure connection to unlock.');
      });
    }

    form.addEventListener('submit', function (ev) {
      ev.preventDefault();
      submit();
    });
    input.addEventListener('input', function () {
      error.classList.remove('show');
      input.value = input.value.replace(/\D/g, '').slice(0, 6);
      if (input.value.length === 6) submit();
    });
    input.focus();
  }

  function start() {
    var slug = slugFromPath();
    Promise.all([fetchConfig(), fetchControl()]).then(function (results) {
      var map = results[0];
      var control = results[1];
      /* Disable-all switch from the PinAdmin portal: while disabled,
       * every app loads with no prompt. Timed disables come back on
       * their own when the time passes; "forever" needs Re-enable.
       * A failed control fetch means "not disabled" (fail closed). */
      if (control && isDisabled(control)) {
        hideStyle.remove();
        return;
      }
      var effective = FALLBACK_HASH;
      if (map) {
        if (map[slug]) effective = map[slug];
        else if (map['global']) effective = map['global'];
      }
      var storedHash = null;
      var legacy = false;
      try {
        storedHash = sessionStorage.getItem(KEY_HASH);
        legacy = sessionStorage.getItem(KEY_LEGACY) === 'unlocked';
      } catch (e) {}
      if (storedHash && storedHash === effective) {
        hideStyle.remove();
        return;
      }
      /* v1 tabs unlocked with the only PIN that existed then (the
       * fallback hash). Honour that flag only while the effective
       * PIN is still that same hash. */
      if (legacy && effective === FALLBACK_HASH) {
        hideStyle.remove();
        return;
      }
      buildOverlay(effective);
    });
  }

  start();
})();
