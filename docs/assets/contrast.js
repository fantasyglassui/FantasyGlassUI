// Theme contrast (14.0): the table sorts by any heading. A first press sorts names and families A to Z and the numbers
// lowest first (the least readable at the top); a second press turns the order round. The build wrote the numbers.
(function () {
  "use strict";
  var table = document.getElementById("ctable");
  if (!table) return;
  var body = table.tBodies[0], rows = Array.prototype.slice.call(body.rows), key = "", up = true;
  var COL = { w: 2, d: 3, r: 4 };
  function val(tr, k) {
    if (k === "n") return tr.getAttribute("data-n");
    if (k === "f") return tr.getAttribute("data-f");
    return parseFloat(tr.cells[COL[k]].getAttribute("data-v"));
  }
  function sortBy(k) {
    up = k === key ? !up : true; key = k;
    var sorted = rows.slice().sort(function (a, b) {
      var x = val(a, k), y = val(b, k), c = typeof x === "number" ? x - y : x.localeCompare(y);
      if (!c) c = +a.getAttribute("data-i") - +b.getAttribute("data-i");      // ties keep the add-on's order
      return up ? c : -c;
    });
    sorted.forEach(function (tr) { body.appendChild(tr); });
    table.querySelectorAll("thead th").forEach(function (th) {
      var b = th.querySelector("[data-k]");
      th.setAttribute("aria-sort", b && b.getAttribute("data-k") === k ? (up ? "ascending" : "descending") : "none");
    });
  }
  table.querySelector("thead").addEventListener("click", function (ev) {
    var b = ev.target.closest("[data-k]"); if (b) sortBy(b.getAttribute("data-k"));
  });
})();
