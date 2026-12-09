// (15.0) The feature tour: one step at a time (the step in the address, /tour/#bags), Back and Next and the arrow keys,
// and a numbered spot on the picture lit with its line in the list (and the other way round).
(function () {
  "use strict";
  var steps = [].slice.call(document.querySelectorAll(".tour-step"));
  if (!steps.length) return;
  document.documentElement.classList.add("tour-one");
  var tabs = [].slice.call(document.querySelectorAll(".tour-tabs [data-step]")), cur = 0;
  function ids() { return steps.map(function (s) { return s.id; }); }
  function spot(step, n) {
    [].forEach.call(step.querySelectorAll("[data-spot]"), function (el) {
      var on = el.getAttribute("data-spot") === String(n);
      el.classList.toggle("lit", on);
      if (el.tagName === "BUTTON") el.setAttribute("aria-pressed", String(on));
    });
  }
  function show(i, focus) {
    cur = Math.max(0, Math.min(steps.length - 1, i));
    steps.forEach(function (s, k) { s.hidden = k !== cur; });
    tabs.forEach(function (t, k) { if (k === cur) t.setAttribute("aria-current", "step"); else t.removeAttribute("aria-current"); });
    spot(steps[cur], 1);
    if (focus) { var h = steps[cur].querySelector("h2"); h.setAttribute("tabindex", "-1"); h.focus({ preventScroll: true }); }
  }
  function fromHash(focus) { var i = ids().indexOf(location.hash.slice(1)); show(i < 0 ? 0 : i, focus); }
  function tabsInView(always) {                     // (the steps' tabs stay in view)
    var n = document.querySelector(".tour-tabs");
    if (n && (always || n.getBoundingClientRect().top < 0)) n.scrollIntoView({ block: "start" });
  }
  function go(id) {                                 // (a step's link: no jump down the page)
    try { history.pushState(null, "", "#" + id); } catch (e) { location.hash = id; return; }
    fromHash(true); tabsInView(false);
  }
  steps.forEach(function (s) {
    s.addEventListener("click", function (e) {
      var b = e.target.closest("button[data-spot]"); if (b) spot(s, b.getAttribute("data-spot"));
    });
  });
  document.addEventListener("click", function (e) {
    var a = e.target.closest(".tour a[href^='#']"), id = a && a.getAttribute("href").slice(1);
    if (id && ids().indexOf(id) >= 0) { e.preventDefault(); go(id); }
  });
  addEventListener("popstate", function () { fromHash(true); });
  addEventListener("hashchange", function () { fromHash(true); });
  addEventListener("keydown", function (e) {
    if (/^(INPUT|TEXTAREA|SELECT)$/.test((document.activeElement || {}).tagName || "")) return;
    var to = e.key === "ArrowRight" ? cur + 1 : e.key === "ArrowLeft" ? cur - 1 : -1;
    if (to >= 0 && to < steps.length && to !== cur) go(steps[to].id);
  });
  fromHash(false);
  if (ids().indexOf(location.hash.slice(1)) >= 0) addEventListener("load", function () { setTimeout(function () { tabsInView(true); }, 0); });
})();
