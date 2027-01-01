-- (17.0) The words of the remaster (FantasyGlassUI/Remaster17.lua and its settings), in every language.
-- Only where a language has no line for them yet.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.locales) ~= "table" then return end

do
    local t = ns.locales.deDE
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "Das 17.0-Layout" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "Mein Layout behalten" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "Das 17.0-Layout setzt jedes Fenster dorthin, wo es der neue Look vorsieht, passend zu deinem Bildschirm: dein Rahmen und der deines Ziels einander gegenüber, eine große Aktionsleiste, die runde Minikarte in ihrem Ring. /fgui layout17 back stellt deine Fenster zurück." end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "jedes Fenster dort, wo es der Look von 17.0 vorsieht, passend zu deinem Bildschirm; back stellt sie zurück" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "Kein 17.0-Layout, zu dem zurückgekehrt werden könnte." end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "Deine Fenster sind wieder dort, wo sie vor dem 17.0-Layout waren." end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "Das 17.0-Layout ist aktiv. |cffffff00/fgui layout17 back|r stellt deine Fenster zurück." end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "das Willkommen von 17.0 noch einmal: Design, Layout und Rolle" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Trennlinie über der Aktionsleiste" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat und Quests auf lesbarem Glas" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Jedes Fenster im Design von 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Solange der 17.0-Build aktiv ist, tragen Chat, Taschen, Questverfolgung, Minikarte, Leisten und jedes Fenster das Design, das du im 17.0-Studio gewählt hast: seine Farben, sein Ornament und seinen Fensterrahmen. Dein eigenes 16.x-Design bleibt gespeichert und kehrt zurück, wenn der 17.0-Build oder diese Option aus ist." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "Chat und Questverfolgung liegen auf festerem Glas, damit ihre Schrift auch vor hellen Landschaften lesbar bleibt: der Chathintergrund mindestens 55 %, die Fläche der Questverfolgung mindestens 78 %. Ein stärkerer Hintergrund, den du gewählt hast, bleibt. Chathintergrund 0 heißt weiterhin keiner." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "Das Ornament des Designs liegt oben an deiner Hauptaktionsleiste: Astrals Sternenlinie, Royal Sovereigns goldene Filigranarbeit, Glaciers Frost. Bei anderen Designs eine schlichte Trennlinie in deinem Akzent." end
        if t["Basics"] == nil then t["Basics"] = "Grundlagen" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Alle Optionen, die selten geöffneten Abschnitte unter Mehr am Ende der Liste gesammelt." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Alle Optionen, die es gibt, jeder Abschnitt an seinem eigenen Platz." end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "Was du hier änderst, zeigt sich sofort an deinen echten Rahmen. Rückgängig nimmt die letzte Änderung zurück." end
        if t["Live preview"] == nil then t["Live preview"] = "Live-Vorschau" end
        if t["Pick your design"] == nil then t["Pick your design"] = "Wähle dein Design" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "Alle Signatur-Designs" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "Mein Design behalten" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "Der Rahmen um dein Porträt, in den eigenen Bildern deines Designs." end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "Rund, im schmalen Ring" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "Meine Minikarte behalten" end
        if t["The full setup"] == nil then t["The full setup"] = "Die ganze Einrichtung" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "Überspringen: alles so lassen, wie es war" end
        if t["Continue"] == nil then t["Continue"] = "Weiter" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "Tippe /reload, um den neuen Look fertigzustellen." end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "Wähle einen Look, ein Layout und deine Spielweise. Du kannst alles später in /fgui ändern." end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "Deine Einstellungen sind mitgekommen: Schalter, Layout, Pakete und Befehle sind genau so, wie du sie verlassen hast. Wähle einen neuen Look oder behalte deinen." end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "Tippe |cffffff00/reload|r, um den neuen Look fertigzustellen." end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "Willkommen bei 17.0. Alles findest du jederzeit in |cffffff00/fgui|r." end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "Porträtrahmen in den neu gezeichneten Designs" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Schmaler Minikartenring" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "Form des Porträtrahmens" end
        if t["Diamond"] == nil then t["Diamond"] = "Raute" end
        if t["Rounded"] == nil then t["Rounded"] = "Abgerundet" end
        if t["Clipped"] == nil then t["Clipped"] = "Abgeschrägt" end
        if t["Square"] == nil then t["Square"] = "Quadrat" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "In Astral, Royal Sovereign, Glacier und den anderen neu gezeichneten Designs sitzt das Porträt deines Rahmens, deines Ziels und deines Fokus im verzierten Rahmen des Designs, in der Form, die du unter Form des Porträtrahmens wählst. Aus: der Starcut-Ring wie in 16.x." end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "Die runde Minikarte sitzt in einem schmalen Ring in deinem Akzent, mit Strichmarken rundherum und einem kleinen N oben, sodass die ganze Karte zu sehen ist. Aus: Ring und Kompass deiner Minikartenform wie in 16.x." end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "Der Rahmen um dein Porträt in Astral, Royal Sovereign, Glacier und den anderen neu gezeichneten Designs: eine Raute, ein abgerundetes Quadrat, ein Quadrat mit abgeschrägten Ecken oder ein schlichtes Quadrat. Jedes Design zeichnet seinen eigenen." end
    end
end
do
    local t = ns.locales.frFR
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "La disposition 17.0" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "Garder ma disposition" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "La disposition 17.0 place chaque panneau là où le nouveau style le prévoit, à la taille de votre écran : votre cadre et celui de votre cible face à face, une grande barre d'action, la minicarte ronde dans son anneau. /fgui layout17 back remet vos panneaux." end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "chaque panneau là où le style 17.0 le prévoit, à la taille de votre écran ; back les remet" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "Aucune disposition 17.0 à annuler." end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "Vos panneaux sont revenus là où ils étaient avant la disposition 17.0." end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "La disposition 17.0 est en place. |cffffff00/fgui layout17 back|r remet vos panneaux." end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "l'accueil de la 17.0 à nouveau : design, disposition et rôle" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Séparateur au-dessus de la barre d'action" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat et quêtes sur un verre lisible" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Chaque panneau dans le design 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Tant que la version 17.0 est active, la discussion, les sacs, le suivi des quêtes, la minicarte, les barres et chaque fenêtre portent le design choisi dans le studio 17.0 : ses couleurs, son ornement et sa bordure de fenêtre. Votre thème 16.x est conservé et revient quand la version 17.0 ou cette option est désactivée." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "Le chat et le suivi des quêtes reposent sur un verre plus dense, pour que leurs mots restent lisibles sur les décors clairs : fond du chat à 55 % au moins, panneau du suivi à 78 % au moins. Un fond plus fort que vous avez choisi reste. Un fond de chat à 0 signifie toujours aucun." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "L'ornement du design borde le haut de votre barre d'action principale : la ligne étoilée d'Astral, le filigrane doré de Royal Sovereign, le givre de Glacier. Sur les autres thèmes, un simple séparateur à votre accent." end
        if t["Basics"] == nil then t["Basics"] = "Essentiel" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Toutes les options, les sections rarement ouvertes regroupées sous Plus en bas de la liste." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Toutes les options, chaque section à sa place." end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "Ce que vous changez ici s'affiche tout de suite sur vos vrais cadres. Annuler rétablit le dernier changement." end
        if t["Live preview"] == nil then t["Live preview"] = "Aperçu en direct" end
        if t["Pick your design"] == nil then t["Pick your design"] = "Choisissez votre design" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "Tous les designs Signature" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "Garder mon thème" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "Le cadre autour de votre portrait, dans l'art propre à votre design." end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "Ronde, dans l'anneau fin" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "Garder ma minicarte" end
        if t["The full setup"] == nil then t["The full setup"] = "La configuration complète" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "Passer : tout garder comme avant" end
        if t["Continue"] == nil then t["Continue"] = "Continuer" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "Tapez /reload pour terminer le nouveau style." end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "Choisissez un style, une disposition et votre façon de jouer. Vous pourrez tout changer plus tard dans /fgui." end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "Vos réglages ont suivi : interrupteurs, disposition, modules et commandes sont exactement comme vous les avez laissés. Choisissez un nouveau style, ou gardez le vôtre." end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "Tapez |cffffff00/reload|r pour terminer le nouveau style." end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "Bienvenue dans la 17.0. Tout est dans |cffffff00/fgui|r quand vous voulez le changer." end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "Cadres de portrait des designs redessinés" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anneau fin de la minicarte" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "Forme du cadre de portrait" end
        if t["Diamond"] == nil then t["Diamond"] = "Losange" end
        if t["Rounded"] == nil then t["Rounded"] = "Arrondi" end
        if t["Clipped"] == nil then t["Clipped"] = "Biseauté" end
        if t["Square"] == nil then t["Square"] = "Carré" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "Dans Astral, Royal Sovereign, Glacier et les autres designs redessinés, le portrait de votre cadre, de votre cible et de votre focalisation est serti dans le cadre orné du design, dans la forme choisie sous Forme du cadre de portrait. Désactivé : l'anneau Starcut, comme en 16.x." end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "La minicarte ronde est entourée d'un anneau fin à votre accent, avec des graduations et un petit N en haut, pour que toute la carte reste visible. Désactivé : l'anneau et la boussole de votre forme de minicarte, comme en 16.x." end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "Le cadre autour de votre portrait dans Astral, Royal Sovereign, Glacier et les autres designs redessinés : un losange, un carré arrondi, un carré aux coins biseautés ou un carré simple. Chaque design dessine le sien." end
    end
end
do
    local t = ns.locales.esES
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "La disposición 17.0" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "Mantener mi disposición" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "La disposición 17.0 pone cada panel donde lo tiene el nuevo aspecto, a la medida de tu pantalla: tu marco y el de tu objetivo frente a frente, una barra de acción grande, el minimapa redondo en su anillo. /fgui layout17 back devuelve tus paneles." end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "cada panel donde lo tiene el aspecto 17.0, a la medida de tu pantalla; back los devuelve" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "No hay disposición 17.0 que deshacer." end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "Tus paneles han vuelto a donde estaban antes de la disposición 17.0." end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "La disposición 17.0 está puesta. |cffffff00/fgui layout17 back|r devuelve tus paneles." end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "la bienvenida de la 17.0 otra vez: diseño, disposición y rol" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Separador sobre la barra de acción" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat y misiones sobre cristal legible" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Cada panel con el diseño de 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Mientras la versión 17.0 esté activa, el chat, las bolsas, el seguimiento de misiones, el minimapa, las barras y cada ventana llevan el diseño que elegiste en el estudio de 17.0: sus colores, su ornamento y su marco de ventana. Tu propio tema de 16.x se guarda y vuelve cuando la versión 17.0 o esta opción están desactivadas." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "El chat y el seguimiento de misiones van sobre un cristal más firme, para que sus palabras se lean sobre paisajes claros: el fondo del chat al menos al 55 %, el panel del seguimiento al menos al 78 %. Un fondo más fuerte que hayas elegido se mantiene. Fondo del chat a 0 sigue siendo ninguno." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "El adorno del diseño recorre el borde superior de tu barra de acción principal: la línea estrellada de Astral, la filigrana dorada de Royal Sovereign, la escarcha de Glacier. En otros temas, un separador sencillo de tu color de acento." end
        if t["Basics"] == nil then t["Basics"] = "Básico" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Todas las opciones, con las secciones que poca gente abre reunidas en Más al final de la lista." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Todas las opciones que hay, cada sección en su sitio." end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "Lo que cambies aquí se ve al momento en tus marcos reales. Deshacer devuelve el último cambio." end
        if t["Live preview"] == nil then t["Live preview"] = "Vista previa en directo" end
        if t["Pick your design"] == nil then t["Pick your design"] = "Elige tu diseño" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "Todos los diseños Signature" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "Mantener mi tema" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "El marco alrededor de tu retrato, con el arte propio de tu diseño." end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "Redondo, en el anillo fino" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "Mantener mi minimapa" end
        if t["The full setup"] == nil then t["The full setup"] = "La configuración completa" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "Saltar: dejarlo todo como estaba" end
        if t["Continue"] == nil then t["Continue"] = "Continuar" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "Escribe /reload para terminar el nuevo aspecto." end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "Elige un aspecto, una disposición y cómo juegas. Puedes cambiarlo todo después en /fgui." end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "Tus ajustes te han acompañado: interruptores, disposición, paquetes y comandos están exactamente como los dejaste. Elige un aspecto nuevo o quédate con el tuyo." end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "Escribe |cffffff00/reload|r para terminar el nuevo aspecto." end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "Bienvenido a la 17.0. Todo está en |cffffff00/fgui|r cuando quieras cambiarlo." end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "Marcos de retrato en los diseños redibujados" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anillo fino del minimapa" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "Forma del marco del retrato" end
        if t["Diamond"] == nil then t["Diamond"] = "Rombo" end
        if t["Rounded"] == nil then t["Rounded"] = "Redondeado" end
        if t["Clipped"] == nil then t["Clipped"] = "Achaflanado" end
        if t["Square"] == nil then t["Square"] = "Cuadrado" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "En Astral, Royal Sovereign, Glacier y los demás diseños redibujados, el retrato de tu marco, el de tu objetivo y el de tu foco va en el marco ornamentado del diseño, con la forma que elijas en Forma del marco del retrato. Desactivado: el anillo Starcut, como en 16.x." end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "El minimapa redondo va dentro de un anillo fino de tu color de acento, con marcas alrededor y una pequeña N arriba, para que se vea todo el mapa. Desactivado: el anillo y la brújula de la forma de tu minimapa, como en 16.x." end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "El marco alrededor de tu retrato en Astral, Royal Sovereign, Glacier y los demás diseños redibujados: un rombo, un cuadrado redondeado, un cuadrado con esquinas achaflanadas o un cuadrado simple. Cada diseño dibuja el suyo." end
    end
end
do
    local t = ns.locales.ruRU
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "Расположение 17.0" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "Оставить моё расположение" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "Расположение 17.0 ставит каждую панель туда, где её показывает новый вид, в размер вашего экрана: ваша рамка и рамка цели друг напротив друга, одна большая панель действий, круглая миникарта в кольце. /fgui layout17 back возвращает панели." end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "каждая панель там, где её показывает вид 17.0, в размер экрана; back возвращает их" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "Нет расположения 17.0, которое можно отменить." end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "Ваши панели вернулись туда, где были до расположения 17.0." end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "Расположение 17.0 включено. |cffffff00/fgui layout17 back|r возвращает панели." end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "снова приветствие 17.0: стиль, расположение и роль" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Разделитель над панелью действий" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Чат и задания на читаемом стекле" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Все панели в оформлении 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Пока включена сборка 17.0, чат, сумки, список заданий, миникарта, панели и все окна носят оформление, выбранное в студии 17.0: его цвета, орнамент и рамку окон. Ваша собственная тема 16.x сохраняется и вернётся, когда сборка 17.0 или эта настройка выключены." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "Чат и список заданий лежат на более плотном стекле, чтобы текст читался на светлом фоне: фон чата не меньше 55 %, панель списка заданий не меньше 78 %. Более плотный фон, выбранный вами, остаётся. Фон чата 0 по-прежнему означает без фона." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "Орнамент стиля тянется по верху основной панели действий: звёздная линия Astral, золотая филигрань Royal Sovereign, иней Glacier. В других темах — простой разделитель вашего акцентного цвета." end
        if t["Basics"] == nil then t["Basics"] = "Основное" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Все настройки, редко открываемые разделы собраны в «Ещё» в конце списка." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Все настройки, каждый раздел на своём месте." end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "Всё, что вы меняете здесь, сразу видно на ваших настоящих рамках. «Отменить» возвращает последнее изменение." end
        if t["Live preview"] == nil then t["Live preview"] = "Живой предпросмотр" end
        if t["Pick your design"] == nil then t["Pick your design"] = "Выберите стиль" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "Все стили Signature" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "Оставить мою тему" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "Рамка вокруг портрета, нарисованная в вашем стиле." end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "Круглая, в тонком кольце" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "Оставить мою миникарту" end
        if t["The full setup"] == nil then t["The full setup"] = "Полная настройка" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "Пропустить: оставить всё как было" end
        if t["Continue"] == nil then t["Continue"] = "Продолжить" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "Введите /reload, чтобы завершить новый вид." end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "Выберите вид, расположение и то, как вы играете. Всё это можно изменить позже в /fgui." end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "Ваши настройки перенесены: переключатели, расположение, пакеты и команды точно такие, как вы их оставили. Выберите новый вид или оставьте свой." end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "Введите |cffffff00/reload|r, чтобы завершить новый вид." end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "Добро пожаловать в 17.0. Всё в |cffffff00/fgui|r, когда захотите что-то изменить." end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "Рамки портрета в перерисованных стилях" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Тонкое кольцо миникарты" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "Форма рамки портрета" end
        if t["Diamond"] == nil then t["Diamond"] = "Ромб" end
        if t["Rounded"] == nil then t["Rounded"] = "Скруглённая" end
        if t["Clipped"] == nil then t["Clipped"] = "Со срезанными углами" end
        if t["Square"] == nil then t["Square"] = "Квадрат" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "В стилях Astral, Royal Sovereign, Glacier и других перерисованных стилях портрет на вашей рамке, рамке цели и фокуса помещается в узорную рамку стиля, той формы, что вы выберете в пункте «Форма рамки портрета». Выкл.: кольцо Starcut, как в 16.x." end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "Круглая миникарта помещается в тонкое кольцо вашего акцентного цвета с делениями вокруг и маленькой N сверху, так что видна вся карта. Выкл.: кольцо и компас вашей формы миникарты, как в 16.x." end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "Рамка вокруг портрета в стилях Astral, Royal Sovereign, Glacier и других перерисованных стилях: ромб, скруглённый квадрат, квадрат со срезанными углами или простой квадрат. У каждого стиля своя." end
    end
end
do
    local t = ns.locales.ptBR
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "O layout 17.0" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "Manter meu layout" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "O layout 17.0 põe cada painel onde o novo visual mostra, no tamanho da sua tela: seu quadro e o do seu alvo frente a frente, uma barra de ações grande, o minimapa redondo no anel. /fgui layout17 back devolve seus painéis." end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "cada painel onde o visual 17.0 mostra, no tamanho da sua tela; back devolve" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "Não há layout 17.0 para desfazer." end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "Seus painéis voltaram para onde estavam antes do layout 17.0." end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "O layout 17.0 está ativo. |cffffff00/fgui layout17 back|r devolve seus painéis." end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "as boas-vindas da 17.0 de novo: design, layout e função" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Divisor sobre a barra de ações" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat e missões em vidro legível" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Todos os painéis no design da 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Enquanto a versão 17.0 estiver ativa, o chat, as bolsas, o rastreador de missões, o minimapa, as barras e todas as janelas usam o design escolhido no estúdio da 17.0: suas cores, seu ornamento e sua moldura de janela. Seu tema 16.x é guardado e volta quando a versão 17.0 ou esta opção estiver desligada." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "O chat e o rastreador de missões ficam sobre um vidro mais firme, para que as palavras se leiam sobre paisagens claras: fundo do chat em pelo menos 55%, painel do rastreador em pelo menos 78%. Um fundo mais forte que você escolheu continua. Fundo do chat em 0 ainda significa nenhum." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "O ornamento do design corre pelo topo da sua barra de ações principal: a linha estrelada de Astral, a filigrana dourada de Royal Sovereign, a geada de Glacier. Em outros temas, um divisor simples na sua cor de destaque." end
        if t["Basics"] == nil then t["Basics"] = "Básico" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Todas as opções, com as seções que pouca gente abre reunidas em Mais no fim da lista." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Todas as opções que existem, cada seção no seu lugar." end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "O que você muda aqui aparece na hora nos seus quadros reais. Desfazer volta a última mudança." end
        if t["Live preview"] == nil then t["Live preview"] = "Prévia ao vivo" end
        if t["Pick your design"] == nil then t["Pick your design"] = "Escolha seu design" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "Todos os designs Signature" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "Manter meu tema" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "A moldura ao redor do seu retrato, na arte própria do seu design." end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "Redondo, no anel fino" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "Manter meu minimapa" end
        if t["The full setup"] == nil then t["The full setup"] = "A configuração completa" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "Pular: manter tudo como estava" end
        if t["Continue"] == nil then t["Continue"] = "Continuar" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "Digite /reload para concluir o novo visual." end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "Escolha um visual, um layout e como você joga. Dá para mudar tudo depois em /fgui." end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "Suas configurações vieram junto: interruptores, layout, pacotes e comandos estão exatamente como você deixou. Escolha um visual novo ou mantenha o seu." end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "Digite |cffffff00/reload|r para concluir o novo visual." end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "Boas-vindas à 17.0. Tudo está em |cffffff00/fgui|r quando quiser mudar." end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "Molduras de retrato nos designs redesenhados" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anel fino do minimapa" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "Forma da moldura do retrato" end
        if t["Diamond"] == nil then t["Diamond"] = "Losango" end
        if t["Rounded"] == nil then t["Rounded"] = "Arredondada" end
        if t["Clipped"] == nil then t["Clipped"] = "Chanfrada" end
        if t["Square"] == nil then t["Square"] = "Quadrada" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "Em Astral, Royal Sovereign, Glacier e nos outros designs redesenhados, o retrato do seu quadro, do seu alvo e do seu foco fica na moldura ornamentada do design, na forma que você escolher em Forma da moldura do retrato. Desligado: o anel Starcut, como na 16.x." end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "O minimapa redondo fica num anel fino na sua cor de destaque, com marcações ao redor e um pequeno N no topo, para que o mapa inteiro apareça. Desligado: o anel e a bússola do formato do seu minimapa, como na 16.x." end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "A moldura ao redor do seu retrato em Astral, Royal Sovereign, Glacier e nos outros designs redesenhados: um losango, um quadrado arredondado, um quadrado de cantos chanfrados ou um quadrado simples. Cada design desenha a sua." end
    end
end
do
    local t = ns.locales.itIT
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "La disposizione 17.0" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "Tieni la mia disposizione" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "La disposizione 17.0 mette ogni pannello dove lo prevede il nuovo aspetto, a misura del tuo schermo: il tuo riquadro e quello del bersaglio uno di fronte all'altro, una grande barra delle azioni, la minimappa rotonda nel suo anello. /fgui layout17 back rimette i pannelli." end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "ogni pannello dove lo prevede l'aspetto 17.0, a misura di schermo; back li rimette" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "Nessuna disposizione 17.0 da annullare." end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "I tuoi pannelli sono tornati dov'erano prima della disposizione 17.0." end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "La disposizione 17.0 è attiva. |cffffff00/fgui layout17 back|r rimette i pannelli." end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "di nuovo il benvenuto della 17.0: design, disposizione e ruolo" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Divisore sopra la barra delle azioni" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat e missioni su vetro leggibile" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Ogni pannello nel design della 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Finché la versione 17.0 è attiva, chat, borse, tracciamento delle missioni, minimappa, barre e ogni finestra indossano il design scelto nello studio della 17.0: i suoi colori, il suo ornamento e la sua cornice delle finestre. Il tuo tema 16.x resta salvato e torna quando la versione 17.0 o questa opzione sono disattivate." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "La chat e l'elenco delle missioni stanno su un vetro più deciso, così le parole si leggono anche su paesaggi chiari: sfondo della chat almeno al 55%, pannello dell'elenco almeno al 78%. Uno sfondo più forte che hai scelto resta. Sfondo della chat a 0 significa sempre nessuno." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "L'ornamento del design corre lungo il bordo superiore della tua barra delle azioni principale: la linea stellata di Astral, la filigrana dorata di Royal Sovereign, la brina di Glacier. Negli altri temi, un semplice divisore nel tuo colore d'accento." end
        if t["Basics"] == nil then t["Basics"] = "Essenziali" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Tutte le opzioni, con le sezioni che pochi aprono raccolte sotto Altro in fondo all'elenco." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Tutte le opzioni che ci sono, ogni sezione al suo posto." end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "Quello che cambi qui si vede subito sui tuoi riquadri veri. Annulla rimette l'ultima modifica." end
        if t["Live preview"] == nil then t["Live preview"] = "Anteprima dal vivo" end
        if t["Pick your design"] == nil then t["Pick your design"] = "Scegli il tuo design" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "Tutti i design Signature" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "Tieni il mio tema" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "La cornice intorno al tuo ritratto, con l'arte del tuo design." end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "Rotonda, nell'anello sottile" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "Tieni la mia minimappa" end
        if t["The full setup"] == nil then t["The full setup"] = "La configurazione completa" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "Salta: lascia tutto com'era" end
        if t["Continue"] == nil then t["Continue"] = "Continua" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "Scrivi /reload per completare il nuovo aspetto." end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "Scegli un aspetto, una disposizione e come giochi. Puoi cambiare tutto più tardi in /fgui." end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "Le tue impostazioni ti hanno seguito: interruttori, disposizione, pacchetti e comandi sono esattamente come li hai lasciati. Scegli un nuovo aspetto o tieni il tuo." end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "Scrivi |cffffff00/reload|r per completare il nuovo aspetto." end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "Benvenuto nella 17.0. Trovi tutto in |cffffff00/fgui|r quando vuoi cambiarlo." end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "Cornici del ritratto nei design ridisegnati" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anello sottile della minimappa" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "Forma della cornice del ritratto" end
        if t["Diamond"] == nil then t["Diamond"] = "Rombo" end
        if t["Rounded"] == nil then t["Rounded"] = "Arrotondata" end
        if t["Clipped"] == nil then t["Clipped"] = "Smussata" end
        if t["Square"] == nil then t["Square"] = "Quadrata" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "In Astral, Royal Sovereign, Glacier e negli altri design ridisegnati, il ritratto del tuo riquadro, del bersaglio e del focus sta nella cornice decorata del design, nella forma che scegli in Forma della cornice del ritratto. Disattivato: l'anello Starcut, come nella 16.x." end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "La minimappa rotonda sta in un anello sottile nel tuo colore d'accento, con tacche tutto intorno e una piccola N in alto, così si vede tutta la mappa. Disattivato: l'anello e la bussola della forma della tua minimappa, come nella 16.x." end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "La cornice intorno al tuo ritratto in Astral, Royal Sovereign, Glacier e negli altri design ridisegnati: un rombo, un quadrato arrotondato, un quadrato con gli angoli smussati o un quadrato semplice. Ogni design disegna la sua." end
    end
end
do
    local t = ns.locales.koKR
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "17.0 배치" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "내 배치 유지" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "17.0 배치는 모든 창을 새 모습이 정한 자리에 화면 크기에 맞춰 놓습니다: 내 프레임과 대상 프레임이 마주 보고, 큰 행동 단축바 하나, 고리 안의 둥근 미니맵. /fgui layout17 back으로 창을 되돌립니다." end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "모든 창을 17.0 모습의 자리에 화면 크기에 맞춰 배치; back은 되돌리기" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "되돌릴 17.0 배치가 없습니다." end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "창이 17.0 배치 전 자리로 돌아갔습니다." end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "17.0 배치를 적용했습니다. |cffffff00/fgui layout17 back|r으로 창을 되돌립니다." end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "17.0 환영 창 다시 보기: 디자인, 배치, 역할" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "행동 단축바 위 구분선" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "읽기 쉬운 유리 위의 대화창과 퀘스트" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "모든 패널을 17.0 디자인으로" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "17.0 빌드가 켜져 있는 동안 대화창, 가방, 퀘스트 추적기, 미니맵, 단축바와 모든 창이 17.0 스튜디오에서 고른 디자인을 입습니다: 그 색상, 장식, 창 테두리. 16.x 테마는 저장되어 있다가 17.0 빌드나 이 설정이 꺼지면 돌아옵니다." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "대화창과 퀘스트 추적기가 더 짙은 유리 위에 놓여 밝은 풍경 위에서도 글자가 잘 읽힙니다: 대화창 배경은 최소 55%, 추적기 패널은 최소 78%. 직접 고른 더 짙은 배경은 그대로입니다. 대화창 배경 0은 여전히 배경 없음입니다." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "디자인의 장식이 주 행동 단축바 위쪽을 따라 놓입니다: Astral의 별빛 선, Royal Sovereign의 금빛 세공, Glacier의 서리. 다른 테마에서는 강조 색의 단순한 구분선입니다." end
        if t["Basics"] == nil then t["Basics"] = "기본" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "모든 설정, 잘 열지 않는 구역은 목록 끝의 더 보기에 모아 둡니다." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "모든 설정, 구역마다 제자리에." end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "여기서 바꾼 것은 실제 프레임에 바로 보입니다. 실행 취소는 마지막 변경을 되돌립니다." end
        if t["Live preview"] == nil then t["Live preview"] = "실시간 미리보기" end
        if t["Pick your design"] == nil then t["Pick your design"] = "디자인 고르기" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "모든 Signature 디자인" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "내 테마 유지" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "초상화를 두르는 테두리, 디자인 고유의 그림으로." end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "둥글게, 얇은 고리 안에" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "내 미니맵 유지" end
        if t["The full setup"] == nil then t["The full setup"] = "전체 설정" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "건너뛰기: 모두 그대로 두기" end
        if t["Continue"] == nil then t["Continue"] = "계속" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "새 모습을 마치려면 /reload를 입력하세요." end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "모습, 배치, 플레이 방식을 고르세요. 나중에 /fgui에서 모두 바꿀 수 있습니다." end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "설정이 그대로 옮겨졌습니다: 스위치, 배치, 팩, 명령어가 두고 간 그대로입니다. 새 모습을 고르거나 지금 모습을 유지하세요." end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "새 모습을 마치려면 |cffffff00/reload|r를 입력하세요." end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "17.0에 오신 것을 환영합니다. 바꾸고 싶을 때는 언제든 |cffffff00/fgui|r에 있습니다." end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "새로 그린 디자인의 초상화 테두리" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "얇은 미니맵 고리" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "초상화 테두리 모양" end
        if t["Diamond"] == nil then t["Diamond"] = "마름모" end
        if t["Rounded"] == nil then t["Rounded"] = "둥근 모서리" end
        if t["Clipped"] == nil then t["Clipped"] = "깎은 모서리" end
        if t["Square"] == nil then t["Square"] = "사각형" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "Astral, Royal Sovereign, Glacier 및 새로 그린 다른 디자인에서는 내 프레임, 대상, 주시 대상의 초상화가 디자인의 장식 테두리 안에 들어가며, 모양은 초상화 테두리 모양에서 고릅니다. 끄면 16.x처럼 Starcut 고리가 나옵니다." end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "둥근 미니맵이 강조 색의 얇은 고리 안에 들어가며, 둘레에 눈금과 위쪽에 작은 N이 있어 지도 전체가 보입니다. 끄면 16.x처럼 미니맵 모양의 고리와 나침반이 나옵니다." end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "Astral, Royal Sovereign, Glacier 및 새로 그린 다른 디자인에서 초상화를 두르는 테두리: 마름모, 둥근 사각형, 모서리를 깎은 사각형 또는 단순한 사각형. 디자인마다 직접 그립니다." end
    end
end
do
    local t = ns.locales.zhCN
    if type(t) == "table" then
        if t["The 17.0 layout"] == nil then t["The 17.0 layout"] = "17.0 布局" end
        if t["Keep my layout"] == nil then t["Keep my layout"] = "保留我的布局" end
        if t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] == nil then t["The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."] = "17.0 布局把每个面板放到新外观中的位置，并按你的屏幕调整大小：你的框体与目标框体相对，一条大动作条，圆形小地图置于环中。/fgui layout17 back 可把面板放回原处。" end
        if t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] == nil then t["every panel where the 17.0 look has it, sized for your screen; back puts them back"] = "每个面板放到 17.0 外观中的位置，按屏幕调整大小；back 放回原处" end
        if t["No 17.0 layout to go back from."] == nil then t["No 17.0 layout to go back from."] = "没有可撤销的 17.0 布局。" end
        if t["Your panels are back where they were before the 17.0 layout."] == nil then t["Your panels are back where they were before the 17.0 layout."] = "你的面板已回到 17.0 布局之前的位置。" end
        if t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] == nil then t["The 17.0 layout is on. |cffffff00/fgui layout17 back|r puts your panels back."] = "17.0 布局已启用。|cffffff00/fgui layout17 back|r 可把面板放回原处。" end
        if t["the 17.0 welcome again: design, layout and role"] == nil then t["the 17.0 welcome again: design, layout and role"] = "再次打开 17.0 欢迎界面：设计、布局和职责" end
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "动作条上方的分隔线" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "可读玻璃上的聊天与任务" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "所有面板采用 17.0 设计" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "17.0 版本开启时，聊天、背包、任务追踪、小地图、动作条和每个窗口都采用你在 17.0 工作室中选择的设计：它的颜色、纹饰和窗口边框。你自己的 16.x 主题会被保留，在 17.0 版本或此选项关闭时恢复。" end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "聊天框和任务追踪器置于更厚实的玻璃上，在明亮的场景前文字依然清晰：聊天背景至少 55%，追踪器面板至少 78%。你选的更深背景保持不变。聊天背景为 0 仍表示没有背景。" end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "设计的装饰沿着你主动作条的顶部：Astral 的星光线、Royal Sovereign 的金色花纹、Glacier 的霜花。其他主题上则是你强调色的普通分隔线。" end
        if t["Basics"] == nil then t["Basics"] = "基础" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "所有选项，很少打开的分区收在列表底部的“更多”里。" end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "所有选项，每个分区各在其位。" end
        if t["What you change here shows on your real frames at once. Undo puts back the last change."] == nil then t["What you change here shows on your real frames at once. Undo puts back the last change."] = "在这里的改动会立刻显示在你真实的框体上。撤销会还原上一次改动。" end
        if t["Live preview"] == nil then t["Live preview"] = "实时预览" end
        if t["Pick your design"] == nil then t["Pick your design"] = "选择你的设计" end
        if t["All Signature designs"] == nil then t["All Signature designs"] = "全部 Signature 设计" end
        if t["Keep my theme"] == nil then t["Keep my theme"] = "保留我的主题" end
        if t["The frame round your portrait, in your design's own art."] == nil then t["The frame round your portrait, in your design's own art."] = "环绕头像的边框，用你设计自己的美术。" end
        if t["Round, in the slim ring"] == nil then t["Round, in the slim ring"] = "圆形，置于细环中" end
        if t["Keep my minimap"] == nil then t["Keep my minimap"] = "保留我的小地图" end
        if t["The full setup"] == nil then t["The full setup"] = "完整设置" end
        if t["Skip: keep everything as it was"] == nil then t["Skip: keep everything as it was"] = "跳过：一切保持原样" end
        if t["Continue"] == nil then t["Continue"] = "继续" end
        if t["Type /reload to finish the new look."] == nil then t["Type /reload to finish the new look."] = "输入 /reload 完成新外观。" end
        if t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] == nil then t["Pick a look, a layout and how you play. You can change any of it later in /fgui."] = "选择外观、布局和你的玩法。之后都可以在 /fgui 中修改。" end
        if t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] == nil then t["Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."] = "你的设置都已带过来：开关、布局、插件包和命令都和你离开时完全一样。选一个新外观，或保留你的。" end
        if t["Type |cffffff00/reload|r to finish the new look."] == nil then t["Type |cffffff00/reload|r to finish the new look."] = "输入 |cffffff00/reload|r 完成新外观。" end
        if t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] == nil then t["Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it."] = "欢迎来到 17.0。想修改时，一切都在 |cffffff00/fgui|r 里。" end
        if t["Portrait bezels in the redrawn designs"] == nil then t["Portrait bezels in the redrawn designs"] = "重绘设计中的头像边框" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "细小地图环" end
        if t["Portrait frame shape"] == nil then t["Portrait frame shape"] = "头像边框形状" end
        if t["Diamond"] == nil then t["Diamond"] = "菱形" end
        if t["Rounded"] == nil then t["Rounded"] = "圆角" end
        if t["Clipped"] == nil then t["Clipped"] = "切角" end
        if t["Square"] == nil then t["Square"] = "方形" end
        if t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] == nil then t["In Astral, Royal Sovereign, Glacier and the other redrawn designs, the portrait on your frame, your target's and your focus's sits in the design's own ornate bezel, in the shape you choose under Portrait frame shape. Off: the Starcut ring, as in 16.x."] = "在 Astral、Royal Sovereign、Glacier 及其他重绘设计中，你的框体、目标和焦点的头像会嵌在该设计的华丽边框里，形状在“头像边框形状”中选择。关闭：如 16.x 那样使用 Starcut 圆环。" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "圆形小地图置于你强调色的细环中，四周有刻度，顶部有一个小 N，让整张地图都能看见。关闭：如 16.x 那样使用你小地图形状的圆环和罗盘。" end
        if t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] == nil then t["The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own."] = "在 Astral、Royal Sovereign、Glacier 及其他重绘设计中环绕头像的边框：菱形、圆角方形、切角方形或普通方形。每个设计都有自己的画法。" end
    end
end

-- (17.0) What's new in 17.0.0, in every language.
if type(ns.locales.deDE) == "table" then
    ns.locales.deDE["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "17.0 ist ein Remaster: Ein Willkommen lässt dich Astral, Royal Sovereign oder Glacier, ein Layout und deine Rolle wählen. Alle Einstellungen aus 16.2 sind mitgekommen; /fgui welcome öffnet es wieder."
    ns.locales.deDE["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "Porträts sitzen im verzierten Rahmen des Designs, in vier Formen: Raute, abgerundet, abgeschrägt oder Quadrat."
    ns.locales.deDE["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "Eine runde Minikarte sitzt in einem schmalen Ring mit N, deine Aktionsleisten tragen die Trennlinie des Designs, und Chat und Quests liegen auf lesbarem Glas."
    ns.locales.deDE["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "Einstellungen: Grundlagen, Mehr oder Alles, und eine Live-Vorschau neben Aussehen und Themen sowie Fenster und Leisten."
end
if type(ns.locales.frFR) == "table" then
    ns.locales.frFR["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "La 17.0 est un remaster : un accueil vous fait choisir Astral, Royal Sovereign ou Glacier, une disposition et votre rôle. Tous vos réglages de la 16.2 ont suivi ; /fgui welcome le rouvre."
    ns.locales.frFR["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "Les portraits sont sertis dans le cadre propre au design, en quatre formes : losange, arrondi, biseauté ou carré."
    ns.locales.frFR["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "Une minicarte ronde est entourée d'un anneau fin avec un N, vos barres d'action portent le séparateur du design, et le chat et les quêtes reposent sur un verre lisible."
    ns.locales.frFR["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "Réglages : Essentiel, Plus ou Tout, et un aperçu en direct à côté d'Apparence et thèmes et de Cadres et barres."
end
if type(ns.locales.esES) == "table" then
    ns.locales.esES["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "La 17.0 es un remaster: una bienvenida te deja elegir Astral, Royal Sovereign o Glacier, una disposición y tu rol. Todos tus ajustes de la 16.2 te acompañan; /fgui welcome la vuelve a abrir."
    ns.locales.esES["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "Los retratos van en el marco propio del diseño, con cuatro formas: rombo, redondeado, achaflanado o cuadrado."
    ns.locales.esES["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "Un minimapa redondo va en un anillo fino con una N, tus barras de acción llevan el separador del diseño, y el chat y las misiones van sobre cristal legible."
    ns.locales.esES["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "Ajustes: Básico, Más o Todo, y una vista previa en directo junto a Aspecto y temas y Marcos y barras."
end
if type(ns.locales.ruRU) == "table" then
    ns.locales.ruRU["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "17.0 — это ремастер: приветствие позволяет выбрать Astral, Royal Sovereign или Glacier, расположение и роль. Все настройки 16.2 перенесены; /fgui welcome открывает его снова."
    ns.locales.ruRU["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "Портреты помещаются в собственную рамку стиля четырёх форм: ромб, скруглённая, со срезанными углами или квадрат."
    ns.locales.ruRU["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "Круглая миникарта помещается в тонкое кольцо с буквой N, панели действий получают разделитель стиля, а чат и задания лежат на читаемом стекле."
    ns.locales.ruRU["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "Настройки: «Основное», «Ещё» или «Все», и живой предпросмотр рядом с разделами «Вид и темы» и «Рамки и панели»."
end
if type(ns.locales.ptBR) == "table" then
    ns.locales.ptBR["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "A 17.0 é um remaster: uma tela de boas-vindas deixa você escolher Astral, Royal Sovereign ou Glacier, um layout e sua função. Todas as configurações da 16.2 vieram junto; /fgui welcome abre de novo."
    ns.locales.ptBR["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "Os retratos ficam na moldura própria do design, em quatro formas: losango, arredondada, chanfrada ou quadrada."
    ns.locales.ptBR["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "Um minimapa redondo fica num anel fino com um N, suas barras de ações usam o divisor do design, e o chat e as missões ficam sobre vidro legível."
    ns.locales.ptBR["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "Configurações: Básico, Mais ou Tudo, e uma prévia ao vivo ao lado de Visual e temas e de Quadros e barras."
end
if type(ns.locales.itIT) == "table" then
    ns.locales.itIT["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "La 17.0 è un remaster: un benvenuto ti fa scegliere Astral, Royal Sovereign o Glacier, una disposizione e il tuo ruolo. Tutte le impostazioni della 16.2 ti hanno seguito; /fgui welcome lo riapre."
    ns.locales.itIT["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "I ritratti stanno nella cornice del design, in quattro forme: rombo, arrotondata, smussata o quadrata."
    ns.locales.itIT["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "Una minimappa rotonda sta in un anello sottile con una N, le barre delle azioni portano il divisore del design, e chat e missioni stanno su vetro leggibile."
    ns.locales.itIT["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "Impostazioni: Essenziali, Altro o Tutto, e un'anteprima dal vivo accanto ad Aspetto e temi e a Riquadri e barre."
end
if type(ns.locales.koKR) == "table" then
    ns.locales.koKR["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "17.0은 리마스터입니다: 환영 창에서 Astral, Royal Sovereign, Glacier 중 디자인과 배치, 역할을 고릅니다. 16.2 설정은 모두 그대로 옮겨졌고, /fgui welcome으로 다시 열 수 있습니다."
    ns.locales.koKR["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "초상화가 디자인 고유의 테두리 안에 들어가며, 모양은 마름모, 둥근 모서리, 깎은 모서리, 사각형 네 가지입니다."
    ns.locales.koKR["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "둥근 미니맵이 N이 있는 얇은 고리 안에 들어가고, 행동 단축바에 디자인의 구분선이 생기며, 대화창과 퀘스트는 읽기 쉬운 유리 위에 놓입니다."
    ns.locales.koKR["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "설정: 기본, 더 보기, 전체 중 고르고, 모양 및 테마와 프레임 및 바 옆에 실시간 미리보기가 나옵니다."
end
if type(ns.locales.zhCN) == "table" then
    ns.locales.zhCN["17.0 is a remaster: a welcome lets you pick Astral, Royal Sovereign or Glacier, a layout and your role. Every 16.2 setting came along; /fgui welcome opens it again."] = "17.0 是一次重制：欢迎界面让你选择 Astral、Royal Sovereign 或 Glacier、一种布局和你的职责。16.2 的所有设置都已带过来；/fgui welcome 可再次打开。"
    ns.locales.zhCN["Portraits sit in the design's own bezel, in four shapes: diamond, rounded, clipped or square."] = "头像嵌在设计自己的边框中，共四种形状：菱形、圆角、切角或方形。"
    ns.locales.zhCN["A round minimap sits in a slim ring with an N, your action bars wear the design's divider, and chat and quests sit on glass you can read."] = "圆形小地图置于带 N 的细环中，动作条带上设计的分隔线，聊天与任务置于可读的玻璃上。"
    ns.locales.zhCN["Settings: Basics, More or Everything, and a live preview beside Look and themes and Frames and bars."] = "设置：基础、更多或全部，并在“外观与主题”和“框体与动作条”旁显示实时预览。"
end

-- (17.0 in Fantasy Glass UI: commands, help and greetings) The words of 17.0's place in /fgui help, the /reload
-- line when the 17.0 HUD is switched in a session, and the classic welcome and layout17 while 17.0 is loaded.
do
    local K = {
        "the 17.0 studio: your frames, design and layout",
        "the 17.0 guided setup",
        "place the 17.0 frames (drag, then Review and Apply to keep it)",
        "the 17.0 studio settings",
        "the 17.0 frames on (off: the game's own, or the 16.x frames after a /reload)",
        "find a 17.0 setting",
        "17.0 placement: where the frames sit and how they fit",
        "17.0 frame presets",
        "raid formation",
        "how 17.0 is doing",
        "17.0 profiles: copy from a character, history",
        "17.0 out of its safe mode",
        "the 16.x settings window",
        "the 16.x command of that name",
        "a 17.0 command, whatever the core has",
        "The 17.0 frames were switched on or off: type /reload to put the right frames in place.",
        "With the 17.0 frames, the setup is |cffffff00/fgui setup|r. This welcome is for the classic frames (|cffffff00/fgui classic|r).",
        "The 17.0 frames are placed with |cffffff00/fgui move|r; this layout places the other panels.",
        "moves the minimap, bags, quest list and bars (/fgui move places the 17.0 frames)",
    }
    local T = {
        deDE = {
            "das 17.0-Studio: deine Rahmen, dein Design und dein Layout",
            "die geführte Einrichtung von 17.0",
            "die 17.0-Rahmen platzieren (ziehen, dann Prüfen und Übernehmen, um es zu behalten)",
            "die Einstellungen des 17.0-Studios",
            "die 17.0-Rahmen an (aus: die des Spiels, oder nach einem /reload die Rahmen von 16.x)",
            "eine Einstellung von 17.0 finden",
            "Platzierung in 17.0: wo die Rahmen sitzen und wie sie passen",
            "Rahmenvorlagen von 17.0",
            "Schlachtzugsaufstellung",
            "wie es 17.0 geht",
            "Profile von 17.0: von einem Charakter kopieren, Verlauf",
            "17.0 aus seinem abgesicherten Modus holen",
            "das Einstellungsfenster von 16.x",
            "der gleichnamige Befehl von 16.x",
            "ein Befehl von 17.0, egal was der Kern hat",
            "Die 17.0-Rahmen wurden an- oder ausgeschaltet: tippe /reload, damit die richtigen Rahmen an ihrem Platz sind.",
            "Mit den 17.0-Rahmen ist die Einrichtung |cffffff00/fgui setup|r. Dieses Willkommen ist für die klassischen Rahmen (|cffffff00/fgui classic|r).",
            "Die 17.0-Rahmen werden mit |cffffff00/fgui move|r platziert; dieses Layout platziert die anderen Fenster.",
            "verschiebt Minikarte, Taschen, Questliste und Leisten (/fgui move platziert die 17.0-Rahmen)",
        },
        frFR = {
            "le studio 17.0 : vos cadres, votre design et votre disposition",
            "la configuration guidée de la 17.0",
            "placer les cadres 17.0 (faites glisser, puis Vérifier et Appliquer pour garder)",
            "les réglages du studio 17.0",
            "les cadres 17.0 activés (désactivés : ceux du jeu, ou les cadres 16.x après un /reload)",
            "trouver un réglage de la 17.0",
            "placement 17.0 : où sont les cadres et comment ils tiennent",
            "préréglages de cadres 17.0",
            "formation de raid",
            "l'état de la 17.0",
            "profils 17.0 : copier depuis un personnage, historique",
            "sortir la 17.0 de son mode sans échec",
            "la fenêtre des réglages 16.x",
            "la commande 16.x du même nom",
            "une commande 17.0, quoi qu'ait le noyau",
            "Les cadres 17.0 ont été activés ou désactivés : tapez /reload pour mettre les bons cadres en place.",
            "Avec les cadres 17.0, la configuration est |cffffff00/fgui setup|r. Cet accueil est pour les cadres classiques (|cffffff00/fgui classic|r).",
            "Les cadres 17.0 se placent avec |cffffff00/fgui move|r ; cette disposition place les autres panneaux.",
            "déplace la minicarte, les sacs, la liste de quêtes et les barres (/fgui move place les cadres 17.0)",
        },
        esES = {
            "el estudio 17.0: tus marcos, tu diseño y tu disposición",
            "la configuración guiada de la 17.0",
            "colocar los marcos 17.0 (arrastra, luego Revisar y Aplicar para conservarlo)",
            "los ajustes del estudio 17.0",
            "los marcos 17.0 activados (desactivados: los del juego, o los marcos 16.x tras un /reload)",
            "buscar un ajuste de la 17.0",
            "colocación 17.0: dónde están los marcos y cómo encajan",
            "plantillas de marcos 17.0",
            "formación de banda",
            "cómo está la 17.0",
            "perfiles 17.0: copiar de un personaje, historial",
            "sacar la 17.0 de su modo seguro",
            "la ventana de ajustes 16.x",
            "el comando 16.x del mismo nombre",
            "un comando 17.0, tenga lo que tenga el núcleo",
            "Los marcos 17.0 se activaron o desactivaron: escribe /reload para poner los marcos correctos en su sitio.",
            "Con los marcos 17.0, la configuración es |cffffff00/fgui setup|r. Esta bienvenida es para los marcos clásicos (|cffffff00/fgui classic|r).",
            "Los marcos 17.0 se colocan con |cffffff00/fgui move|r; esta disposición coloca los demás paneles.",
            "mueve el minimapa, las bolsas, la lista de misiones y las barras (/fgui move coloca los marcos 17.0)",
        },
        itIT = {
            "lo studio 17.0: i tuoi riquadri, il design e la disposizione",
            "la configurazione guidata della 17.0",
            "posiziona i riquadri 17.0 (trascina, poi Rivedi e Applica per tenerlo)",
            "le impostazioni dello studio 17.0",
            "i riquadri 17.0 attivi (disattivi: quelli del gioco, o i riquadri 16.x dopo un /reload)",
            "trova un'impostazione della 17.0",
            "posizionamento 17.0: dove stanno i riquadri e come si adattano",
            "modelli di riquadri 17.0",
            "formazione dell'incursione",
            "lo stato della 17.0",
            "profili 17.0: copia da un personaggio, cronologia",
            "la 17.0 fuori dalla sua modalità sicura",
            "la finestra delle impostazioni 16.x",
            "il comando 16.x con quel nome",
            "un comando 17.0, qualunque cosa abbia il nucleo",
            "I riquadri 17.0 sono stati attivati o disattivati: scrivi /reload per mettere al loro posto i riquadri giusti.",
            "Con i riquadri 17.0, la configurazione è |cffffff00/fgui setup|r. Questo benvenuto è per i riquadri classici (|cffffff00/fgui classic|r).",
            "I riquadri 17.0 si posizionano con |cffffff00/fgui move|r; questa disposizione posiziona gli altri pannelli.",
            "sposta minimappa, borse, elenco missioni e barre (/fgui move posiziona i riquadri 17.0)",
        },
        ptBR = {
            "o estúdio 17.0: seus quadros, design e layout",
            "a configuração guiada da 17.0",
            "posicionar os quadros 17.0 (arraste, depois Revisar e Aplicar para manter)",
            "as configurações do estúdio 17.0",
            "os quadros 17.0 ligados (desligados: os do jogo, ou os quadros 16.x após um /reload)",
            "encontrar uma configuração da 17.0",
            "posicionamento 17.0: onde ficam os quadros e como cabem",
            "predefinições de quadros 17.0",
            "formação de raide",
            "como está a 17.0",
            "perfis 17.0: copiar de um personagem, histórico",
            "tirar a 17.0 do modo seguro",
            "a janela de configurações 16.x",
            "o comando 16.x com esse nome",
            "um comando 17.0, seja o que for que o núcleo tenha",
            "Os quadros 17.0 foram ligados ou desligados: digite /reload para colocar os quadros certos no lugar.",
            "Com os quadros 17.0, a configuração é |cffffff00/fgui setup|r. Estas boas-vindas são para os quadros clássicos (|cffffff00/fgui classic|r).",
            "Os quadros 17.0 são posicionados com |cffffff00/fgui move|r; este layout posiciona os outros painéis.",
            "move o minimapa, as bolsas, a lista de missões e as barras (/fgui move posiciona os quadros 17.0)",
        },
        ruRU = {
            "студия 17.0: ваши рамки, оформление и раскладка",
            "пошаговая настройка 17.0",
            "расставить рамки 17.0 (перетащите, затем «Проверить» и «Применить», чтобы сохранить)",
            "настройки студии 17.0",
            "рамки 17.0 включены (выключены: рамки игры или, после /reload, рамки 16.x)",
            "найти настройку 17.0",
            "расстановка 17.0: где стоят рамки и как они помещаются",
            "шаблоны рамок 17.0",
            "построение рейда",
            "состояние 17.0",
            "профили 17.0: копирование с персонажа, история",
            "вывести 17.0 из безопасного режима",
            "окно настроек 16.x",
            "команда 16.x с этим именем",
            "команда 17.0, что бы ни было в ядре",
            "Рамки 17.0 включены или выключены: введите /reload, чтобы поставить на место нужные рамки.",
            "С рамками 17.0 настройка — |cffffff00/fgui setup|r. Это приветствие — для классических рамок (|cffffff00/fgui classic|r).",
            "Рамки 17.0 расставляются через |cffffff00/fgui move|r; эта раскладка расставляет остальные панели.",
            "перемещает миникарту, сумки, список заданий и панели (/fgui move расставляет рамки 17.0)",
        },
        koKR = {
            "17.0 스튜디오: 프레임, 디자인, 배치",
            "17.0 안내 설정",
            "17.0 프레임 배치 (끌어 놓은 뒤 검토와 적용을 눌러 저장)",
            "17.0 스튜디오 설정",
            "17.0 프레임 켜기 (끄면 게임 기본 프레임, 또는 /reload 후 16.x 프레임)",
            "17.0 설정 찾기",
            "17.0 배치: 프레임의 위치와 크기 맞춤",
            "17.0 프레임 사전 설정",
            "공격대 대형",
            "17.0 상태",
            "17.0 프로필: 캐릭터에서 복사, 기록",
            "17.0 안전 모드 해제",
            "16.x 설정 창",
            "같은 이름의 16.x 명령",
            "코어에 무엇이 있든 17.0 명령",
            "17.0 프레임이 켜지거나 꺼졌습니다: 알맞은 프레임을 제자리에 두려면 /reload를 입력하세요.",
            "17.0 프레임에서는 설정이 |cffffff00/fgui setup|r입니다. 이 환영 화면은 클래식 프레임용입니다 (|cffffff00/fgui classic|r).",
            "17.0 프레임은 |cffffff00/fgui move|r로 배치합니다. 이 배치는 나머지 창을 배치합니다.",
            "미니맵, 가방, 퀘스트 목록, 바를 옮깁니다 (/fgui move는 17.0 프레임을 배치합니다)",
        },
        zhCN = {
            "17.0 工作室：你的框体、设计和布局",
            "17.0 引导设置",
            "放置 17.0 框体（拖动，然后点审阅和应用以保留）",
            "17.0 工作室设置",
            "开启 17.0 框体（关闭：游戏自带框体，或 /reload 后的 16.x 框体）",
            "查找 17.0 设置",
            "17.0 布置：框体的位置与适配",
            "17.0 框体预设",
            "团队阵型",
            "17.0 的状态",
            "17.0 配置文件：从角色复制、历史",
            "让 17.0 退出安全模式",
            "16.x 设置窗口",
            "同名的 16.x 命令",
            "17.0 命令，无论核心有什么",
            "17.0 框体已开启或关闭：输入 /reload 让正确的框体就位。",
            "使用 17.0 框体时，设置是 |cffffff00/fgui setup|r。此欢迎界面用于经典框体（|cffffff00/fgui classic|r）。",
            "17.0 框体用 |cffffff00/fgui move|r 放置；此布局放置其他面板。",
            "移动小地图、背包、任务列表和动作条（/fgui move 放置 17.0 框体）",
        },
    }
    for lang, words in pairs(T) do
        local t = ns.locales[lang]
        if type(t) == "table" then
            for i, key in ipairs(K) do
                if t[key] == nil and words[i] then t[key] = words[i] end
            end
        end
    end
end
-- (17.0) What's new in 17.0.0, the Remastered build taking over.

if type(ns.locales.deDE) == "table" then
    ns.locales.deDE["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Die Remastered-Rahmen von 17.0 übernehmen: dein Rahmen und dein Ziel, Gruppe, Schlachtzug, Zauber, Auren und Klassenressourcen, mit Gesundheit, die auch dort erscheint, wo das Spiel die Zahlen verbirgt."
    ns.locales.deDE["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui öffnet das Studio von 17.0: neun Designs, Anordnungen, Porträts und ein Prüfschritt, bevor etwas gespeichert wird. /fgui move platziert deine Rahmen."
    ns.locales.deDE["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Chat, Taschen, Minikarte, Questliste und Leisten tragen das Design, das du im Studio wählst."
    ns.locales.deDE["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Nichts geht verloren: /fgui classic öffnet die klassischen Einstellungen und /fgui move more verschiebt den Rest."
end
if type(ns.locales.frFR) == "table" then
    ns.locales.frFR["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Les cadres Remastered de la 17.0 prennent le relais : votre cadre et votre cible, groupe, raid, sorts, auras et ressources de classe, avec une santé visible même quand le jeu cache les chiffres."
    ns.locales.frFR["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui ouvre le studio de la 17.0 : neuf designs, dispositions, portraits et une étape de revue avant de garder quoi que ce soit. /fgui move place vos cadres."
    ns.locales.frFR["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Le chat, les sacs, la minicarte, la liste des quêtes et les barres portent le design choisi dans le studio."
    ns.locales.frFR["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Rien n'est perdu : /fgui classic ouvre les réglages classiques et /fgui move more déplace le reste."
end
if type(ns.locales.esES) == "table" then
    ns.locales.esES["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Los marcos Remastered de la 17.0 toman el relevo: tu marco y tu objetivo, grupo, banda, hechizos, auras y recursos de clase, con salud que se ve incluso donde el juego oculta los números."
    ns.locales.esES["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui abre el estudio de la 17.0: nueve diseños, disposiciones, retratos y un paso de revisión antes de guardar nada. /fgui move coloca tus marcos."
    ns.locales.esES["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "El chat, las bolsas, el minimapa, la lista de misiones y las barras llevan el diseño que elijas en el estudio."
    ns.locales.esES["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "No se pierde nada: /fgui classic abre los ajustes clásicos y /fgui move more mueve el resto."
end
if type(ns.locales.ruRU) == "table" then
    ns.locales.ruRU["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Рамки Remastered из 17.0 берут всё на себя: ваша рамка и цель, группа, рейд, заклинания, ауры и ресурсы класса, со здоровьем, видимым даже там, где игра скрывает числа."
    ns.locales.ruRU["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui открывает студию 17.0: девять стилей, расположения, портреты и шаг проверки перед сохранением. /fgui move расставляет ваши рамки."
    ns.locales.ruRU["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Чат, сумки, миникарта, список заданий и панели принимают стиль, выбранный в студии."
    ns.locales.ruRU["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Ничего не теряется: /fgui classic открывает классические настройки, а /fgui move more перемещает остальное."
end
if type(ns.locales.ptBR) == "table" then
    ns.locales.ptBR["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Os quadros Remastered da 17.0 assumem: seu quadro e seu alvo, grupo, raide, magias, auras e recursos de classe, com vida que aparece mesmo onde o jogo esconde os números."
    ns.locales.ptBR["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui abre o estúdio da 17.0: nove designs, posicionamentos, retratos e uma etapa de revisão antes de guardar algo. /fgui move posiciona seus quadros."
    ns.locales.ptBR["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Chat, bolsas, minimapa, lista de missões e barras usam o design que você escolher no estúdio."
    ns.locales.ptBR["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Nada se perde: /fgui classic abre as configurações clássicas e /fgui move more move o resto."
end
if type(ns.locales.itIT) == "table" then
    ns.locales.itIT["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "I riquadri Remastered della 17.0 prendono il posto dei vecchi: il tuo riquadro e il bersaglio, gruppo, incursione, incantesimi, aure e risorse di classe, con la salute visibile anche dove il gioco nasconde i numeri."
    ns.locales.itIT["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui apre lo studio della 17.0: nove design, disposizioni, ritratti e una revisione prima di salvare qualcosa. /fgui move posiziona i tuoi riquadri."
    ns.locales.itIT["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Chat, borse, minimappa, elenco delle missioni e barre indossano il design scelto nello studio."
    ns.locales.itIT["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Non si perde nulla: /fgui classic apre le impostazioni classiche e /fgui move more sposta il resto."
end
if type(ns.locales.koKR) == "table" then
    ns.locales.koKR["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "17.0의 리마스터 프레임이 자리를 이어받습니다: 내 프레임과 대상, 파티, 공격대, 주문, 효과, 직업 자원, 게임이 숫자를 숨기는 곳에서도 생명력이 보입니다."
    ns.locales.koKR["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui로 17.0 스튜디오를 엽니다: 디자인 아홉 가지, 배치, 초상화, 저장 전 검토 단계. /fgui move로 프레임을 배치합니다."
    ns.locales.koKR["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "대화창, 가방, 미니맵, 퀘스트 목록, 바가 스튜디오에서 고른 디자인을 입습니다."
    ns.locales.koKR["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "잃는 것은 없습니다: /fgui classic은 기존 설정을 열고 /fgui move more는 나머지를 옮깁니다."
end
if type(ns.locales.zhCN) == "table" then
    ns.locales.zhCN["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "17.0 的重制框体全面接管：你的框体和目标、小队、团队、施法、光环和职业资源，即使游戏隐藏数值，生命值也能显示。"
    ns.locales.zhCN["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui 打开 17.0 工作室：九种设计、布局、头像，以及保存前的审核步骤。/fgui move 放置你的框体。"
    ns.locales.zhCN["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "聊天框、背包、小地图、任务列表和动作条都穿上你在工作室中选择的设计。"
    ns.locales.zhCN["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "什么都没丢：/fgui classic 打开经典设置，/fgui move more 移动其余部分。"
end

-- (17.0) Retail World of Warcraft: the words for a part made for WoW: Forever alone (FantasyGlassUI/Folders.lua),
-- and for the instance rule on messages there (FantasyGlassUI/ClientValues.lua).
do
    local keys = {
        "This part is made for WoW: Forever and is off on retail World of Warcraft. /fgui check says why.",
        "The game does not let add-ons send messages to other players here. Try again outside the instance.",
    }
    local T = {
        deDE = { "Dieser Teil ist für WoW: Forever gemacht und im aktuellen World of Warcraft (Retail) aus. /fgui check sagt, warum.",
                 "Das Spiel lässt Add-ons hier keine Nachrichten an andere Spieler senden. Versuche es außerhalb der Instanz erneut." },
        frFR = { "Cette partie est faite pour WoW: Forever et reste désactivée sur World of Warcraft (Retail). /fgui check dit pourquoi.",
                 "Le jeu ne laisse pas les add-ons envoyer de messages aux autres joueurs ici. Réessayez hors de l'instance." },
        esES = { "Esta parte está hecha para WoW: Forever y está apagada en World of Warcraft (Retail). /fgui check dice por qué.",
                 "El juego no deja que los accesorios envíen mensajes a otros jugadores aquí. Inténtalo fuera de la instancia." },
        ruRU = { "Эта часть сделана для WoW: Forever и выключена в World of Warcraft (Retail). /fgui check объясняет почему.",
                 "Игра не позволяет модификациям отправлять сообщения другим игрокам здесь. Попробуйте снова вне подземелья." },
        ptBR = { "Esta parte foi feita para WoW: Forever e fica desligada no World of Warcraft (Retail). /fgui check diz por quê.",
                 "O jogo não deixa os addons enviarem mensagens a outros jogadores aqui. Tente de novo fora da instância." },
        itIT = { "Questa parte è fatta per WoW: Forever ed è spenta in World of Warcraft (Retail). /fgui check dice perché.",
                 "Il gioco non permette agli add-on di inviare messaggi agli altri giocatori qui. Riprova fuori dall'istanza." },
        koKR = { "이 기능은 WoW: Forever용이라 World of Warcraft(리테일)에서는 꺼져 있습니다. 이유는 /fgui check에서 볼 수 있습니다.",
                 "이곳에서는 게임이 애드온이 다른 플레이어에게 메시지를 보내는 것을 허용하지 않습니다. 인스턴스 밖에서 다시 시도하세요." },
        zhCN = { "此部分为 WoW: Forever 制作，在正式服《魔兽世界》中关闭。/fgui check 会说明原因。",
                 "游戏不允许插件在此处向其他玩家发送消息。请在副本外再试。" },
    }
    for code, words in pairs(T) do
        local t = ns.locales[code]
        if type(t) == "table" then
            for i, key in ipairs(keys) do
                if t[key] == nil then t[key] = words[i] end
            end
        end
    end
end
