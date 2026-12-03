// Engine check: proves the vendored Pyodide + replica Python load and run in this browser.
(function () {
  var out = document.getElementById("out");
  var t0 = Date.now();
  var w = new Worker("./worker.js?v=1");
  w.onmessage = function (ev) {
    var m = ev.data || {};
    if (m.type === "stage") out.textContent = m.text;
    if (m.type === "selftest") {
      out.textContent = m.ok
        ? "ENGINE OK · Python " + m.python + " · pandas " + m.pandas + " · " + m.tabs + " tabs · regime " + m.regime + " on no data · " + m.seconds + "s"
        : "ENGINE FAILED: " + m.message;
    }
  };
  w.onerror = function (e) { out.textContent = "ENGINE FAILED: " + (e.message || "worker error"); };
  w.postMessage({ type: "selftest" });
  setInterval(function () { if (/Loading|Starting/.test(out.textContent)) out.textContent = out.textContent.replace(/ \(\d+s\)$/, "") + " (" + Math.round((Date.now() - t0) / 1000) + "s)"; }, 1000);
})();
