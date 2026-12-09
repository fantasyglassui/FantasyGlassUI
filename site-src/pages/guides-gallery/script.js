// The guide gallery (15.0, idea 189): copy a guide's share code, and narrow the list by faction, by your level and by
// a search across names, authors and zones. The words come from the page (data-done, data-fail, data-fmt).
(function () {
  [].forEach.call(document.querySelectorAll("[data-copy-guide]"), function (b) {
    var label = b.textContent;
    b.addEventListener("click", function () {
      var field = document.getElementById(b.getAttribute("data-copy-guide"));
      if (!field) return;
      window.FG.copy(field.value, function (ok) {
        if (!ok) { var d = field.closest("details"); if (d) d.open = true; field.focus(); field.select(); }
        b.textContent = b.getAttribute(ok ? "data-done" : "data-fail");
        setTimeout(function () { b.textContent = label; }, 2000);
      });
    });
  });

  var q = document.getElementById("gg-q"), row = document.getElementById("gg-faction"), lv = document.getElementById("gg-level"),
      count = document.getElementById("gg-count"), none = document.getElementById("gg-none"),
      cards = [].slice.call(document.querySelectorAll("#gg-grid .gg")), faction = "all";
  if (!q || !row || !lv) return;
  function draw() {
    var words = q.value.trim().toLowerCase(), level = parseInt(lv.value, 10), shown = 0;
    cards.forEach(function (c) {
      var f = c.getAttribute("data-f"), text = (c.getAttribute("data-q") + " " + c.querySelector("h3").textContent + " " + c.querySelector(".gg-facts").textContent).toLowerCase();
      var on = (faction === "all" || f === faction || f === "Both")
        && (isNaN(level) || (level >= +c.getAttribute("data-lo") && level <= +c.getAttribute("data-hi")))
        && (!words || text.indexOf(words) >= 0);
      c.hidden = !on;
      if (on) shown++;
    });
    var a = [shown, cards.length], i = 0;
    count.textContent = count.getAttribute("data-fmt").replace(/%d/g, function () { return a[i++]; });
    none.hidden = shown > 0;
  }
  q.addEventListener("input", draw);
  lv.addEventListener("input", draw);
  row.querySelectorAll("button").forEach(function (b) {
    b.addEventListener("click", function () {
      faction = b.getAttribute("data-f");
      row.querySelectorAll("button").forEach(function (x) { x.setAttribute("aria-pressed", String(x === b)); });
      draw();
    });
  });
  // a link to one guide (#g-...) opens its card even when the filters would hide it
  if (location.hash.indexOf("#g-") === 0) { var t = document.getElementById(location.hash.slice(1)); if (t) t.hidden = false; }
  if (q.value || lv.value) draw();
})();
