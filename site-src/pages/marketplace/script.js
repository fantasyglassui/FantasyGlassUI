// Studio layouts (14.0): copy a code, and narrow the list by kind and by a search.
(function () {
  var FG = window.FG;
  document.querySelectorAll("[data-copy]").forEach(function (b) {
    b.addEventListener("click", function () {
      var field = document.getElementById(b.getAttribute("data-copy"));
      FG.copy(field.value, function (ok) {
        if (!ok) { field.focus(); field.select(); }
        b.textContent = ok ? FG.L("Copied") : FG.L("Select the code and copy it");
        setTimeout(function () { b.textContent = FG.L("Copy the code"); }, 2000);
      });
    });
  });

  var q = document.getElementById("mk-q"), row = document.getElementById("mk-kind"), count = document.getElementById("mk-count"),
      none = document.getElementById("mk-none"), cards = [].slice.call(document.querySelectorAll("#mk-grid .mk")), kind = "all";
  if (!q || !row) return;
  function draw() {
    var words = q.value.trim().toLowerCase(), shown = 0;
    cards.forEach(function (c) {
      var on = (kind === "all" || c.getAttribute("data-k") === kind) && (!words || c.textContent.toLowerCase().indexOf(words) >= 0);
      c.hidden = !on;
      if (on) shown++;
    });
    count.textContent = FG.F("Showing %d of %d", shown, cards.length);
    none.hidden = shown > 0;
  }
  q.addEventListener("input", draw);
  row.querySelectorAll("button").forEach(function (b) {
    b.addEventListener("click", function () {
      kind = b.getAttribute("data-k");
      row.querySelectorAll("button").forEach(function (x) { x.setAttribute("aria-pressed", String(x === b)); });
      draw();
    });
  });
  FG.ready(function () { if (q.value || kind !== "all") draw(); });
})();
