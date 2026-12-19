-- (16.0, batch B) The words of the look and the Signature designs (FantasyGlassUI/Signature16.lua, SignatureThemes16.lua
-- and their settings), in every language. Only where a language has no line for them yet.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.locales) ~= "table" then return end

do
    local t = ns.locales.deDE
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "Signatur-Teile an den Spielfenstern" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "Minikartenring in den Farben des Designs" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "Signatur-Tagesversionen bei Tag" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "Signatur-Designs in hohem Kontrast" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "Ruhige Signatur-Designs" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "Startbild, AFK und Screenshot-Rahmen im Design" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "Ein ruhiger Moment beim Stufenaufstieg" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "Leise Klänge je Design" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "Zonenstimmung: leichte Tönung je Ort" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "Accountdesign für neue Charaktere" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "Mit einem Signatur-Design tragen die Fenster des Spiels, Tooltips, die Weltkarte und das Zauberbuch seine Ecken und eine Trennlinie am oberen und unteren Rand, wo das Add-on sie bereits gestaltet. Nur Bilder: Nichts wird verschoben oder in der Größe geändert." end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "Mit einem Signatur-Design nimmt der Ring der runden oder rautenförmigen Minikarte den zweiten Akzent des Designs an und ihre Kompasssterne sein Glanzlicht." end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "Jedes Signatur-Design hat eine Tagesversion mit hellen Flächen und dunkler Schrift. Damit wird sie nach der Spieluhr von 6:00 bis 18:00 getragen, nachts das Design selbst. Dein gewähltes Design bleibt gewählt. Nie im Kampf neu gezeichnet." end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "Jedes Signatur-Design hat eine kontrastreiche Version: dieselben Formen und Bilder, fast schwarze Flächen, ein heller Rand und weiße Schrift. Damit wird sie anstelle deines gewählten Designs getragen." end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "Signatur-Designs behalten ihre Formen, aber Ränder und Leuchten bleiben auf einer niedrigen Stärke, egal was der Starcut-Regler sagt, und ihre pulsierenden Sterne und Funken halten still." end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "Das Startbild, der AFK-Bildschirm und der Screenshot-Rahmen tragen die Ecken und Trennlinie des Signatur-Designs, und das Startbild nennt das Design." end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "Wenn du eine Stufe aufsteigst, zeigt sich oben am Bildschirm vier Sekunden lang eine kleine Karte mit dem Stern des Designs und deiner neuen Stufe. Kein Ton; mit Weniger Bewegung blendet sie nicht." end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "Klicks und das Öffnen und Schließen von Fenstern mit einem leisen Klang des Spiels selbst, je Signatur-Design ein anderer Satz. Aus: die üblichen Klänge." end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "Flächen werden in Städten und Gasthäusern ganz leicht wärmer, in Dungeons kühler, in Schlachtzügen violett und in Schlachtfeldern und Arenen rötlich. Jede Farbe behält ihre Helligkeit, die Schrift liest sich also genau wie zuvor. Ändert sich nach einem Kampf." end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "Ein Charakter ohne eigenes Design beginnt im Accountdesign (Dies zum Accountdesign machen, unter Signatur-Designs) und behält es ab dann als eigenes, sodass jeder Charakter trotzdem ein anderes wählen kann." end
        if t["Signature designs"] == nil then t["Signature designs"] = "Signatur-Designs" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "Eigenes Design mischen" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "Designkarte zeigen" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "Warum sieht das falsch aus?" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "Dies zum Accountdesign machen" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "Porträt: mein Rahmen" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "Porträt: Ziel" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "Porträt: Fokus" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "Porträt: Gruppe, Boss und Arena" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "Größe des scrollenden Kampftexts" end
        if t["As the general setting"] == nil then t["As the general setting"] = "Wie die allgemeine Einstellung" end
        if t["Design emblem"] == nil then t["Design emblem"] = "Design-Emblem" end
        if t["As the game has it"] == nil then t["As the game has it"] = "Wie im Spiel" end
        if t["Small"] == nil then t["Small"] = "Klein" end
        if t["Medium"] == nil then t["Medium"] = "Mittel" end
        if t["Large"] == nil then t["Large"] = "Groß" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "Ränder aus einem Signatur-Design, Leisten aus einem anderen, Ecken aus einem dritten und die Farben eines davon oder deines aktuellen Designs. Unter einem Namen gespeichert, steht es bei deinen eigenen Designs. Auch /fgui theme mix." end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "Dein aktuelles Design auf einer Karte in seinen eigenen Farben: Name, Familie, Farben mit Codes und sein Teilcode, bereit für einen Screenshot. Code kopieren gibt den Code für Discord. Auch /fgui theme card." end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "Listet die Teile, die noch wie im Spiel aussehen, und was die Signatur-Bilder fernhält, jeweils mit dem Schalter, der sie gestaltet. Klicke eine Zeile, um zu diesem Schalter zu gehen. Auch /fgui theme lookoff." end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "Speichert dein aktuelles Design als Accountdesign. Mit „Accountdesign für neue Charaktere“ beginnt ein Charakter ohne eigenes Design darin. Auch /fgui theme account." end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "Das Porträt auf deinem Rahmen und dem deines Begleiters: wie die allgemeine Einstellung, ein 3D-Modell, ein 2D-Bild, dein Klassenemblem oder das Emblem des Signatur-Designs (sein Stern im Akzent)." end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "Das Porträt auf dem Rahmen deines Ziels und dessen Ziels, getrennt von den anderen." end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "Das Porträt auf deinem Fokusrahmen und dem seines Ziels, getrennt von den anderen." end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "Die Porträts auf Gruppen-, Boss- und Arenarahmen, getrennt von den anderen." end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "Die Größe des scrollenden Kampftexts des Spiels, in seiner Schrift (mit „Kampftext in meiner Schrift“ die des Designs). Wie im Spiel: unverändert bis zu einem /reload." end
        if t["Well done."] == nil then t["Well done."] = "Gut gemacht." end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s ist jetzt das Accountdesign. Charaktere ohne eigenes Design beginnen darin, wenn „Accountdesign für neue Charaktere“ an ist." end
        if t["Party frames"] == nil then t["Party frames"] = "Gruppenrahmen" end
        if t["Raid frames"] == nil then t["Raid frames"] = "Schlachtzugsrahmen" end
        if t["Unit frames"] == nil then t["Unit frames"] = "Einheitenrahmen" end
        if t["The game's windows"] == nil then t["The game's windows"] = "Die Fenster des Spiels" end
        if t["Experience bar"] == nil then t["Experience bar"] = "Erfahrungsleiste" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "Atem- und Erschöpfungsleisten" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "Signatur-Bilder" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "Scheiben und Trennlinien" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "Noch im Aussehen des Spiels." end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "Signatur-Bilder stehen auf Manuell: Stattdessen werden deine Starcut-Einstellungen gezeigt." end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "Signatur-Bilder stehen auf Minimal: Nur die schlichtesten Teile erscheinen." end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "Das kontrastreiche Design verbirgt die Bilder des Designs. Schalte die eigene kontrastreiche Version des Designs ein." end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "Farbsehen-Farben sind an: Die Bilder des Designs treten zurück." end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "Kontrastreiches Starcut ist an: Die Bilder des Designs treten zurück." end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "Designdetails sind aus: keine Scheiben, Trennlinien oder Himmelsteile." end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "Die Fenster und Tooltips des Spiels tragen die Teile des Designs nicht." end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "Starcut ist aus, daher behalten Fenster und Rahmen eckige Ecken." end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "Klick: die Einstellung öffnen, die es gestaltet." end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "Alles trägt das Design." end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "Warum das falsch aussieht" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "Teile, die noch wie im Spiel aussehen, und der Schalter, der sie gestaltet." end
        if t["Panel"] == nil then t["Panel"] = "Fläche" end
        if t["Plate"] == nil then t["Plate"] = "Platte" end
        if t["Rim"] == nil then t["Rim"] = "Rand" end
        if t["Accent"] == nil then t["Accent"] = "Akzent" end
        if t["Words"] == nil then t["Words"] = "Schrift" end
        if t["Second accent"] == nil then t["Second accent"] = "Zweiter Akzent" end
        if t["Share code"] == nil then t["Share code"] = "Teilcode" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "Design-Mischer" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "Klicken, um einen Teil zu ändern, Rechtsklick für zurück." end
        if t["Rims"] == nil then t["Rims"] = "Ränder" end
        if t["Bars"] == nil then t["Bars"] = "Leisten" end
        if t["Corners"] == nil then t["Corners"] = "Ecken" end
        if t["Colours"] == nil then t["Colours"] = "Farben" end
        if t["Name"] == nil then t["Name"] = "Name" end
        if t["Save and wear"] == nil then t["Save and wear"] = "Speichern und tragen" end
        if t["Delete this name"] == nil then t["Delete this name"] = "Diesen Namen löschen" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "Gib dem Design zuerst einen Namen (bis zu 32 Zeichen)." end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "Diese Mischung kann nicht gespeichert werden: Wähle für jeden Teil ein Design." end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s steht jetzt bei deinen eigenen Designs." end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s ist entfernt." end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "Kein Design mit diesem Namen." end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "Deine eigene Mischung aus Signatur-Designs." end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "Violettes Glas mit geschliffenen Edelsteinfacetten." end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "Grünes Jadeglas mit sanftem, milchigem Licht." end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "Rauchiges Bernsteinglas mit warmen, polierten Kanten." end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "Tiefrotes Glas mit juwelenhellen Kanten." end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "Blassgraublaues Glas mit mondhellem Schimmer." end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "Violett gebundene Folianten, Eichenregale und runenverziertes Messing." end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "Bereifter Stahl mit kalten Nieten." end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "Polierte Goldplatten mit sonnengeätzten Runen." end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "Dunkelrote Rinde mit dornigen Blattschnitzereien." end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "Vom Meer geschliffener Stein mit grüner Einlegearbeit." end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "Ein dämmriger Himmel, den ein hell geschweifter Komet kreuzt." end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "Ein silberner Mond, der über einer ruhigen Nacht aufgeht." end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "Eine magentafarbene Nacht, umringt von den Zeichen des Himmels." end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "Blaue Dämmerung über dem Meer mit wogendem Licht." end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "Ein grüner Nachthimmel über stillen Wäldern." end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "violettes Glas, Edelsteinfacetten" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "grüne Jade, milchiges Licht" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "rauchiges Bernsteinglas" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "tiefrotes Glas, helle Kanten" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "graublaues Glas, mondheller Schimmer" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "violette Folianten und Messingrunen" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "bereifter Stahl und Nieten" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "poliertes Gold, Sonnenrunen" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "dunkelrote Rinde, Dornen" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "meergeschliffener Stein, grüne Einlage" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "dämmriger Himmel, heller Komet" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "silberner Mond, ruhige Nacht" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "Magentanacht, Sternzeichen" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "blaue Dämmerung über dem Meer" end
        if t["green night over forests"] == nil then t["green night over forests"] = "grüne Nacht über Wäldern" end
    end
end
do
    local t = ns.locales.frFR
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "Pièces Signature sur les fenêtres du jeu" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "Anneau de la minicarte aux couleurs du design" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "Versions de jour Signature le jour" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "Designs Signature en contraste élevé" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "Designs Signature calmes" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "Écran d'accueil, ABS et cadre de capture dans le design" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "Un moment calme à la montée de niveau" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "Sons discrets par design" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "Ambiances de zone : une légère teinte selon le lieu" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "Thème du compte pour les nouveaux personnages" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "Avec un design Signature, les fenêtres du jeu, les infobulles, la carte du monde et le grimoire portent ses coins et un séparateur le long de leurs bords haut et bas, là où l'add-on les habille déjà. Seulement des images : rien n'est déplacé ni redimensionné." end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "Avec un design Signature, l'anneau de la minicarte ronde ou en losange prend le second accent du design et ses étoiles de boussole sa lumière." end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "Chaque design Signature a une version de jour aux panneaux clairs et aux mots sombres. Activée, elle est portée de 6 h à 18 h selon l'horloge du jeu, et le design lui-même la nuit. Le design choisi reste choisi. Jamais redessiné en combat." end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "Chaque design Signature a une version à contraste élevé : mêmes formes et images, panneaux presque noirs, bord clair et mots blancs. Activée, elle est portée à la place du design choisi." end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "Les designs Signature gardent leurs formes, mais bords et lueurs restent à une faible intensité quoi que dise le curseur Starcut, et leurs étoiles et étincelles ne bougent plus." end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "L'écran d'accueil, l'écran ABS et le cadre de capture portent les coins et le séparateur du design Signature, et l'écran d'accueil indique le design." end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "Quand vous gagnez un niveau, une petite carte avec l'étoile du design et votre nouveau niveau s'affiche quatre secondes en haut de l'écran. Sans son ; avec Réduire les animations, pas de fondu." end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "Clics et ouverture et fermeture des fenêtres avec un son discret du jeu, un jeu différent pour chaque design Signature. Désactivé : les sons habituels." end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "Les panneaux tirent très légèrement vers le chaud en ville et à l'auberge, le froid en donjon, le violet en raid et le rouge en champ de bataille et en arène. Chaque couleur garde sa luminosité : les mots se lisent comme avant. Change après un combat." end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "Un personnage sans thème à lui commence avec le thème du compte (Faire de ce thème celui du compte, sous Designs Signature) et le garde ensuite comme le sien ; chaque personnage peut toujours en choisir un autre." end
        if t["Signature designs"] == nil then t["Signature designs"] = "Designs Signature" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "Mélanger votre propre design" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "Afficher la carte du thème" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "Pourquoi l'aspect cloche-t-il ?" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "Faire de ce thème celui du compte" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "Portrait : mon cadre" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "Portrait : cible" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "Portrait : focalisation" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "Portrait : groupe, boss et arène" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "Taille du texte de combat défilant" end
        if t["As the general setting"] == nil then t["As the general setting"] = "Comme le réglage général" end
        if t["Design emblem"] == nil then t["Design emblem"] = "Emblème du design" end
        if t["As the game has it"] == nil then t["As the game has it"] = "Comme le jeu" end
        if t["Small"] == nil then t["Small"] = "Petit" end
        if t["Medium"] == nil then t["Medium"] = "Moyen" end
        if t["Large"] == nil then t["Large"] = "Grand" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "Les bords d'un design Signature, les barres d'un autre, les coins d'un troisième et les couleurs de l'un d'eux ou de votre thème actuel. Enregistré sous un nom, il rejoint vos propres thèmes. Aussi /fgui theme mix." end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "Le thème que vous portez sur une carte à ses couleurs : nom, famille, couleurs avec leurs codes et son code de partage, prêt pour une capture. Copier le code donne le code pour Discord. Aussi /fgui theme card." end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "Liste les parties encore à l'aspect du jeu, et ce qui écarte les images Signature, chacune avec l'interrupteur qui la stylise. Cliquez une ligne pour aller à cet interrupteur. Aussi /fgui theme lookoff." end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "Garde le thème que vous portez comme thème du compte. Avec « Thème du compte pour les nouveaux personnages », un personnage sans thème à lui commence avec. Aussi /fgui theme account." end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "Le portrait de votre cadre et de celui de votre familier : comme le réglage général, un modèle 3D, une image 2D, votre emblème de classe ou l'emblème du design Signature (son étoile, dans l'accent)." end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "Le portrait du cadre de votre cible et de sa cible, à part des autres." end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "Le portrait de votre cadre de focalisation et de sa cible, à part des autres." end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "Les portraits des cadres de groupe, de boss et d'arène, à part des autres." end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "La taille du texte de combat défilant du jeu, dans sa police (avec « Texte de combat dans ma police », celle du design). Comme le jeu : inchangé jusqu'à un /reload." end
        if t["Well done."] == nil then t["Well done."] = "Bravo." end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s est maintenant le thème du compte. Les personnages sans thème à eux commencent avec lorsque « Thème du compte pour les nouveaux personnages » est activé." end
        if t["Party frames"] == nil then t["Party frames"] = "Cadres de groupe" end
        if t["Raid frames"] == nil then t["Raid frames"] = "Cadres de raid" end
        if t["Unit frames"] == nil then t["Unit frames"] = "Cadres d'unité" end
        if t["The game's windows"] == nil then t["The game's windows"] = "Les fenêtres du jeu" end
        if t["Experience bar"] == nil then t["Experience bar"] = "Barre d'expérience" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "Barres de souffle et de fatigue" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "Images Signature" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "Vitres et séparateurs" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "Encore à l'aspect du jeu." end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "Les images Signature sont en Manuel : vos choix Starcut s'affichent à la place." end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "Les images Signature sont en Minimal : seules les pièces les plus simples s'affichent." end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "Le thème à contraste élevé masque les images du design. Activez la version à contraste élevé du design." end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "Les couleurs de vision des couleurs sont activées : les images du design s'effacent." end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "Starcut à contraste élevé est activé : les images du design s'effacent." end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "Les détails du thème sont désactivés : pas de vitres, séparateurs ni pièces de ciel." end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "Les fenêtres et infobulles du jeu ne portent pas les pièces du design." end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "Starcut est désactivé : fenêtres et cadres gardent des coins carrés." end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "Clic : ouvrir le réglage qui le stylise." end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "Tout porte le thème." end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "Pourquoi l'aspect cloche" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "Les parties encore à l'aspect du jeu, et l'interrupteur qui stylise chacune." end
        if t["Panel"] == nil then t["Panel"] = "Panneau" end
        if t["Plate"] == nil then t["Plate"] = "Plaque" end
        if t["Rim"] == nil then t["Rim"] = "Bord" end
        if t["Accent"] == nil then t["Accent"] = "Accent" end
        if t["Words"] == nil then t["Words"] = "Mots" end
        if t["Second accent"] == nil then t["Second accent"] = "Second accent" end
        if t["Share code"] == nil then t["Share code"] = "Code de partage" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "Mélangeur de designs" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "Cliquez pour changer une partie, clic droit pour revenir." end
        if t["Rims"] == nil then t["Rims"] = "Bords" end
        if t["Bars"] == nil then t["Bars"] = "Barres" end
        if t["Corners"] == nil then t["Corners"] = "Coins" end
        if t["Colours"] == nil then t["Colours"] = "Couleurs" end
        if t["Name"] == nil then t["Name"] = "Nom" end
        if t["Save and wear"] == nil then t["Save and wear"] = "Enregistrer et porter" end
        if t["Delete this name"] == nil then t["Delete this name"] = "Supprimer ce nom" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "Donnez d'abord un nom au design (32 lettres au plus)." end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "Ce mélange ne peut pas être gardé : choisissez un design pour chaque partie." end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s est gardé avec vos propres thèmes." end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s a été supprimé." end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "Aucun thème de ce nom." end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "Votre propre mélange de designs Signature." end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "Verre violet aux facettes de gemme taillée." end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "Verre de jade vert à la douce lumière laiteuse." end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "Verre ambré fumé aux bords polis et chauds." end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "Verre rouge profond aux bords éclatants comme des joyaux." end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "Verre gris-bleu pâle au reflet de clair de lune." end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "Grimoires reliés de violet, étagères de chêne et laiton gravé de runes." end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "Acier givré aux rivets froids." end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "Plaques d'or bruni aux runes gravées de soleil." end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "Écorce rouge sombre aux feuilles épineuses sculptées." end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "Pierre usée par la mer aux incrustations vertes." end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "Un ciel crépusculaire traversé par une comète à la queue brillante." end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "Une lune d'argent se levant sur une nuit calme." end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "Une nuit magenta cerclée des signes du ciel." end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "Crépuscule bleu sur la mer à la lumière ondoyante." end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "Un ciel nocturne vert au-dessus de forêts paisibles." end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "verre violet, facettes de gemme" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "jade vert, lumière laiteuse" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "verre ambré fumé" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "verre rouge profond, bords éclatants" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "verre gris-bleu, reflet lunaire" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "grimoires violets et runes de laiton" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "acier givré et rivets" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "or bruni, runes solaires" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "écorce rouge sombre, épines" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "pierre usée par la mer, incrustation verte" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "ciel crépusculaire, comète brillante" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "lune d'argent, nuit calme" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "nuit magenta, signes du zodiaque" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "crépuscule bleu sur la mer" end
        if t["green night over forests"] == nil then t["green night over forests"] = "nuit verte sur les forêts" end
    end
end
do
    local t = ns.locales.esES
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "Piezas Signature en las ventanas del juego" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "Anillo del minimapa con los colores del diseño" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "Versiones de día Signature de día" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "Diseños Signature en alto contraste" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "Diseños Signature tranquilos" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "Pantalla de inicio, AUS y marco de captura en el diseño" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "Un momento tranquilo al subir de nivel" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "Sonidos suaves por diseño" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "Ambientes de zona: un ligero tinte según el lugar" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "Tema de la cuenta para personajes nuevos" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "Con un diseño Signature, las ventanas del juego, los tooltips, el mapa del mundo y el libro de hechizos llevan sus esquinas y un separador en sus bordes superior e inferior, donde el accesorio ya los viste. Solo imágenes: nada se mueve ni cambia de tamaño." end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "Con un diseño Signature, el anillo del minimapa redondo o en rombo toma el segundo acento del diseño y sus estrellas de brújula su brillo." end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "Cada diseño Signature tiene una versión de día con paneles claros y letras oscuras. Con esto activado se lleva de 6:00 a 18:00 según el reloj del juego, y el diseño mismo de noche. El diseño elegido sigue elegido. Nunca se redibuja en combate." end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "Cada diseño Signature tiene una versión de alto contraste: las mismas formas e imágenes, paneles casi negros, un borde brillante y letras blancas. Con esto activado se lleva en lugar del diseño elegido." end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "Los diseños Signature conservan sus formas, pero bordes y brillos quedan a una intensidad baja diga lo que diga el control de Starcut, y sus estrellas y destellos se quedan quietos." end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "La pantalla de inicio, la pantalla de ausente y el marco de captura llevan las esquinas y el separador del diseño Signature, y la de inicio dice qué diseño es." end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "Al subir de nivel, una pequeña tarjeta con la estrella del diseño y tu nuevo nivel aparece cuatro segundos arriba en la pantalla. Sin sonido; con Reducir movimiento no se desvanece." end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "Clics y ventanas que se abren y cierran con un sonido suave del propio juego, un conjunto distinto para cada diseño Signature. Desactivado: los sonidos de siempre." end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "Los paneles se vuelven muy ligeramente cálidos en ciudades y posadas, fríos en mazmorras, violetas en bandas y rojos en campos de batalla y arenas. Cada color conserva su luminosidad, así que las letras se leen igual que antes. Cambia tras un combate." end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "Un personaje sin tema propio empieza con el tema de la cuenta (Hacer de este el tema de la cuenta, en Diseños Signature) y lo conserva como suyo desde entonces, así que cada personaje puede elegir otro." end
        if t["Signature designs"] == nil then t["Signature designs"] = "Diseños Signature" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "Mezclar tu propio diseño" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "Mostrar la tarjeta del tema" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "¿Por qué se ve raro?" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "Hacer de este el tema de la cuenta" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "Retrato: mi marco" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "Retrato: objetivo" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "Retrato: foco" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "Retrato: grupo, jefe y arena" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "Tamaño del texto de combate" end
        if t["As the general setting"] == nil then t["As the general setting"] = "Como el ajuste general" end
        if t["Design emblem"] == nil then t["Design emblem"] = "Emblema del diseño" end
        if t["As the game has it"] == nil then t["As the game has it"] = "Como lo tiene el juego" end
        if t["Small"] == nil then t["Small"] = "Pequeño" end
        if t["Medium"] == nil then t["Medium"] = "Mediano" end
        if t["Large"] == nil then t["Large"] = "Grande" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "Bordes de un diseño Signature, barras de otro, esquinas de un tercero y los colores de cualquiera de ellos o del tema que llevas. Guardado con un nombre, aparece con tus propios temas. También /fgui theme mix." end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "El tema que llevas en una tarjeta con sus propios colores: nombre, familia, colores con sus códigos y su código para compartir, listo para una captura. Copiar código da el código para Discord. También /fgui theme card." end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "Enumera las partes que aún tienen el aspecto del juego y lo que aparta las imágenes Signature, cada una con el interruptor que la estiliza. Haz clic en una línea para ir a ese interruptor. También /fgui theme lookoff." end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "Guarda el tema que llevas como tema de la cuenta. Con «Tema de la cuenta para personajes nuevos» activado, un personaje sin tema propio empieza con él. También /fgui theme account." end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "El retrato de tu marco y el de tu mascota: como el ajuste general, un modelo 3D, una imagen 2D, tu emblema de clase o el emblema del diseño Signature (su estrella, en el acento)." end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "El retrato del marco de tu objetivo y del suyo, aparte de los demás." end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "El retrato de tu marco de foco y el de su objetivo, aparte de los demás." end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "Los retratos de los marcos de grupo, jefe y arena, aparte de los demás." end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "El tamaño del texto de combate del juego, en su letra (con «Texto de combate con mi letra», la del diseño). Como lo tiene el juego: sin cambios hasta un /reload." end
        if t["Well done."] == nil then t["Well done."] = "Bien hecho." end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s es ahora el tema de la cuenta. Los personajes sin tema propio empiezan con él cuando «Tema de la cuenta para personajes nuevos» está activado." end
        if t["Party frames"] == nil then t["Party frames"] = "Marcos de grupo" end
        if t["Raid frames"] == nil then t["Raid frames"] = "Marcos de banda" end
        if t["Unit frames"] == nil then t["Unit frames"] = "Marcos de unidad" end
        if t["The game's windows"] == nil then t["The game's windows"] = "Las ventanas del juego" end
        if t["Experience bar"] == nil then t["Experience bar"] = "Barra de experiencia" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "Barras de respiración y fatiga" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "Imágenes Signature" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "Paneles y separadores" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "Aún con el aspecto del juego." end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "Las imágenes Signature están en Manual: se muestran tus elecciones de Starcut." end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "Las imágenes Signature están en Mínimo: solo se ven las piezas más sencillas." end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "El tema de alto contraste oculta las imágenes del diseño. Activa la versión de alto contraste del propio diseño." end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "Los colores de visión del color están activados: las imágenes del diseño se apartan." end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "Starcut de alto contraste está activado: las imágenes del diseño se apartan." end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "Los detalles del tema están desactivados: sin paneles, separadores ni piezas de cielo." end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "Las ventanas y tooltips del juego no llevan las piezas del diseño." end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "Starcut está desactivado, así que ventanas y marcos conservan esquinas rectas." end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "Clic: abrir el ajuste que lo estiliza." end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "Todo lleva el tema." end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "Por qué se ve raro" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "Partes que aún tienen el aspecto del juego y el interruptor que estiliza cada una." end
        if t["Panel"] == nil then t["Panel"] = "Panel" end
        if t["Plate"] == nil then t["Plate"] = "Placa" end
        if t["Rim"] == nil then t["Rim"] = "Borde" end
        if t["Accent"] == nil then t["Accent"] = "Acento" end
        if t["Words"] == nil then t["Words"] = "Letras" end
        if t["Second accent"] == nil then t["Second accent"] = "Segundo acento" end
        if t["Share code"] == nil then t["Share code"] = "Código para compartir" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "Mezclador de diseños" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "Haz clic para cambiar una parte, clic derecho para volver." end
        if t["Rims"] == nil then t["Rims"] = "Bordes" end
        if t["Bars"] == nil then t["Bars"] = "Barras" end
        if t["Corners"] == nil then t["Corners"] = "Esquinas" end
        if t["Colours"] == nil then t["Colours"] = "Colores" end
        if t["Name"] == nil then t["Name"] = "Nombre" end
        if t["Save and wear"] == nil then t["Save and wear"] = "Guardar y llevar" end
        if t["Delete this name"] == nil then t["Delete this name"] = "Borrar este nombre" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "Primero dale un nombre al diseño (hasta 32 letras)." end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "Esa mezcla no se puede guardar: elige un diseño para cada parte." end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s se guarda con tus propios temas." end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s se ha borrado." end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "No hay ningún tema con ese nombre." end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "Tu propia mezcla de diseños Signature." end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "Cristal violeta con facetas de gema tallada." end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "Cristal de jade verde con una suave luz lechosa." end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "Cristal ámbar ahumado con cantos pulidos y cálidos." end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "Cristal rojo intenso con cantos brillantes como joyas." end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "Cristal gris azulado pálido con un brillo de luna." end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "Tomos encuadernados en violeta, estantes de roble y latón tallado con runas." end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "Acero escarchado con remaches fríos." end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "Placas de oro bruñido con runas grabadas por el sol." end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "Corteza rojo oscuro con tallas de hojas espinosas." end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "Piedra gastada por el mar con incrustaciones verdes." end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "Un cielo crepuscular cruzado por un cometa de cola brillante." end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "Una luna plateada que se alza sobre una noche tranquila." end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "Una noche magenta rodeada de los signos del cielo." end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "Anochecer azul sobre el mar con luz ondulante." end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "Un cielo nocturno verde sobre bosques tranquilos." end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "cristal violeta, facetas de gema" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "jade verde, luz lechosa" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "cristal ámbar ahumado" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "cristal rojo intenso, cantos brillantes" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "cristal gris azulado, brillo de luna" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "tomos violetas y runas de latón" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "acero escarchado y remaches" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "oro bruñido, runas solares" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "corteza rojo oscuro, espinas" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "piedra gastada por el mar, incrustación verde" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "cielo crepuscular, cometa brillante" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "luna plateada, noche tranquila" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "noche magenta, signos del zodíaco" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "anochecer azul sobre el mar" end
        if t["green night over forests"] == nil then t["green night over forests"] = "noche verde sobre los bosques" end
    end
end
do
    local t = ns.locales.ruRU
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "Детали Signature на окнах игры" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "Кольцо миникарты в цветах дизайна" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "Дневные версии Signature днём" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "Дизайны Signature в высоком контрасте" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "Спокойные дизайны Signature" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "Заставка, экран AFK и рамка скриншота в дизайне" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "Тихий момент при новом уровне" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "Тихие звуки для каждого дизайна" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "Настроение зоны: лёгкий оттенок по месту" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "Тема аккаунта для новых персонажей" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "С дизайном Signature окна игры, подсказки, карта мира и книга заклинаний получают его уголки и разделитель по верхнему и нижнему краю там, где аддон уже их оформляет. Только картинки: ничего не сдвигается и не меняет размер." end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "С дизайном Signature кольцо круглой или ромбовидной миникарты получает второй акцент дизайна, а звёзды компаса — его блик." end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "У каждого дизайна Signature есть дневная версия: светлые панели и тёмный текст. Когда включено, она действует с 6:00 до 18:00 по часам игры, а ночью — сам дизайн. Выбранный дизайн остаётся выбранным. В бою не перерисовывается." end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "У каждого дизайна Signature есть высококонтрастная версия: те же формы и картинки, почти чёрные панели, яркий край и белый текст. Когда включено, она заменяет выбранный дизайн." end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "Дизайны Signature сохраняют формы, но края и свечение остаются на одной низкой силе, что бы ни показывал ползунок Starcut, а мерцающие звёзды и искры замирают." end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "Заставка, экран AFK и рамка скриншота получают уголки и разделитель дизайна Signature, а заставка называет дизайн." end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "При новом уровне вверху экрана на четыре секунды появляется маленькая карточка со звездой дизайна и новым уровнем. Без звука; при «Меньше движения» без затухания." end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "Щелчки, открытие и закрытие окон — тихими звуками самой игры, свой набор для каждого дизайна Signature. Выключено: обычные звуки." end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "Панели чуть теплеют в городах и тавернах, холодеют в подземельях, становятся фиолетовыми в рейдах и красноватыми на полях боя и аренах. Каждый цвет сохраняет яркость, поэтому текст читается как прежде. Меняется после боя." end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "Персонаж без своей темы начинает с темы аккаунта («Сделать темой аккаунта» в разделе «Дизайны Signature») и дальше хранит её как свою, так что каждый может выбрать другую." end
        if t["Signature designs"] == nil then t["Signature designs"] = "Дизайны Signature" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "Смешать свой дизайн" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "Показать карточку темы" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "Почему выглядит не так?" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "Сделать темой аккаунта" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "Портрет: моя рамка" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "Портрет: цель" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "Портрет: фокус" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "Портрет: группа, боссы и арена" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "Размер всплывающего боевого текста" end
        if t["As the general setting"] == nil then t["As the general setting"] = "Как общая настройка" end
        if t["Design emblem"] == nil then t["Design emblem"] = "Эмблема дизайна" end
        if t["As the game has it"] == nil then t["As the game has it"] = "Как в игре" end
        if t["Small"] == nil then t["Small"] = "Маленький" end
        if t["Medium"] == nil then t["Medium"] = "Средний" end
        if t["Large"] == nil then t["Large"] = "Большой" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "Края из одного дизайна Signature, полосы из другого, уголки из третьего и цвета любого из них или текущей темы. Сохранённый под именем, он появится среди ваших тем. Также /fgui theme mix." end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "Текущая тема на карточке её цветов: название, семейство, цвета с кодами и код для обмена — готово для скриншота. «Копировать код» даёт код для Discord. Также /fgui theme card." end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "Показывает части, которые ещё выглядят как в игре, и что не даёт показать картинки Signature, — каждую с переключателем, который её оформляет. Щёлкните строку, чтобы перейти к нему. Также /fgui theme lookoff." end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "Сохраняет текущую тему как тему аккаунта. При включённой «Тема аккаунта для новых персонажей» персонаж без своей темы начинает с неё. Также /fgui theme account." end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "Портрет на вашей рамке и рамке питомца: как общая настройка, 3D-модель, 2D-картинка, эмблема класса или эмблема дизайна Signature (его звезда в цвете акцента)." end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "Портрет на рамке цели и её цели, отдельно от остальных." end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "Портрет на рамке фокуса и её цели, отдельно от остальных." end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "Портреты на рамках группы, боссов и арены, отдельно от остальных." end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "Размер всплывающего боевого текста игры в его шрифте (с «Боевой текст моим шрифтом» — шрифт дизайна). Как в игре: без изменений до /reload." end
        if t["Well done."] == nil then t["Well done."] = "Отлично." end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s теперь тема аккаунта. Персонажи без своей темы начинают с неё, когда включена «Тема аккаунта для новых персонажей»." end
        if t["Party frames"] == nil then t["Party frames"] = "Рамки группы" end
        if t["Raid frames"] == nil then t["Raid frames"] = "Рамки рейда" end
        if t["Unit frames"] == nil then t["Unit frames"] = "Рамки юнитов" end
        if t["The game's windows"] == nil then t["The game's windows"] = "Окна игры" end
        if t["Experience bar"] == nil then t["Experience bar"] = "Полоса опыта" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "Полосы дыхания и усталости" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "Картинки Signature" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "Стёкла и разделители" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "Всё ещё в виде самой игры." end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "Картинки Signature в режиме «Вручную»: вместо них показан ваш выбор Starcut." end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "Картинки Signature в режиме «Минимум»: видны только самые простые детали." end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "Высококонтрастная тема скрывает картинки дизайна. Включите собственную высококонтрастную версию дизайна." end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "Включены цвета для цветового зрения: картинки дизайна отходят в сторону." end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "Включён высококонтрастный Starcut: картинки дизайна отходят в сторону." end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "Детали темы выключены: нет стёкол, разделителей и небесных деталей." end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "Окна и подсказки игры не носят детали дизайна." end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "Starcut выключен, поэтому у окон и рамок прямые углы." end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "Щелчок: открыть настройку, которая это оформляет." end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "Всё оформлено темой." end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "Почему выглядит не так" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "Части, ещё выглядящие как в игре, и переключатель для каждой." end
        if t["Panel"] == nil then t["Panel"] = "Панель" end
        if t["Plate"] == nil then t["Plate"] = "Плашка" end
        if t["Rim"] == nil then t["Rim"] = "Край" end
        if t["Accent"] == nil then t["Accent"] = "Акцент" end
        if t["Words"] == nil then t["Words"] = "Текст" end
        if t["Second accent"] == nil then t["Second accent"] = "Второй акцент" end
        if t["Share code"] == nil then t["Share code"] = "Код для обмена" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "Смеситель дизайнов" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "Щелчок меняет часть, правый щелчок — назад." end
        if t["Rims"] == nil then t["Rims"] = "Края" end
        if t["Bars"] == nil then t["Bars"] = "Полосы" end
        if t["Corners"] == nil then t["Corners"] = "Уголки" end
        if t["Colours"] == nil then t["Colours"] = "Цвета" end
        if t["Name"] == nil then t["Name"] = "Имя" end
        if t["Save and wear"] == nil then t["Save and wear"] = "Сохранить и надеть" end
        if t["Delete this name"] == nil then t["Delete this name"] = "Удалить это имя" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "Сначала дайте дизайну имя (до 32 букв)." end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "Эту смесь нельзя сохранить: выберите дизайн для каждой части." end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s сохранён среди ваших тем." end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s удалён." end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "Нет темы с таким именем." end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "Ваша собственная смесь дизайнов Signature." end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "Фиолетовое стекло с гранями ограненного камня." end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "Зелёное нефритовое стекло с мягким молочным светом." end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "Дымчатое янтарное стекло с тёплыми полированными краями." end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "Тёмно-красное стекло с краями, яркими как самоцветы." end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "Бледное серо-голубое стекло с лунным отблеском." end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "Тома в фиолетовых переплётах, дубовые полки и латунь с рунами." end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "Покрытая инеем сталь с холодными заклёпками." end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "Полированное золото с выжженными солнцем рунами." end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "Тёмно-красная кора с резными колючими листьями." end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "Обточенный морем камень с зелёной инкрустацией." end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "Сумеречное небо, которое пересекает комета с ярким хвостом." end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "Серебряная луна, восходящая над тихой ночью." end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "Пурпурная ночь в кольце небесных знаков." end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "Синие сумерки над морем с переливами света." end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "Зелёное ночное небо над тихими лесами." end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "фиолетовое стекло, грани камня" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "зелёный нефрит, молочный свет" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "дымчатое янтарное стекло" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "тёмно-красное стекло, яркие края" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "серо-голубое стекло, лунный отблеск" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "фиолетовые тома и латунные руны" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "заиндевевшая сталь и заклёпки" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "полированное золото, солнечные руны" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "тёмно-красная кора, шипы" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "обточенный морем камень, зелёная инкрустация" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "сумеречное небо, яркая комета" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "серебряная луна, тихая ночь" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "пурпурная ночь, знаки зодиака" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "синие сумерки над морем" end
        if t["green night over forests"] == nil then t["green night over forests"] = "зелёная ночь над лесами" end
    end
end
do
    local t = ns.locales.ptBR
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "Peças Signature nas janelas do jogo" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "Anel do minimapa nas cores do design" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "Versões diurnas Signature de dia" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "Designs Signature em alto contraste" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "Designs Signature discretos" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "Abertura, AFK e moldura de captura no design" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "Um momento discreto ao subir de nível" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "Sons discretos por design" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "Clima da zona: um leve tom por lugar" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "Tema da conta para novos personagens" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "Com um design Signature, as janelas do jogo, as dicas, o mapa-múndi e o grimório usam seus cantos e um divisor nas bordas superior e inferior, onde o addon já os veste. Só imagens: nada é movido nem redimensionado." end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "Com um design Signature, o anel do minimapa redondo ou em losango assume o segundo destaque do design e as estrelas da bússola o seu brilho." end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "Cada design Signature tem uma versão diurna com painéis claros e letras escuras. Ativado, ela é usada das 6:00 às 18:00 pelo relógio do jogo, e o próprio design à noite. O design escolhido continua escolhido. Nunca redesenhado em combate." end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "Cada design Signature tem uma versão de alto contraste: as mesmas formas e imagens, painéis quase pretos, borda clara e letras brancas. Ativado, ela é usada no lugar do design escolhido." end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "Os designs Signature mantêm suas formas, mas bordas e brilhos ficam numa intensidade baixa seja qual for o controle do Starcut, e suas estrelas e cintilações ficam paradas." end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "A abertura, a tela de AFK e a moldura de captura usam os cantos e o divisor do design Signature, e a abertura diz qual design é." end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "Ao subir de nível, um pequeno cartão com a estrela do design e seu novo nível aparece por quatro segundos no alto da tela. Sem som; com Reduzir movimento não esmaece." end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "Cliques e janelas abrindo e fechando com um som discreto do próprio jogo, um conjunto diferente para cada design Signature. Desativado: os sons de sempre." end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "Os painéis ficam levemente quentes em cidades e estalagens, frios em masmorras, violeta em raides e vermelhos em campos de batalha e arenas. Cada cor mantém sua luminosidade, então as letras se leem como antes. Muda após um combate." end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "Um personagem sem tema próprio começa com o tema da conta (Tornar este o tema da conta, em Designs Signature) e o mantém como seu a partir daí, então cada personagem ainda pode escolher outro." end
        if t["Signature designs"] == nil then t["Signature designs"] = "Designs Signature" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "Misturar seu próprio design" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "Mostrar o cartão do tema" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "Por que isso parece estranho?" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "Tornar este o tema da conta" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "Retrato: meu quadro" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "Retrato: alvo" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "Retrato: foco" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "Retrato: grupo, chefe e arena" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "Tamanho do texto de combate" end
        if t["As the general setting"] == nil then t["As the general setting"] = "Como o ajuste geral" end
        if t["Design emblem"] == nil then t["Design emblem"] = "Emblema do design" end
        if t["As the game has it"] == nil then t["As the game has it"] = "Como o jogo tem" end
        if t["Small"] == nil then t["Small"] = "Pequeno" end
        if t["Medium"] == nil then t["Medium"] = "Médio" end
        if t["Large"] == nil then t["Large"] = "Grande" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "Bordas de um design Signature, barras de outro, cantos de um terceiro e as cores de qualquer um deles ou do tema que você usa. Salvo com um nome, aparece entre seus temas. Também /fgui theme mix." end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "O tema que você usa num cartão com suas próprias cores: nome, família, cores com seus códigos e o código de compartilhamento, pronto para captura. Copiar código dá o código para o Discord. Também /fgui theme card." end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "Lista as partes ainda com a aparência do jogo e o que afasta as imagens Signature, cada uma com o interruptor que a estiliza. Clique numa linha para ir a esse interruptor. Também /fgui theme lookoff." end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "Guarda o tema que você usa como tema da conta. Com \"Tema da conta para novos personagens\" ativado, um personagem sem tema próprio começa com ele. Também /fgui theme account." end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "O retrato no seu quadro e no do seu ajudante: como o ajuste geral, um modelo 3D, uma imagem 2D, seu emblema de classe ou o emblema do design Signature (sua estrela, no destaque)." end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "O retrato no quadro do seu alvo e do alvo dele, à parte dos outros." end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "O retrato no quadro de foco e no do alvo dele, à parte dos outros." end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "Os retratos nos quadros de grupo, chefe e arena, à parte dos outros." end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "O tamanho do texto de combate do jogo, na letra que ele usa (com \"Texto de combate na minha letra\", a do design). Como o jogo tem: sem mudança até um /reload." end
        if t["Well done."] == nil then t["Well done."] = "Muito bem." end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s agora é o tema da conta. Personagens sem tema próprio começam com ele quando \"Tema da conta para novos personagens\" está ativado." end
        if t["Party frames"] == nil then t["Party frames"] = "Quadros de grupo" end
        if t["Raid frames"] == nil then t["Raid frames"] = "Quadros de raide" end
        if t["Unit frames"] == nil then t["Unit frames"] = "Quadros de unidade" end
        if t["The game's windows"] == nil then t["The game's windows"] = "As janelas do jogo" end
        if t["Experience bar"] == nil then t["Experience bar"] = "Barra de experiência" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "Barras de fôlego e fadiga" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "Imagens Signature" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "Painéis e divisores" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "Ainda com a aparência do jogo." end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "As imagens Signature estão em Manual: suas escolhas do Starcut aparecem no lugar." end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "As imagens Signature estão em Mínimo: só as peças mais simples aparecem." end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "O tema de alto contraste esconde as imagens do design. Ative a versão de alto contraste do próprio design." end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "As cores de visão de cores estão ativadas: as imagens do design saem de cena." end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "Starcut de alto contraste está ativado: as imagens do design saem de cena." end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "Os detalhes do tema estão desativados: sem painéis, divisores ou peças de céu." end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "As janelas e dicas do jogo não usam as peças do design." end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "O Starcut está desativado, então janelas e quadros mantêm cantos retos." end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "Clique: abrir o ajuste que o estiliza." end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "Tudo usa o tema." end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "Por que parece estranho" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "Partes ainda com a aparência do jogo e o interruptor que estiliza cada uma." end
        if t["Panel"] == nil then t["Panel"] = "Painel" end
        if t["Plate"] == nil then t["Plate"] = "Placa" end
        if t["Rim"] == nil then t["Rim"] = "Borda" end
        if t["Accent"] == nil then t["Accent"] = "Destaque" end
        if t["Words"] == nil then t["Words"] = "Letras" end
        if t["Second accent"] == nil then t["Second accent"] = "Segundo destaque" end
        if t["Share code"] == nil then t["Share code"] = "Código de compartilhamento" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "Misturador de designs" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "Clique para mudar uma parte, clique direito para voltar." end
        if t["Rims"] == nil then t["Rims"] = "Bordas" end
        if t["Bars"] == nil then t["Bars"] = "Barras" end
        if t["Corners"] == nil then t["Corners"] = "Cantos" end
        if t["Colours"] == nil then t["Colours"] = "Cores" end
        if t["Name"] == nil then t["Name"] = "Nome" end
        if t["Save and wear"] == nil then t["Save and wear"] = "Salvar e usar" end
        if t["Delete this name"] == nil then t["Delete this name"] = "Excluir este nome" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "Dê primeiro um nome ao design (até 32 letras)." end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "Essa mistura não pode ser salva: escolha um design para cada parte." end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s foi guardado entre seus temas." end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s foi removido." end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "Nenhum tema com esse nome." end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "Sua própria mistura de designs Signature." end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "Vidro violeta com facetas de gema lapidada." end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "Vidro de jade verde com luz leitosa suave." end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "Vidro âmbar esfumaçado com bordas polidas e quentes." end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "Vidro vermelho profundo com bordas brilhantes como joias." end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "Vidro cinza-azulado claro com brilho de luar." end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "Tomos encadernados em violeta, estantes de carvalho e latão gravado com runas." end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "Aço coberto de geada com rebites frios." end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "Placas de ouro polido com runas gravadas pelo sol." end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "Casca vermelho-escura com entalhes de folhas espinhosas." end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "Pedra gasta pelo mar com incrustações verdes." end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "Um céu crepuscular cruzado por um cometa de cauda brilhante." end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "Uma lua prateada nascendo sobre uma noite calma." end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "Uma noite magenta cercada pelos signos do céu." end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "Crepúsculo azul sobre o mar com luz ondulante." end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "Um céu noturno verde sobre florestas tranquilas." end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "vidro violeta, facetas de gema" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "jade verde, luz leitosa" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "vidro âmbar esfumaçado" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "vidro vermelho profundo, bordas brilhantes" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "vidro cinza-azulado, brilho de luar" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "tomos violeta e runas de latão" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "aço com geada e rebites" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "ouro polido, runas solares" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "casca vermelho-escura, espinhos" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "pedra gasta pelo mar, incrustação verde" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "céu crepuscular, cometa brilhante" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "lua prateada, noite calma" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "noite magenta, signos do zodíaco" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "crepúsculo azul sobre o mar" end
        if t["green night over forests"] == nil then t["green night over forests"] = "noite verde sobre as florestas" end
    end
end
do
    local t = ns.locales.itIT
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "Pezzi Signature sulle finestre del gioco" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "Anello della minimappa nei colori del design" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "Versioni diurne Signature di giorno" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "Design Signature ad alto contrasto" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "Design Signature tranquilli" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "Schermata iniziale, AFK e cornice screenshot nel design" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "Un momento tranquillo al passaggio di livello" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "Suoni discreti per design" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "Atmosfere di zona: una leggera tinta per luogo" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "Tema dell'account per i nuovi personaggi" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "Con un design Signature, le finestre del gioco, i tooltip, la mappa del mondo e il libro degli incantesimi portano i suoi angoli e un divisore sul bordo superiore e inferiore, dove l'add-on li veste già. Solo immagini: nulla viene spostato o ridimensionato." end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "Con un design Signature, l'anello della minimappa rotonda o a rombo prende il secondo accento del design e le stelle della bussola la sua luce." end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "Ogni design Signature ha una versione diurna con pannelli chiari e scritte scure. Attivo, viene indossata dalle 6:00 alle 18:00 secondo l'orologio del gioco, e di notte il design stesso. Il design scelto resta scelto. Mai ridisegnato in combattimento." end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "Ogni design Signature ha una versione ad alto contrasto: stesse forme e immagini, pannelli quasi neri, bordo chiaro e scritte bianche. Attivo, viene indossata al posto del design scelto." end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "I design Signature mantengono le forme, ma bordi e bagliori restano a un'unica intensità bassa qualunque cosa dica il cursore Starcut, e stelle e scintille restano ferme." end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "La schermata iniziale, la schermata AFK e la cornice degli screenshot portano angoli e divisore del design Signature, e la schermata iniziale dice quale design è." end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "Quando sali di livello, una piccola scheda con la stella del design e il nuovo livello appare per quattro secondi in alto sullo schermo. Nessun suono; con Riduci movimento non sfuma." end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "Clic e finestre che si aprono e chiudono con un suono discreto del gioco stesso, un set diverso per ogni design Signature. Disattivato: i suoni soliti." end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "I pannelli virano appena verso il caldo in città e locande, il freddo nelle spedizioni, il viola nelle incursioni e il rosso in campi di battaglia e arene. Ogni colore mantiene la sua luminosità, quindi le scritte si leggono come prima. Cambia dopo un combattimento." end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "Un personaggio senza un tema proprio parte con il tema dell'account (Rendi questo il tema dell'account, in Design Signature) e da allora lo tiene come suo, così ogni personaggio può sceglierne un altro." end
        if t["Signature designs"] == nil then t["Signature designs"] = "Design Signature" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "Mescola il tuo design" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "Mostra la scheda del tema" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "Perché l'aspetto non va?" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "Rendi questo il tema dell'account" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "Ritratto: il mio riquadro" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "Ritratto: bersaglio" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "Ritratto: focus" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "Ritratto: gruppo, boss e arena" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "Dimensione del testo di combattimento" end
        if t["As the general setting"] == nil then t["As the general setting"] = "Come l'impostazione generale" end
        if t["Design emblem"] == nil then t["Design emblem"] = "Emblema del design" end
        if t["As the game has it"] == nil then t["As the game has it"] = "Come nel gioco" end
        if t["Small"] == nil then t["Small"] = "Piccolo" end
        if t["Medium"] == nil then t["Medium"] = "Medio" end
        if t["Large"] == nil then t["Large"] = "Grande" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "Bordi da un design Signature, barre da un altro, angoli da un terzo e i colori di uno di essi o del tema che indossi. Salvato con un nome, compare tra i tuoi temi. Anche /fgui theme mix." end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "Il tema che indossi su una scheda nei suoi colori: nome, famiglia, colori con i loro codici e il codice da condividere, pronto per uno screenshot. Copia codice dà il codice per Discord. Anche /fgui theme card." end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "Elenca le parti ancora con l'aspetto del gioco e ciò che tiene lontane le immagini Signature, ciascuna con l'interruttore che la stilizza. Fai clic su una riga per andare a quell'interruttore. Anche /fgui theme lookoff." end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "Salva il tema che indossi come tema dell'account. Con «Tema dell'account per i nuovi personaggi» attivo, un personaggio senza tema proprio parte con esso. Anche /fgui theme account." end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "Il ritratto sul tuo riquadro e su quello del famiglio: come l'impostazione generale, un modello 3D, un'immagine 2D, il tuo emblema di classe o l'emblema del design Signature (la sua stella, nell'accento)." end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "Il ritratto sul riquadro del bersaglio e del suo bersaglio, a parte dagli altri." end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "Il ritratto sul riquadro focus e su quello del suo bersaglio, a parte dagli altri." end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "I ritratti sui riquadri di gruppo, boss e arena, a parte dagli altri." end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "La dimensione del testo di combattimento del gioco, nel carattere che usa (con «Testo di combattimento nel mio carattere», quello del design). Come nel gioco: invariato fino a un /reload." end
        if t["Well done."] == nil then t["Well done."] = "Ben fatto." end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s è ora il tema dell'account. I personaggi senza un tema proprio partono con esso quando «Tema dell'account per i nuovi personaggi» è attivo." end
        if t["Party frames"] == nil then t["Party frames"] = "Riquadri di gruppo" end
        if t["Raid frames"] == nil then t["Raid frames"] = "Riquadri d'incursione" end
        if t["Unit frames"] == nil then t["Unit frames"] = "Riquadri delle unità" end
        if t["The game's windows"] == nil then t["The game's windows"] = "Le finestre del gioco" end
        if t["Experience bar"] == nil then t["Experience bar"] = "Barra dell'esperienza" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "Barre del respiro e della fatica" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "Immagini Signature" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "Vetri e divisori" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "Ancora con l'aspetto del gioco." end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "Le immagini Signature sono su Manuale: al loro posto si vedono le tue scelte Starcut." end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "Le immagini Signature sono su Minimo: si vedono solo i pezzi più semplici." end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "Il tema ad alto contrasto nasconde le immagini del design. Attiva la versione ad alto contrasto del design stesso." end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "I colori per la visione dei colori sono attivi: le immagini del design si fanno da parte." end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "Starcut ad alto contrasto è attivo: le immagini del design si fanno da parte." end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "I dettagli del tema sono disattivati: niente vetri, divisori o pezzi di cielo." end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "Le finestre e i tooltip del gioco non portano i pezzi del design." end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "Starcut è disattivato, quindi finestre e riquadri mantengono gli angoli squadrati." end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "Clic: apri l'impostazione che lo stilizza." end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "Tutto indossa il tema." end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "Perché l'aspetto non va" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "Parti ancora con l'aspetto del gioco e l'interruttore che stilizza ciascuna." end
        if t["Panel"] == nil then t["Panel"] = "Pannello" end
        if t["Plate"] == nil then t["Plate"] = "Placca" end
        if t["Rim"] == nil then t["Rim"] = "Bordo" end
        if t["Accent"] == nil then t["Accent"] = "Accento" end
        if t["Words"] == nil then t["Words"] = "Scritte" end
        if t["Second accent"] == nil then t["Second accent"] = "Secondo accento" end
        if t["Share code"] == nil then t["Share code"] = "Codice da condividere" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "Mixer di design" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "Fai clic per cambiare una parte, clic destro per tornare indietro." end
        if t["Rims"] == nil then t["Rims"] = "Bordi" end
        if t["Bars"] == nil then t["Bars"] = "Barre" end
        if t["Corners"] == nil then t["Corners"] = "Angoli" end
        if t["Colours"] == nil then t["Colours"] = "Colori" end
        if t["Name"] == nil then t["Name"] = "Nome" end
        if t["Save and wear"] == nil then t["Save and wear"] = "Salva e indossa" end
        if t["Delete this name"] == nil then t["Delete this name"] = "Elimina questo nome" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "Prima dai un nome al design (fino a 32 lettere)." end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "Questo mix non si può salvare: scegli un design per ogni parte." end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s è salvato tra i tuoi temi." end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s è stato eliminato." end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "Nessun tema con quel nome." end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "Il tuo mix personale di design Signature." end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "Vetro viola con sfaccettature di gemma tagliata." end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "Vetro di giada verde con una morbida luce lattea." end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "Vetro ambrato fumé con bordi lucidi e caldi." end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "Vetro rosso intenso con bordi brillanti come gioielli." end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "Vetro grigio-azzurro chiaro con un riflesso lunare." end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "Tomi rilegati in viola, scaffali di quercia e ottone inciso di rune." end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "Acciaio brinato con rivetti freddi." end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "Piastre d'oro brunito con rune incise dal sole." end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "Corteccia rosso scuro con intagli di foglie spinose." end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "Pietra levigata dal mare con intarsi verdi." end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "Un cielo crepuscolare attraversato da una cometa dalla coda luminosa." end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "Una luna d'argento che sorge su una notte calma." end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "Una notte magenta circondata dai segni del cielo." end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "Crepuscolo blu sul mare con luce increspata." end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "Un cielo notturno verde su foreste silenziose." end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "vetro viola, sfaccettature di gemma" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "giada verde, luce lattea" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "vetro ambrato fumé" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "vetro rosso intenso, bordi brillanti" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "vetro grigio-azzurro, riflesso lunare" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "tomi viola e rune d'ottone" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "acciaio brinato e rivetti" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "oro brunito, rune solari" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "corteccia rosso scuro, spine" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "pietra levigata dal mare, intarsio verde" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "cielo crepuscolare, cometa luminosa" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "luna d'argento, notte calma" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "notte magenta, segni zodiacali" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "crepuscolo blu sul mare" end
        if t["green night over forests"] == nil then t["green night over forests"] = "notte verde sulle foreste" end
    end
end
do
    local t = ns.locales.koKR
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "게임 창에 시그니처 장식" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "디자인 색상의 미니맵 테두리" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "낮에는 시그니처 낮 버전" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "고대비 시그니처 디자인" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "차분한 시그니처 디자인" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "디자인을 입은 시작 화면, 자리 비움, 스크린샷 틀" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "조용한 레벨 업 순간" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "디자인별 조용한 소리" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "지역 분위기: 장소에 따른 은은한 색조" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "새 캐릭터용 계정 테마" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "시그니처 디자인을 쓰면 게임 창, 툴팁, 세계 지도, 마법책이 그 모서리 장식과 위아래 테두리 구분선을 입습니다(애드온이 이미 꾸미는 곳). 그림만 더해지며 아무것도 옮기거나 크기를 바꾸지 않습니다." end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "시그니처 디자인을 쓰면 원형 또는 마름모 미니맵 테두리가 디자인의 보조 강조색을, 나침반 별이 디자인의 하이라이트 색을 띱니다." end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "모든 시그니처 디자인에는 밝은 패널과 어두운 글자의 낮 버전이 있습니다. 켜면 게임 시계로 6:00부터 18:00까지 낮 버전을, 밤에는 디자인 그대로를 입습니다. 고른 디자인은 그대로 유지됩니다. 전투 중에는 다시 그리지 않습니다." end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "모든 시그니처 디자인에는 고대비 버전이 있습니다. 모양과 그림은 같고 패널은 거의 검정, 테두리는 밝고 글자는 흰색입니다. 켜면 고른 디자인 대신 이 버전을 입습니다." end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "시그니처 디자인의 모양은 그대로지만, 테두리와 빛은 스타컷 슬라이더와 상관없이 낮은 세기로 고정되고 반짝이는 별과 불꽃은 멈춥니다." end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "시작 화면, 자리 비움 화면, 스크린샷 틀이 시그니처 디자인의 모서리와 구분선을 입고, 시작 화면에는 디자인 이름이 나옵니다." end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "레벨이 오르면 디자인의 별과 새 레벨이 담긴 작은 카드가 화면 위쪽에 4초간 나타납니다. 소리는 없고, 움직임 줄이기를 켜면 서서히 사라지지 않습니다." end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "클릭과 창 열기·닫기에 게임 자체의 조용한 소리를 쓰며, 시그니처 디자인마다 다른 묶음입니다. 끄면 평소 소리입니다." end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "패널이 도시와 여관에서는 아주 살짝 따뜻하게, 던전에서는 차갑게, 공격대에서는 보랏빛으로, 전장과 투기장에서는 붉게 기웁니다. 색마다 밝기는 그대로라 글자는 전과 똑같이 읽힙니다. 전투가 끝난 뒤 바뀝니다." end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "자기 테마가 없는 캐릭터는 계정 테마(시그니처 디자인의 '이 테마를 계정 테마로')로 시작하고 그 뒤로는 자기 테마로 유지하므로, 캐릭터마다 다른 테마를 고를 수 있습니다." end
        if t["Signature designs"] == nil then t["Signature designs"] = "시그니처 디자인" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "나만의 디자인 섞기" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "테마 카드 보기" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "왜 모양이 어색할까요?" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "이 테마를 계정 테마로" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "초상화: 내 프레임" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "초상화: 대상" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "초상화: 주시 대상" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "초상화: 파티, 우두머리, 투기장" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "전투 메시지 크기" end
        if t["As the general setting"] == nil then t["As the general setting"] = "일반 설정대로" end
        if t["Design emblem"] == nil then t["Design emblem"] = "디자인 문장" end
        if t["As the game has it"] == nil then t["As the game has it"] = "게임 그대로" end
        if t["Small"] == nil then t["Small"] = "작게" end
        if t["Medium"] == nil then t["Medium"] = "중간" end
        if t["Large"] == nil then t["Large"] = "크게" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "한 시그니처 디자인의 테두리, 다른 디자인의 바, 세 번째 디자인의 모서리, 그리고 그중 하나나 지금 테마의 색을 고릅니다. 이름을 붙여 저장하면 내 테마 목록에 들어갑니다. /fgui theme mix로도 됩니다." end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "지금 테마를 그 색으로 꾸민 카드에 보여 줍니다. 이름, 계열, 색과 색 코드, 공유 코드가 있어 바로 스크린샷을 찍을 수 있습니다. 코드 복사로 디스코드용 코드를 얻습니다. /fgui theme card로도 됩니다." end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "아직 게임 기본 모양인 부분과 시그니처 그림을 막는 원인을, 각각 꾸며 주는 스위치와 함께 보여 줍니다. 줄을 누르면 그 스위치로 갑니다. /fgui theme lookoff로도 됩니다." end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "지금 테마를 계정 테마로 저장합니다. '새 캐릭터용 계정 테마'를 켜면 자기 테마가 없는 캐릭터가 이 테마로 시작합니다. /fgui theme account로도 됩니다." end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "내 프레임과 소환수 프레임의 초상화: 일반 설정대로, 3D 모델, 2D 그림, 직업 문장, 시그니처 디자인 문장(강조색의 별) 중에서 고릅니다." end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "대상 프레임과 대상의 대상 프레임 초상화를 따로 정합니다." end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "주시 대상 프레임과 그 대상 프레임 초상화를 따로 정합니다." end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "파티, 우두머리, 투기장 프레임 초상화를 따로 정합니다." end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "게임 전투 메시지의 크기입니다. 글꼴은 그대로이며('내 글꼴로 전투 메시지'를 켜면 디자인 글꼴), 게임 그대로를 고르면 /reload 전까지 바뀌지 않습니다." end
        if t["Well done."] == nil then t["Well done."] = "잘했어요." end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s(이)가 이제 계정 테마입니다. '새 캐릭터용 계정 테마'를 켜면 자기 테마가 없는 캐릭터가 이 테마로 시작합니다." end
        if t["Party frames"] == nil then t["Party frames"] = "파티 프레임" end
        if t["Raid frames"] == nil then t["Raid frames"] = "공격대 프레임" end
        if t["Unit frames"] == nil then t["Unit frames"] = "유닛 프레임" end
        if t["The game's windows"] == nil then t["The game's windows"] = "게임 창" end
        if t["Experience bar"] == nil then t["Experience bar"] = "경험치 바" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "숨쉬기 및 피로 바" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "시그니처 그림" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "유리판과 구분선" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "아직 게임 기본 모양입니다." end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "시그니처 그림이 수동으로 되어 있어 내 스타컷 설정이 대신 보입니다." end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "시그니처 그림이 최소로 되어 있어 가장 단순한 장식만 보입니다." end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "고대비 테마는 디자인 그림을 숨깁니다. 디자인 자체의 고대비 버전을 켜 보세요." end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "색각 보정 색이 켜져 있어 디자인 그림이 물러납니다." end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "고대비 스타컷이 켜져 있어 디자인 그림이 물러납니다." end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "테마 세부 장식이 꺼져 있어 유리판, 구분선, 하늘 장식이 없습니다." end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "게임 창과 툴팁이 디자인 장식을 입지 않았습니다." end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "스타컷이 꺼져 있어 창과 프레임 모서리가 각져 있습니다." end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "클릭: 이것을 꾸미는 설정을 엽니다." end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "모든 것이 테마를 입고 있습니다." end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "모양이 어색한 이유" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "아직 게임 기본 모양인 부분과 각 부분을 꾸미는 스위치입니다." end
        if t["Panel"] == nil then t["Panel"] = "패널" end
        if t["Plate"] == nil then t["Plate"] = "판" end
        if t["Rim"] == nil then t["Rim"] = "테두리" end
        if t["Accent"] == nil then t["Accent"] = "강조색" end
        if t["Words"] == nil then t["Words"] = "글자" end
        if t["Second accent"] == nil then t["Second accent"] = "보조 강조색" end
        if t["Share code"] == nil then t["Share code"] = "공유 코드" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "디자인 믹서" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "클릭해서 부분을 바꾸고, 오른쪽 클릭으로 되돌립니다." end
        if t["Rims"] == nil then t["Rims"] = "테두리" end
        if t["Bars"] == nil then t["Bars"] = "바" end
        if t["Corners"] == nil then t["Corners"] = "모서리" end
        if t["Colours"] == nil then t["Colours"] = "색" end
        if t["Name"] == nil then t["Name"] = "이름" end
        if t["Save and wear"] == nil then t["Save and wear"] = "저장하고 입기" end
        if t["Delete this name"] == nil then t["Delete this name"] = "이 이름 지우기" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "먼저 디자인 이름을 정하세요(최대 32자)." end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "이 조합은 저장할 수 없습니다. 부분마다 디자인을 고르세요." end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s(을)를 내 테마에 저장했습니다." end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s(을)를 지웠습니다." end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "그런 이름의 테마가 없습니다." end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "나만의 시그니처 디자인 조합입니다." end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "보석처럼 깎은 면이 있는 보랏빛 유리." end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "부드러운 우윳빛이 도는 초록 옥 유리." end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "따뜻하게 다듬은 가장자리의 연기 빛 호박 유리." end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "보석처럼 빛나는 가장자리의 짙은 붉은 유리." end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "달빛 윤기가 도는 옅은 회청색 유리." end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "보랏빛 장정의 책, 참나무 서가, 룬을 새긴 황동." end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "서리 낀 강철과 차가운 리벳." end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "햇빛 룬을 새긴 윤나는 금판." end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "가시 잎을 새긴 검붉은 나무껍질." end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "초록 상감을 박은 바다에 닳은 돌." end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "밝은 꼬리 혜성이 가로지르는 어스름 하늘." end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "고요한 밤 위로 떠오르는 은빛 달." end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "하늘의 별자리 표식이 둘러싼 자홍빛 밤." end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "일렁이는 빛이 있는 바다 위 푸른 황혼." end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "고요한 숲 위의 초록 밤하늘." end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "보랏빛 유리, 보석 면" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "초록 옥, 우윳빛" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "연기 빛 호박 유리" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "짙은 붉은 유리, 밝은 가장자리" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "회청색 유리, 달빛 윤기" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "보랏빛 책과 황동 룬" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "서리 낀 강철과 리벳" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "윤나는 금, 태양 룬" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "검붉은 껍질, 가시" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "바다에 닳은 돌, 초록 상감" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "어스름 하늘, 밝은 혜성" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "은빛 달, 고요한 밤" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "자홍빛 밤, 별자리" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "바다 위 푸른 황혼" end
        if t["green night over forests"] == nil then t["green night over forests"] = "숲 위의 초록 밤" end
    end
end
do
    local t = ns.locales.zhCN
    if type(t) == "table" then
        if t["Signature pieces on the game's windows"] == nil then t["Signature pieces on the game's windows"] = "游戏窗口上的签名装饰" end
        if t["Minimap ring in the design's colours"] == nil then t["Minimap ring in the design's colours"] = "小地图圆环使用设计配色" end
        if t["Signature day versions by day"] == nil then t["Signature day versions by day"] = "白天使用签名日间版本" end
        if t["Signature designs in high contrast"] == nil then t["Signature designs in high contrast"] = "高对比度签名设计" end
        if t["Quiet Signature designs"] == nil then t["Quiet Signature designs"] = "安静的签名设计" end
        if t["Splash, AFK and screenshot frame in the design"] == nil then t["Splash, AFK and screenshot frame in the design"] = "设计风格的启动画面、暂离画面和截图边框" end
        if t["A quiet level-up moment"] == nil then t["A quiet level-up moment"] = "安静的升级时刻" end
        if t["Quiet sounds per design"] == nil then t["Quiet sounds per design"] = "每种设计的轻柔音效" end
        if t["Zone moods: a slight tint by place"] == nil then t["Zone moods: a slight tint by place"] = "区域氛围：按地点轻微着色" end
        if t["Account theme for new characters"] == nil then t["Account theme for new characters"] = "新角色使用账号主题" end
        if t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] == nil then t["With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized."] = "使用签名设计时，游戏窗口、提示框、世界地图和法术书在插件已美化的位置带上它的角饰和上下边缘的分隔线。只是图片：不会移动或改变大小。" end
        if t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] == nil then t["With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight."] = "使用签名设计时，圆形或菱形小地图的圆环采用设计的第二强调色，罗盘星标采用其高光色。" end
        if t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] == nil then t["Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight."] = "每种签名设计都有浅色面板、深色文字的日间版本。开启后按游戏时钟在6:00到18:00使用日间版本，夜间使用设计本身。你选择的设计保持不变。战斗中从不重绘。" end
        if t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] == nil then t["Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose."] = "每种签名设计都有高对比度版本：相同的形状和图案，近黑色面板，明亮边框和白色文字。开启后代替你选择的设计使用。" end
        if t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] == nil then t["Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still."] = "签名设计保留形状，但边框和光晕无论Starcut滑块如何都固定为较低强度，呼吸的星星和闪光保持静止。" end
        if t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] == nil then t["The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is."] = "登录画面、暂离画面和截图边框带上签名设计的角饰和分隔线，登录画面会显示设计名称。" end
        if t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] == nil then t["When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade."] = "升级时，屏幕上方会显示一张带有设计星标和新等级的小卡片，持续四秒。没有声音；开启减少动态效果时不会淡入淡出。" end
        if t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] == nil then t["Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds."] = "点击和窗口开关使用游戏自带的轻柔音效，每种签名设计一套不同的音效。关闭：使用平常的声音。" end
        if t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] == nil then t["Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight."] = "面板在城市和旅店略偏暖色，在地下城偏冷色，在团队副本偏紫色，在战场和竞技场偏红色。每种颜色保持原有亮度，文字的可读性完全不变。战斗结束后才改变。" end
        if t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] == nil then t["A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another."] = "没有自己主题的角色以账号主题开始（在“签名设计”下的“设为账号主题”），此后作为自己的主题保留，每个角色仍可另选。" end
        if t["Signature designs"] == nil then t["Signature designs"] = "签名设计" end
        if t["Mix your own design"] == nil then t["Mix your own design"] = "混搭你自己的设计" end
        if t["Show the theme card"] == nil then t["Show the theme card"] = "显示主题卡片" end
        if t["Why does this look off?"] == nil then t["Why does this look off?"] = "为什么看起来不对？" end
        if t["Make this the account's theme"] == nil then t["Make this the account's theme"] = "设为账号主题" end
        if t["Portrait: my frame"] == nil then t["Portrait: my frame"] = "头像：我的框体" end
        if t["Portrait: target"] == nil then t["Portrait: target"] = "头像：目标" end
        if t["Portrait: focus"] == nil then t["Portrait: focus"] = "头像：焦点" end
        if t["Portrait: party, boss and arena"] == nil then t["Portrait: party, boss and arena"] = "头像：小队、首领和竞技场" end
        if t["Scrolling combat text size"] == nil then t["Scrolling combat text size"] = "滚动战斗文字大小" end
        if t["As the general setting"] == nil then t["As the general setting"] = "与总体设置相同" end
        if t["Design emblem"] == nil then t["Design emblem"] = "设计徽记" end
        if t["As the game has it"] == nil then t["As the game has it"] = "保持游戏默认" end
        if t["Small"] == nil then t["Small"] = "小" end
        if t["Medium"] == nil then t["Medium"] = "中" end
        if t["Large"] == nil then t["Large"] = "大" end
        if t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] == nil then t["Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix."] = "选择一个签名设计的边框、另一个的条、第三个的角饰，以及其中任一个或当前主题的配色。以名称保存后列在你自己的主题中。也可用 /fgui theme mix。" end
        if t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] == nil then t["The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card."] = "用当前主题自身配色的卡片展示它：名称、系列、颜色及其代码和分享代码，适合截图。“复制代码”提供用于Discord的代码。也可用 /fgui theme card。" end
        if t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] == nil then t["Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff."] = "列出仍是游戏原样的部分，以及阻止签名图案显示的原因，并附上美化它的开关。点击一行即可前往该开关。也可用 /fgui theme lookoff。" end
        if t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] == nil then t["Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account."] = "将当前主题保存为账号主题。开启“新角色使用账号主题”后，没有自己主题的角色将以它开始。也可用 /fgui theme account。" end
        if t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] == nil then t["The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent)."] = "你和宠物框体上的头像：与总体设置相同、3D模型、2D图片、职业徽记或签名设计徽记（强调色的星标）。" end
        if t["The portrait on your target's frame and its target's, apart from the others."] == nil then t["The portrait on your target's frame and its target's, apart from the others."] = "目标框体及其目标框体上的头像，与其他分开设置。" end
        if t["The portrait on your focus frame and its target's, apart from the others."] == nil then t["The portrait on your focus frame and its target's, apart from the others."] = "焦点框体及其目标框体上的头像，与其他分开设置。" end
        if t["The portraits on party, boss and arena frames, apart from the others."] == nil then t["The portraits on party, boss and arena frames, apart from the others."] = "小队、首领和竞技场框体上的头像，与其他分开设置。" end
        if t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] == nil then t["The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload."] = "游戏滚动战斗文字的大小，使用其当前字体（开启“战斗文字使用我的字体”时为设计字体）。保持游戏默认：在 /reload 前不变。" end
        if t["Well done."] == nil then t["Well done."] = "干得好。" end
        if t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] == nil then t["%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on."] = "%s 现在是账号主题。开启“新角色使用账号主题”时，没有自己主题的角色将以它开始。" end
        if t["Party frames"] == nil then t["Party frames"] = "小队框体" end
        if t["Raid frames"] == nil then t["Raid frames"] = "团队框体" end
        if t["Unit frames"] == nil then t["Unit frames"] = "单位框体" end
        if t["The game's windows"] == nil then t["The game's windows"] = "游戏窗口" end
        if t["Experience bar"] == nil then t["Experience bar"] = "经验条" end
        if t["Breath and fatigue bars"] == nil then t["Breath and fatigue bars"] = "呼吸和疲劳条" end
        if t["Signature artwork"] == nil then t["Signature artwork"] = "签名图案" end
        if t["Panes and dividers"] == nil then t["Panes and dividers"] = "玻璃面板和分隔线" end
        if t["Still in the game's own look."] == nil then t["Still in the game's own look."] = "仍是游戏原样。" end
        if t["Signature artwork is set to Manual: your Starcut choices are shown instead."] == nil then t["Signature artwork is set to Manual: your Starcut choices are shown instead."] = "签名图案设为手动：改为显示你的Starcut选择。" end
        if t["Signature artwork is set to Minimal: only the plainest pieces show."] == nil then t["Signature artwork is set to Minimal: only the plainest pieces show."] = "签名图案设为极简：只显示最朴素的部分。" end
        if t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] == nil then t["The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version."] = "高对比度主题会隐藏设计图案。请开启设计自带的高对比度版本。" end
        if t["Color vision colors are on: the design's artwork steps aside."] == nil then t["Color vision colors are on: the design's artwork steps aside."] = "色觉辅助颜色已开启：设计图案让位。" end
        if t["High-contrast Starcut is on: the design's artwork steps aside."] == nil then t["High-contrast Starcut is on: the design's artwork steps aside."] = "高对比度Starcut已开启：设计图案让位。" end
        if t["Theme details are off: no panes, dividers or sky pieces."] == nil then t["Theme details are off: no panes, dividers or sky pieces."] = "主题细节已关闭：没有玻璃面板、分隔线或天空装饰。" end
        if t["The game's windows and tooltips do not wear the design's pieces."] == nil then t["The game's windows and tooltips do not wear the design's pieces."] = "游戏窗口和提示框没有使用设计装饰。" end
        if t["Starcut is off, so windows and frames keep square corners."] == nil then t["Starcut is off, so windows and frames keep square corners."] = "Starcut已关闭，窗口和框体保持直角。" end
        if t["Click: open the setting that styles it."] == nil then t["Click: open the setting that styles it."] = "点击：打开美化它的设置。" end
        if t["Everything wears the theme."] == nil then t["Everything wears the theme."] = "一切都已使用主题。" end
        if t["Why this looks off"] == nil then t["Why this looks off"] = "为什么看起来不对" end
        if t["Parts still in the game's own look, and the switch that styles each."] == nil then t["Parts still in the game's own look, and the switch that styles each."] = "仍是游戏原样的部分，以及美化每个部分的开关。" end
        if t["Panel"] == nil then t["Panel"] = "面板" end
        if t["Plate"] == nil then t["Plate"] = "底板" end
        if t["Rim"] == nil then t["Rim"] = "边框" end
        if t["Accent"] == nil then t["Accent"] = "强调色" end
        if t["Words"] == nil then t["Words"] = "文字" end
        if t["Second accent"] == nil then t["Second accent"] = "第二强调色" end
        if t["Share code"] == nil then t["Share code"] = "分享代码" end
        if t["Fantasy Glass UI"] == nil then t["Fantasy Glass UI"] = "Fantasy Glass UI" end
        if t["Design mixer"] == nil then t["Design mixer"] = "设计混搭器" end
        if t["Click to change a part, right-click to go back."] == nil then t["Click to change a part, right-click to go back."] = "点击更换部件，右键返回上一个。" end
        if t["Rims"] == nil then t["Rims"] = "边框" end
        if t["Bars"] == nil then t["Bars"] = "条" end
        if t["Corners"] == nil then t["Corners"] = "角饰" end
        if t["Colours"] == nil then t["Colours"] = "配色" end
        if t["Name"] == nil then t["Name"] = "名称" end
        if t["Save and wear"] == nil then t["Save and wear"] = "保存并使用" end
        if t["Delete this name"] == nil then t["Delete this name"] = "删除此名称" end
        if t["Give the design a name first (up to 32 letters)."] == nil then t["Give the design a name first (up to 32 letters)."] = "请先为设计命名（最多32个字符）。" end
        if t["That mix cannot be kept: choose a design for each part."] == nil then t["That mix cannot be kept: choose a design for each part."] = "无法保存此混搭：请为每个部件选择一个设计。" end
        if t["%s is kept with your own themes."] == nil then t["%s is kept with your own themes."] = "%s 已保存到你自己的主题中。" end
        if t["%s is gone."] == nil then t["%s is gone."] = "%s 已删除。" end
        if t["No theme by that name."] == nil then t["No theme by that name."] = "没有该名称的主题。" end
        if t["Your own mix of Signature designs."] == nil then t["Your own mix of Signature designs."] = "你自己混搭的签名设计。" end
        if t["Violet glass with cut-gem facets."] == nil then t["Violet glass with cut-gem facets."] = "带有切割宝石刻面的紫色玻璃。" end
        if t["Green jade glass with soft milky light."] == nil then t["Green jade glass with soft milky light."] = "带有柔和乳白光泽的绿色玉石玻璃。" end
        if t["Smoky amber glass with warm polished edges."] == nil then t["Smoky amber glass with warm polished edges."] = "带有温暖抛光边缘的烟熏琥珀玻璃。" end
        if t["Deep red glass with jewel-bright edges."] == nil then t["Deep red glass with jewel-bright edges."] = "边缘如宝石般明亮的深红色玻璃。" end
        if t["Pale grey-blue glass with a moonlit sheen."] == nil then t["Pale grey-blue glass with a moonlit sheen."] = "带有月光光泽的淡灰蓝色玻璃。" end
        if t["Violet-bound tomes, oak shelves and rune-carved brass."] == nil then t["Violet-bound tomes, oak shelves and rune-carved brass."] = "紫色装帧的典籍、橡木书架和刻有符文的黄铜。" end
        if t["Frost-rimed steel with cold rivets."] == nil then t["Frost-rimed steel with cold rivets."] = "结霜的钢铁与冰冷铆钉。" end
        if t["Burnished gold plate with sun-etched runes."] == nil then t["Burnished gold plate with sun-etched runes."] = "刻有太阳符文的抛光金板。" end
        if t["Dark red bark with thorned leaf carvings."] == nil then t["Dark red bark with thorned leaf carvings."] = "雕有带刺叶片的暗红色树皮。" end
        if t["Sea-worn stone with green inlay."] == nil then t["Sea-worn stone with green inlay."] = "带有绿色镶嵌的海蚀石。" end
        if t["A dusky sky crossed by a bright-tailed comet."] == nil then t["A dusky sky crossed by a bright-tailed comet."] = "被明亮彗尾划过的黄昏天空。" end
        if t["A silver moon rising over a calm night."] == nil then t["A silver moon rising over a calm night."] = "在宁静夜空中升起的银月。" end
        if t["A magenta night ringed with the signs of the sky."] == nil then t["A magenta night ringed with the signs of the sky."] = "环绕着星空符号的洋红色夜晚。" end
        if t["Blue dusk over the sea with rippling light."] == nil then t["Blue dusk over the sea with rippling light."] = "海面上泛着粼粼波光的蓝色黄昏。" end
        if t["A green night sky over quiet forests."] == nil then t["A green night sky over quiet forests."] = "宁静森林上方的绿色夜空。" end
        if t["violet glass, gem facets"] == nil then t["violet glass, gem facets"] = "紫色玻璃，宝石刻面" end
        if t["green jade, milky light"] == nil then t["green jade, milky light"] = "绿玉，乳白光" end
        if t["smoky amber glass"] == nil then t["smoky amber glass"] = "烟熏琥珀玻璃" end
        if t["deep red glass, bright edges"] == nil then t["deep red glass, bright edges"] = "深红玻璃，明亮边缘" end
        if t["grey-blue glass, moonlit sheen"] == nil then t["grey-blue glass, moonlit sheen"] = "灰蓝玻璃，月光光泽" end
        if t["violet tomes and brass runes"] == nil then t["violet tomes and brass runes"] = "紫色典籍与黄铜符文" end
        if t["frosted steel and rivets"] == nil then t["frosted steel and rivets"] = "结霜钢铁与铆钉" end
        if t["burnished gold, sun runes"] == nil then t["burnished gold, sun runes"] = "抛光金，太阳符文" end
        if t["dark red bark, thorns"] == nil then t["dark red bark, thorns"] = "暗红树皮，荆棘" end
        if t["sea-worn stone, green inlay"] == nil then t["sea-worn stone, green inlay"] = "海蚀石，绿色镶嵌" end
        if t["dusky sky, bright comet"] == nil then t["dusky sky, bright comet"] = "黄昏天空，明亮彗星" end
        if t["silver moon, calm night"] == nil then t["silver moon, calm night"] = "银月，宁静夜晚" end
        if t["magenta night, star signs"] == nil then t["magenta night, star signs"] = "洋红夜晚，星座符号" end
        if t["blue dusk over the sea"] == nil then t["blue dusk over the sea"] = "海上的蓝色黄昏" end
        if t["green night over forests"] == nil then t["green night over forests"] = "森林上空的绿色夜晚" end
    end
end
