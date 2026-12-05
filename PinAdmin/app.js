/* PinAdmin — Google sign-in + per-app PIN control + disable-all switch.
 *
 * Same Supabase project as the other Dashboards apps. The anon key is
 * public by design; writes are enforced by Row Level Security in
 * pin_config and pin_control (only apatel85@gmail.com, authenticated,
 * may write). PINs are hashed in this browser with SHA-256 — only
 * hashes are written to Supabase. This page never loads gate.js.
 */
(function () {
  'use strict';

  var SUPABASE_URL = 'https://iknfvddnevudpjtyxkbh.supabase.co';
  var SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlrbmZ2ZGRuZXZ1ZHBqdHl4a2JoIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzczMzMwNzQsImV4cCI6MjA5MjkwOTA3NH0.Ry5ggZ5kH9lfGFpv5zfkJoZeITvneukMRV7H0yUMtwE';
  var ADMIN_EMAIL = 'apatel85@gmail.com';

  /* The app slugs gate.js v2 can serve, split into Main (live on the
   * repo) and Archived (removed from main Dec 5, 2026, preserved on
   * branch archive/2026-12-05). Main: 24 slugs / 26 gated pages.
   * Archived: 9 slugs — their pages no longer load, so their PIN rows
   * (if any) do nothing; the portal lists them only so stale rows can
   * be deleted. tagMissing: the live page lost its
   * <script src="/Dashboards/gate.js"> tag in a rebuild — the portal
   * still manages its PIN, but the tag must be restored on the page
   * before the PIN takes effect there. */
  var MAIN_APPS = [
    { slug: 'home', label: 'Dashboards home page', pages: ['index.html'] },
    { slug: 'AppRepoTracker', label: 'AppRepoTracker' },
    { slug: 'AppSprints', label: 'AppSprints' },
    { slug: 'CareerLaunch', label: 'CareerLaunch' },
    { slug: 'DealFinder', label: 'DealFinder' },
    { slug: 'EarningAnalysis', label: 'EarningAnalysis', pages: ['index.html', 'dist/index.html'] },
    { slug: 'InvestIQ', label: 'InvestIQ' },
    { slug: 'InvestIQV2', label: 'InvestIQV2' },
    { slug: 'MarketResearch', label: 'MarketResearch' },
    { slug: 'MarketResearchRunner', label: 'MarketResearchRunner' },
    { slug: 'MembershipDecisions', label: 'MembershipDecisions' },
    { slug: 'PointsPlanner', label: 'PointsPlanner' },
    { slug: 'PricingWorkflow', label: 'PricingWorkflow' },
    { slug: 'QuixeraDemo', label: 'QuixeraDemo' },
    { slug: 'QuixeraDev', label: 'QuixeraDev' },
    { slug: 'QuixeraPrograms', label: 'QuixeraPrograms' },
    { slug: 'SavedReels', label: 'SavedReels' },
    { slug: 'SkillLibrary', label: 'SkillLibrary' },
    { slug: 'SkillLibraryBuilder', label: 'SkillLibraryBuilder' },
    { slug: 'SkillLibraryDemo', label: 'SkillLibraryDemo' },
    { slug: 'TrainAPuppy', label: 'TrainAPuppy' },
    { slug: 'WeeklyStatDashboard', label: 'WeeklyStatDashboard' },
    { slug: 'docs', label: 'Docs', pages: ['index.html', 'InvestIQ/index.html'] },
    { slug: 'krca', label: 'KRCA' }
  ];

  /* Archived Dec 5, 2026 — folders removed from main, full copies on
   * branch archive/2026-12-05. Listed here only for DB cleanup. */
  var ARCHIVED_APPS = [
    { slug: 'CapitolPulse', label: 'CapitolPulse' },
    { slug: 'CongressTradeTracker', label: 'CongressTradeTracker' },
    { slug: 'DownturnWatchlist', label: 'DownturnWatchlist' },
    { slug: 'KineticMusic', label: 'KineticMusic' },
    { slug: 'PawPulse', label: 'PawPulse' },
    { slug: 'QuixeraUAT', label: 'QuixeraUAT' },
    { slug: 'TradeDeskV2', label: 'TradeDeskV2' },
    { slug: 'TrainAPuppyV2', label: 'TrainAPuppyV2' },
    { slug: 'VoiceInsight', label: 'VoiceInsight' }
  ];

  var supabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

  var $ = function (id) { return document.getElementById(id); };

  function escapeHtml(s) {
    return String(s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  function show(el) { el.classList.remove('hidden'); }
  function hide(el) { el.classList.add('hidden'); }

  function banner(msg, isErr) {
    var b = $('banner');
    b.textContent = msg;
    b.className = 'banner' + (isErr ? ' err' : '');
    show(b);
  }
  function clearBanner() { hide($('banner')); }

  function sha256Hex(str) {
    var subtle = window.crypto && window.crypto.subtle;
    if (!subtle || !subtle.digest) return Promise.reject(new Error('crypto.subtle unavailable'));
    return subtle.digest('SHA-256', new TextEncoder().encode(str)).then(function (buf) {
      return Array.prototype.map.call(new Uint8Array(buf), function (b) {
        return ('0' + b.toString(16)).slice(-2);
      }).join('');
    });
  }

  function validPin(v) { return /^\d{6}$/.test(v); }
  function validSlug(v) { return /^[A-Za-z0-9][A-Za-z0-9_-]*$/.test(v); }
  function fmtDate(iso) {
    try { return new Date(iso).toLocaleString(); } catch (e) { return iso; }
  }

  /* ---------- data ---------- */

  function loadRows() {
    return supabase.from('pin_config').select('app_slug,pin_hash,updated_at').order('app_slug');
  }

  function loadControl() {
    return supabase.from('pin_control').select('disabled_until,disabled_forever').eq('id', 1).maybeSingle();
  }

  /* Same rule as gate.js v2: forever, or an until-time still ahead. */
  function isDisabled(control) {
    if (!control) return false;
    if (control.disabled_forever) return true;
    if (control.disabled_until) {
      var until = Date.parse(control.disabled_until);
      if (!isNaN(until) && until > Date.now()) return true;
    }
    return false;
  }

  function renderControl(control, controlError) {
    var status = $('disable-status');
    var reenableBtn = $('btn-reenable');
    var buttons = $('disable-buttons').querySelectorAll('button');
    if (controlError) {
      status.textContent = controlError.code === 'PGRST205'
        ? 'Pin control table missing — run the updated SQL file, then reload.'
        : 'Could not load disable status: ' + controlError.message;
      buttons.forEach(function (b) { b.disabled = true; });
      return;
    }
    buttons.forEach(function (b) { b.disabled = false; });
    if (!isDisabled(control)) {
      status.textContent = 'PINs are ON for all apps.';
      reenableBtn.disabled = true;
    } else if (control.disabled_forever) {
      status.textContent = 'PINs are OFF for all apps (forever — until you re-enable).';
      reenableBtn.disabled = false;
    } else {
      status.textContent = 'PINs are OFF for all apps until ' + fmtDate(control.disabled_until) + '.';
      reenableBtn.disabled = false;
    }
  }

  function render(rows) {
    var bySlug = {};
    rows.forEach(function (r) { bySlug[r.app_slug] = r; });

    var globalRow = bySlug['global'] || null;
    $('global-status').textContent = globalRow
      ? 'Set — last changed ' + fmtDate(globalRow.updated_at) + '.'
      : 'Not set — apps fall back to the PIN baked into gate.js.';

    var seen = {};
    var mainList = MAIN_APPS.slice();
    rows.forEach(function (r) {
      if (r.app_slug === 'global') return;
      var known = MAIN_APPS.some(function (a) { return a.slug === r.app_slug; }) ||
        ARCHIVED_APPS.some(function (a) { return a.slug === r.app_slug; });
      if (!seen[r.app_slug] && !known) {
        mainList.push({ slug: r.app_slug, label: r.app_slug, extra: true });
      }
      seen[r.app_slug] = true;
    });
    mainList.sort(function (a, b) {
      return a.slug.toLowerCase().localeCompare(b.slug.toLowerCase());
    });
    var archList = ARCHIVED_APPS.slice().sort(function (a, b) {
      return a.slug.toLowerCase().localeCompare(b.slug.toLowerCase());
    });

    $('main-count').textContent = '(' + mainList.length + ')';
    $('archive-count').textContent = '(' + archList.length + ')';

    var html = mainList.map(function (app) {
      var row = bySlug[app.slug] || null;
      var badge = row
        ? '<span class="badge custom">Custom PIN</span>'
        : '<span class="badge global">Uses global</span>';
      var warn = app.tagMissing
        ? '<span class="badge warn">Gate tag missing on live page</span>'
        : '';
      var extra = app.extra ? '<span class="badge warn">Registered in Supabase</span>' : '';
      var meta = row
        ? 'Custom PIN set — last changed ' + fmtDate(row.updated_at) + '.'
        : 'No custom PIN — uses the global PIN.';
      if (app.tagMissing) {
        meta += ' The live page lost its gate.js tag in a rebuild; restore the tag before this PIN takes effect there.';
      }
      return '<div class="app" data-slug="' + escapeHtml(app.slug) + '">' +
        '<div class="name">' + escapeHtml(app.label) + badge + warn + extra + '</div>' +
        '<div class="meta">' + escapeHtml(meta) + '</div>' +
        '<div class="row">' +
          '<input type="password" inputmode="numeric" pattern="[0-9]*" maxlength="6" autocomplete="off" placeholder="New 6-digit PIN" aria-label="New PIN for ' + escapeHtml(app.slug) + '" />' +
          '<button data-act="set">Set PIN</button>' +
          '<button data-act="clear" class="danger"' + (row ? '' : ' disabled') + '>Clear</button>' +
        '</div>' +
        '<p class="msg"></p>' +
      '</div>';
    }).join('');
    $('app-list').innerHTML = html;

    $('app-list').querySelectorAll('.app').forEach(function (node) {
      var slug = node.getAttribute('data-slug');
      var input = node.querySelector('input');
      var msg = node.querySelector('.msg');
      node.querySelector('[data-act="set"]').addEventListener('click', function () {
        setPin(slug, input, msg);
      });
      node.querySelector('[data-act="clear"]').addEventListener('click', function () {
        clearPin(slug, msg);
      });
      input.addEventListener('input', function () {
        input.value = input.value.replace(/\D/g, '').slice(0, 6);
        msg.textContent = '';
      });
    });

    /* Archived apps: no PIN controls — the pages are gone, so a PIN
     * row here does nothing. Only cleanup: delete a stale row. */
    var archHtml = archList.map(function (app) {
      var row = bySlug[app.slug] || null;
      var meta = row
        ? 'Stale PIN row in the database — last changed ' + fmtDate(row.updated_at) + '. The page no longer loads, so this PIN does nothing.'
        : 'No PIN row in the database.';
      return '<div class="app" data-slug="' + escapeHtml(app.slug) + '">' +
        '<div class="name">' + escapeHtml(app.label) + '<span class="badge archived">Archived Dec 5, 2026</span></div>' +
        '<div class="meta">' + escapeHtml(meta) + '</div>' +
        '<div class="row">' +
          '<button data-act="delete-row" class="danger"' + (row ? '' : ' disabled') + '>Delete row</button>' +
        '</div>' +
        '<p class="msg"></p>' +
      '</div>';
    }).join('');
    $('archive-list').innerHTML = archHtml;

    $('archive-list').querySelectorAll('.app').forEach(function (node) {
      var slug = node.getAttribute('data-slug');
      var msg = node.querySelector('.msg');
      node.querySelector('[data-act="delete-row"]').addEventListener('click', function () {
        deleteRow(slug, msg);
      });
    });
  }

  function refresh() {
    return Promise.all([loadRows(), loadControl()]).then(function (results) {
      var res = results[0];
      var ctrl = results[1];
      renderControl(ctrl.data || null, ctrl.error || null);
      if (res.error) {
        if (res.error.code === 'PGRST205') {
          banner('The pin_config table does not exist yet. Run sql/pin_config.sql in the Supabase SQL editor, then reload this page.', true);
        } else {
          banner('Could not load PINs: ' + res.error.message, true);
        }
        return;
      }
      clearBanner();
      render(res.data || []);
    });
  }

  /* ---------- writes (hashes only) ---------- */

  function setPin(slug, input, msgEl) {
    var value = input.value.trim();
    if (!validPin(value)) {
      msgEl.textContent = 'Enter a 6-digit PIN.';
      msgEl.className = 'msg err';
      return;
    }
    msgEl.textContent = 'Saving…';
    msgEl.className = 'msg';
    sha256Hex(value).then(function (hex) {
      return supabase.from('pin_config').upsert(
        { app_slug: slug, pin_hash: hex, updated_at: new Date().toISOString() },
        { onConflict: 'app_slug' }
      );
    }).then(function (res) {
      if (res.error) throw new Error(res.error.message);
      input.value = '';
      msgEl.textContent = 'Saved.';
      msgEl.className = 'msg ok';
      return refresh();
    }).catch(function (err) {
      msgEl.textContent = 'Could not save: ' + err.message;
      msgEl.className = 'msg err';
    });
  }

  function clearPin(slug, msgEl) {
    msgEl.textContent = 'Clearing…';
    msgEl.className = 'msg';
    supabase.from('pin_config').delete().eq('app_slug', slug).then(function (res) {
      if (res.error) throw new Error(res.error.message);
      msgEl.textContent = 'Cleared — this app now uses the global PIN.';
      msgEl.className = 'msg ok';
      return refresh();
    }).catch(function (err) {
      msgEl.textContent = 'Could not clear: ' + err.message;
      msgEl.className = 'msg err';
    });
  }

  /* Disable-all switch (pin_control, row id = 1). Timed: until =
   * now + minutes. Forever: disabled_forever = true. Re-enable:
   * both cleared. The PINs themselves are never touched. */
  function setDisable(minutes, forever, msgEl) {
    var until = null;
    if (!forever && minutes) until = new Date(Date.now() + minutes * 60000).toISOString();
    msgEl.textContent = 'Saving…';
    msgEl.className = 'msg';
    supabase.from('pin_control').upsert(
      { id: 1, disabled_until: until, disabled_forever: !!forever, updated_at: new Date().toISOString() },
      { onConflict: 'id' }
    ).then(function (res) {
      if (res.error) throw new Error(res.error.message);
      msgEl.textContent = forever
        ? 'PINs disabled until you re-enable them.'
        : 'PINs disabled for ' + minutes + ' minutes.';
      msgEl.className = 'msg ok';
      return refresh();
    }).catch(function (err) {
      msgEl.textContent = 'Could not save: ' + err.message;
      msgEl.className = 'msg err';
    });
  }

  function reenable(msgEl) {
    msgEl.textContent = 'Re-enabling…';
    msgEl.className = 'msg';
    supabase.from('pin_control').upsert(
      { id: 1, disabled_until: null, disabled_forever: false, updated_at: new Date().toISOString() },
      { onConflict: 'id' }
    ).then(function (res) {
      if (res.error) throw new Error(res.error.message);
      msgEl.textContent = 'PINs are back on for all apps.';
      msgEl.className = 'msg ok';
      return refresh();
    }).catch(function (err) {
      msgEl.textContent = 'Could not re-enable: ' + err.message;
      msgEl.className = 'msg err';
    });
  }

  /* Archived apps only: delete a stale pin_config row. The page is
   * gone, so this is database cleanup, not a PIN change. */
  function deleteRow(slug, msgEl) {
    msgEl.textContent = 'Deleting…';
    msgEl.className = 'msg';
    supabase.from('pin_config').delete().eq('app_slug', slug).then(function (res) {
      if (res.error) throw new Error(res.error.message);
      msgEl.textContent = 'Row deleted.';
      msgEl.className = 'msg ok';
      return refresh();
    }).catch(function (err) {
      msgEl.textContent = 'Could not delete: ' + err.message;
      msgEl.className = 'msg err';
    });
  }

  /* ---------- auth ---------- */

  function showView(which) {
    ['view-login', 'view-denied', 'view-admin'].forEach(function (id) {
      (id === which ? show : hide)($(id));
    });
  }

  function handleSession(session) {
    var user = session && session.user;
    if (!user) {
      showView('view-login');
      return;
    }
    if (user.email !== ADMIN_EMAIL) {
      $('denied-text').textContent = 'Signed in as ' + user.email +
        ' — this Google account is not the admin account for PinAdmin.';
      showView('view-denied');
      return;
    }
    $('who').textContent = 'Signed in as ' + user.email;
    showView('view-admin');
    refresh();
  }

  function signIn() {
    var redirectTo = window.location.origin + window.location.pathname;
    supabase.auth.signInWithOAuth({
      provider: 'google',
      options: { redirectTo: redirectTo }
    }).then(function (res) {
      if (res.error) {
        $('login-msg').textContent = 'Sign-in failed: ' + res.error.message;
        $('login-msg').className = 'msg err';
      }
    });
  }

  function signOut() {
    supabase.auth.signOut().then(function () { showView('view-login'); });
  }

  $('btn-google').addEventListener('click', signIn);
  $('btn-signout').addEventListener('click', signOut);
  $('btn-signout-denied').addEventListener('click', signOut);

  $('global-pin').addEventListener('input', function () {
    var el = $('global-pin');
    el.value = el.value.replace(/\D/g, '').slice(0, 6);
    $('global-msg').textContent = '';
  });
  $('btn-global').addEventListener('click', function () {
    setPin('global', $('global-pin'), $('global-msg'));
  });

  $('disable-buttons').querySelectorAll('button[data-disable-mins]').forEach(function (b) {
    b.addEventListener('click', function () {
      setDisable(parseInt(b.getAttribute('data-disable-mins'), 10), false, $('disable-msg'));
    });
  });
  $('disable-buttons').querySelectorAll('button[data-disable-forever]').forEach(function (b) {
    b.addEventListener('click', function () {
      setDisable(null, true, $('disable-msg'));
    });
  });
  $('btn-reenable').addEventListener('click', function () {
    reenable($('disable-msg'));
  });

  $('add-slug').addEventListener('input', function () { $('add-msg').textContent = ''; });
  $('add-pin').addEventListener('input', function () {
    var el = $('add-pin');
    el.value = el.value.replace(/\D/g, '').slice(0, 6);
    $('add-msg').textContent = '';
  });
  $('btn-add').addEventListener('click', function () {
    var slug = $('add-slug').value.trim();
    var msgEl = $('add-msg');
    if (!validSlug(slug)) {
      msgEl.textContent = 'Slug: letters, numbers, hyphens only — no spaces or slashes.';
      msgEl.className = 'msg err';
      return;
    }
    if (slug.toLowerCase() === 'global') {
      msgEl.textContent = '"global" is reserved for the global PIN.';
      msgEl.className = 'msg err';
      return;
    }
    setPin(slug, $('add-pin'), msgEl);
    $('add-slug').value = '';
  });

  supabase.auth.getSession().then(function (res) {
    handleSession(res.data && res.data.session);
  });
  supabase.auth.onAuthStateChange(function (_event, session) {
    handleSession(session);
  });
})();
