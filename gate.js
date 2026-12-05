/* Dashboards shared PIN gate — TEMPORARILY DISABLED.
 *
 * Disabled Dec 5, 2026 ~12:01 ET for ~1 hour at Ankit's request.
 * This file intentionally does nothing: pages load it and show no prompt.
 * Re-enable by restoring the previous gate.js (the version at commit
 * e5e98672). The PIN itself is unchanged — only this file is stubbed.
 * The PIN remains a curtain, not a lock.
 */
(function () {
  'use strict';
  if (window.__dashboardsGateLoaded) return;
  window.__dashboardsGateLoaded = true;
})();
