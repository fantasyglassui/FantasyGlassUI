// Help with translations: a language's phrases are loaded when it is picked (/translate/data/<code>.json: pairs of
// English and translation), searched as you type, 50 at a time, each with a link that opens a filled-in note on GitHub.
(function () {
  var FG = window.FG, $ = FG.$, cache = {}, shown = 0, found = [], STEP = 50;
  var NAMES = { de: "Deutsch", fr: "Français", es: "Español", ru: "Русский", pt: "Português", it: "Italiano", ko: "한국어", zh: "中文" };
  var ISSUES = "https://github.com/fantasyglassui/FantasyGlassUI/issues/new";
  function src() { return $("tr-src") ? $("tr-src").value : "addon"; }      // (15.0) the add-on's words or this website's
  function fixLink(code, en, tr) {
    var body = "Language: " + NAMES[code] + (src() === "site" ? "\nWhere: the website" : "") + "\n\nEnglish:\n" + en + "\n\nNow:\n" + tr + "\n\nBetter:\n";
    return ISSUES + "?title=" + encodeURIComponent((src() === "site" ? "Website translation fix (" : "Translation fix (") + NAMES[code] + ")") + "&body=" + encodeURIComponent(body);
  }
  // (15.0, idea 187) Reads badly: mark lines as you read, then send them all in one note. The marks stay in this
  // browser (per language) until sent or cleared; nothing is sent by itself.
  var MARK_MAX = 25, marks = {};
  function markKey(code) { return "fg-tr-marks-" + code; }
  function loadMarks(code) {
    if (marks[code]) return marks[code];
    var m = [];
    try { m = JSON.parse(localStorage.getItem(markKey(code)) || "[]"); } catch (e) { m = []; }
    marks[code] = Array.isArray(m) ? m.filter(function (x) { return Array.isArray(x) && typeof x[0] === "string"; }) : [];
    return marks[code];
  }
  function saveMarks(code) { try { localStorage.setItem(markKey(code), JSON.stringify(marks[code] || [])); } catch (e) { /* kept for this visit only */ } }
  function isMarked(code, en) { return loadMarks(code).some(function (x) { return x[0] === en; }); }
  function markLink(code) {
    var body = "Language: " + NAMES[code] + "\n\nThese lines read badly:\n";
    loadMarks(code).forEach(function (x, i) { body += "\n" + (i + 1) + ". English: " + x[0] + "\n   Now: " + x[1] + "\n   Better: \n"; });
    return ISSUES + "?title=" + encodeURIComponent("Translation review (" + NAMES[code] + "): " + loadMarks(code).length + " lines") + "&body=" + encodeURIComponent(body);
  }
  function drawMarks() {
    var code = $("tr-lang").value, n = loadMarks(code).length, bar = $("tr-marks");
    if (!bar) return;
    bar.hidden = n === 0;
    $("tr-marks-count").textContent = FG.F("%s lines marked as reading badly", String(n));
    $("tr-marks-send").href = markLink(code);
  }
  function toggleMark(btn) {
    var code = $("tr-lang").value, en = btn.getAttribute("data-en"), m = loadMarks(code), at = -1;
    m.forEach(function (x, i) { if (x[0] === en) at = i; });
    if (at >= 0) m.splice(at, 1);
    else if (m.length < MARK_MAX) m.push([en, btn.getAttribute("data-tr")]);
    else { $("tr-marks-count").textContent = FG.F("At most %s lines in one note: send these first.", String(MARK_MAX)); return; }
    saveMarks(code);
    btn.setAttribute("aria-pressed", at >= 0 ? "false" : "true");
    drawMarks();
  }
  function draw(more) {
    var code = $("tr-lang").value, list = $("tr-list");
    if (!more) { list.innerHTML = ""; shown = 0; }
    var html = "";
    for (var end = Math.min(found.length, shown + STEP); shown < end; shown++) {
      var p = found[shown], same = p[0] === p[1];
      html += '<li' + (same ? ' class="same"' : "") + '><p class="en" lang="en">' + (p[2] === 1 ? '<span class="tr-new">' + FG.esc(FG.L("New")) + "</span> " : "") + FG.esc(p[0]) + '</p><p class="to" lang="' + code + '">' + FG.esc(p[1]) +
        '</p><a href="' + FG.esc(fixLink(code, p[0], p[1])) + '" rel="noopener">' + FG.esc(FG.L("Suggest a fix")) + "</a>" +
        ' <button type="button" class="tr-mark" aria-pressed="' + (isMarked(code, p[0]) ? "true" : "false") + '" data-en="' + FG.esc(p[0]) + '" data-tr="' + FG.esc(p[1]) + '">' + FG.esc(FG.L("Reads badly")) + "</button></li>";
    }
    list.insertAdjacentHTML("beforeend", html);
    $("tr-count").textContent = FG.F("%s phrases", String(found.length));
    drawMarks();
    $("tr-more").hidden = shown >= found.length;
  }
  function search() {
    var code = $("tr-lang").value, all = cache[key()] || [], q = $("tr-q").value.trim().toLowerCase(), only = $("tr-same").checked;
    var fresh = !!($("tr-new") && $("tr-new").checked);                 // (14.5) only those new since the last release
    found = all.filter(function (p) {
      if (only && !(p[0] === p[1] && /\s/.test(p[0]) && /[A-Za-z]/.test(p[0]))) return false;
      if (fresh && p[2] !== 1) return false;
      return !q || p[0].toLowerCase().indexOf(q) >= 0 || p[1].toLowerCase().indexOf(q) >= 0;
    });
    draw(false);
  }
  function key() { return (src() === "site" ? "site-" : "") + $("tr-lang").value; }
  function load() {
    var code = key();
    if ($("tr-new")) { $("tr-new").disabled = src() === "site"; if (src() === "site") $("tr-new").checked = false; }
    if (cache[code]) { search(); return; }
    $("tr-count").textContent = FG.L("Loading…");
    fetch("/translate/data/" + code + ".json").then(function (r) { if (!r.ok) throw 0; return r.json(); })
      .then(function (d) { cache[code] = d; search(); }, function () { $("tr-count").textContent = FG.L("That list did not load. Try again in a moment."); });
  }
  FG.ready(function () {
    $("tr-lang").addEventListener("change", load);
    if ($("tr-src")) $("tr-src").addEventListener("change", load);
    $("tr-q").addEventListener("input", search);
    $("tr-same").addEventListener("change", search);
    if ($("tr-new")) $("tr-new").addEventListener("change", search);
    $("tr-more").addEventListener("click", function () { draw(true); });
    $("tr-list").addEventListener("click", function (e) { var b = e.target.closest && e.target.closest(".tr-mark"); if (b) toggleMark(b); });
    if ($("tr-marks-clear")) $("tr-marks-clear").addEventListener("click", function () { var code = $("tr-lang").value; marks[code] = []; saveMarks(code); draw(false); });
    document.querySelectorAll(".tr-sum button[data-lang]").forEach(function (b) {      // (14.5: buttons only; <html> has data-lang too, and any click there emptied the language)
      b.addEventListener("click", function () { $("tr-lang").value = b.getAttribute("data-lang"); if ($("tr-src")) $("tr-src").value = "addon"; load(); $("look").scrollIntoView(); $("tr-q").focus(); });
    });
    load();
  });
})();
