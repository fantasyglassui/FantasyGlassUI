// The theme gallery: Copy the code puts a card's code on the clipboard (or selects it, where the browser won't).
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
})();

// (14.0) The family chips: only that family's cards stay, and the count says how many.
(function () {
  var FG = window.FG, row = document.getElementById("gal-fam"), count = document.getElementById("gal-count");
  if (!row || !count) return;
  var cards = document.querySelectorAll("#gal-grid .gal"), fam = "All";
  function draw() {
    var shown = 0;
    cards.forEach(function (c) { var on = fam === "All" || c.getAttribute("data-f") === fam; c.hidden = !on; if (on) shown++; });
    row.querySelectorAll("[data-f]").forEach(function (b) { b.setAttribute("aria-pressed", String(b.getAttribute("data-f") === fam)); });
    count.textContent = shown < cards.length ? FG.F("%d of %d themes", shown, cards.length) : FG.F("%d themes", cards.length);
  }
  row.addEventListener("click", function (ev) { var b = ev.target.closest("[data-f]"); if (!b) return; fam = b.getAttribute("data-f"); draw(); });
  FG.ready(draw);
})();
