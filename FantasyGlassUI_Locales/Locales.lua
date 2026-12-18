-- Part of Fantasy Glass UI, kept in a third folder that the game loads only for players who use
-- the add-on in a language other than English. The main add-on shares its table as the global
-- FantasyGlassUI; the translations hang off that.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.locales) ~= "table" then return end

-- Translations for Fantasy Glass UI.
--
-- Eight base languages are included, with regional Spanish and Portuguese aliases.
-- Pass 116 extends the Nexus label catalog; untranslated text falls back to English.
-- Translation drafts require native-speaker review and in-client font/layout testing.
--
-- How to add or improve a language:
--   1. In the game, type  /fgui strings  to get every label the add-on has shown so far, already laid
--      out as a table like the ones below. (Open the options tabs first so their labels are included.)
--   2. Paste it here, change "xxXX" to your language code (deDE, frFR, esES, ruRU, koKR, zhCN ...),
--      and fill in the right-hand side of each line. Lines you leave empty stay in English.
--   3. Chat messages are in the list too. Keep any %s or %d in them: that is where a value goes.

-- (15.7) Each language is in its own file now, Locales_<code>.lua (deDE, frFR, esES, ruRU, ptBR, itIT, koKR,
-- zhCN), listed in FantasyGlassUI_Locales.toc. Latin American Spanish and European Portuguese share the esES and ptBR
-- tables (set in those files).
