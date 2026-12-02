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
