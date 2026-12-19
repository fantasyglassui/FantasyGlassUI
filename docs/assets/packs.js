// (16.0) Which packs fit: four yes/no questions, answered in the browser only; nothing is sent or kept.
(function () {
  "use strict";
  var out = document.getElementById("pq-out");
  if (!out) return;
  var map = { quests: "planner", gold: "gold", history: "analytics", crafts: "workbench" };
  function show() {
    var picks = [], answered = 0;
    Object.keys(map).forEach(function (q) {
      var on = document.querySelector('input[name="' + q + '"]:checked');
      if (on) { answered++; if (on.value === "1") picks.push(map[q]); }
    });
    document.querySelectorAll(".pack").forEach(function (c) { c.classList.toggle("pick", picks.indexOf(c.getAttribute("data-pack")) >= 0); });
    if (!answered) return;
    if (!picks.length) { out.textContent = out.getAttribute("data-none"); return; }
    var names = picks.map(function (p) { var h = document.querySelector("#pack-" + p + " h2"); return h ? h.textContent : p; });
    out.textContent = out.getAttribute("data-some") + " " + names.join(", ");
  }
  document.querySelectorAll(".pq input").forEach(function (i) { i.addEventListener("change", show); });
})();
