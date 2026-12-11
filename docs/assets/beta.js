// (15.5, idea 200) The tester checklist: ticks kept in this browser only (localStorage), with how many are done.
(function () {
  "use strict";
  var boxes = [].slice.call(document.querySelectorAll(".beta-check input[data-id]"));
  if (!boxes.length) return;
  var KEY = "fg-beta-checklist", count = document.getElementById("beta-count"), ticks = {};
  try { ticks = JSON.parse(localStorage.getItem(KEY) || "{}") || {}; } catch (e) { ticks = {}; }
  function save() { try { localStorage.setItem(KEY, JSON.stringify(ticks)); } catch (e) {} }
  function show() {
    var done = boxes.filter(function (b) { return b.checked; }).length;
    if (count) count.textContent = window.FG.F(count.getAttribute("data-fmt"), done, boxes.length);
  }
  boxes.forEach(function (b) {
    b.checked = !!ticks[b.getAttribute("data-id")];
    b.addEventListener("change", function () {
      if (b.checked) ticks[b.getAttribute("data-id")] = 1; else delete ticks[b.getAttribute("data-id")];
      save(); show();
    });
  });
  var clear = document.getElementById("beta-clear");
  if (clear) clear.addEventListener("click", function () { ticks = {}; boxes.forEach(function (b) { b.checked = false; }); save(); show(); });
  window.FG.ready(show);
})();
