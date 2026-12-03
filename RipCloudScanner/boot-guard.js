// RipCloudScanner boot guard (classic script, loads before app.js).
// If app.js never renders — script error, failed module load, hung auth —
// replace the "Loading RipCloudScanner…" placeholder with the actual error
// instead of leaving a blank page. No inline styles (CSP blocks them);
// plain text only.
(function () {
  var el = document.getElementById("app");
  var reported = false;
  function show(msg) {
    if (reported || !el) return;
    reported = true;
    el.textContent = "";
    var p = document.createElement("p");
    p.textContent = msg;
    el.appendChild(p);
  }
  window.addEventListener("error", function (e) {
    show("RipCloudScanner failed to load: " + (e.message || "script error") +
      (e.filename ? " (" + e.filename + ":" + (e.lineno || "?") + ")" : "") +
      " Hard-refresh the page; if it still fails, send me this exact message.");
  });
  setTimeout(function () {
    if (el && el.textContent.indexOf("Loading RipCloudScanner") !== -1) {
      show("RipCloudScanner is taking too long to load — the app script did not finish starting. " +
        "Close the tab completely and reopen the page; if it still sticks, send me a screenshot.");
    }
  }, 8000);
})();
