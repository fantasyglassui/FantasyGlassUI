-- (17.0) The words of the remaster (FantasyGlassUI/Remaster17.lua and its settings), in every language.
-- Only where a language has no line for them yet.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.locales) ~= "table" then return end

do
    local t = ns.locales.deDE
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Trennlinie über der Aktionsleiste" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat und Quests auf lesbarem Glas" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Jedes Fenster im Design von 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Solange der 17.0-Build aktiv ist, tragen Chat, Taschen, Questverfolgung, Minikarte, Leisten und jedes Fenster das Design, das du im 17.0-Studio gewählt hast: seine Farben, sein Ornament und seinen Fensterrahmen. Dein eigenes 16.x-Design bleibt gespeichert und kehrt zurück, wenn der 17.0-Build oder diese Option aus ist." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "Chat und Questverfolgung liegen auf festerem Glas, damit ihre Schrift auch vor hellen Landschaften lesbar bleibt: der Chathintergrund mindestens 55 %, die Fläche der Questverfolgung mindestens 78 %. Ein stärkerer Hintergrund, den du gewählt hast, bleibt. Chathintergrund 0 heißt weiterhin keiner." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "Das Ornament des Designs liegt oben an deiner Hauptaktionsleiste: Astrals Sternenlinie, Royal Sovereigns goldene Filigranarbeit, Glaciers Frost. Bei anderen Designs eine schlichte Trennlinie in deinem Akzent." end
        if t["Basics"] == nil then t["Basics"] = "Grundlagen" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Alle Optionen, die selten geöffneten Abschnitte unter Mehr am Ende der Liste gesammelt." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Alle Optionen, die es gibt, jeder Abschnitt an seinem eigenen Platz." end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Schmaler Minikartenring" end
        if t["Diamond"] == nil then t["Diamond"] = "Raute" end
        if t["Rounded"] == nil then t["Rounded"] = "Abgerundet" end
        if t["Clipped"] == nil then t["Clipped"] = "Abgeschrägt" end
        if t["Square"] == nil then t["Square"] = "Quadrat" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "Die runde Minikarte sitzt in einem schmalen Ring in deinem Akzent, mit Strichmarken rundherum und einem kleinen N oben, sodass die ganze Karte zu sehen ist. Aus: Ring und Kompass deiner Minikartenform wie in 16.x." end
    end
end
do
    local t = ns.locales.frFR
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Séparateur au-dessus de la barre d'action" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat et quêtes sur un verre lisible" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Chaque panneau dans le design 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Tant que la version 17.0 est active, la discussion, les sacs, le suivi des quêtes, la minicarte, les barres et chaque fenêtre portent le design choisi dans le studio 17.0 : ses couleurs, son ornement et sa bordure de fenêtre. Votre thème 16.x est conservé et revient quand la version 17.0 ou cette option est désactivée." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "Le chat et le suivi des quêtes reposent sur un verre plus dense, pour que leurs mots restent lisibles sur les décors clairs : fond du chat à 55 % au moins, panneau du suivi à 78 % au moins. Un fond plus fort que vous avez choisi reste. Un fond de chat à 0 signifie toujours aucun." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "L'ornement du design borde le haut de votre barre d'action principale : la ligne étoilée d'Astral, le filigrane doré de Royal Sovereign, le givre de Glacier. Sur les autres thèmes, un simple séparateur à votre accent." end
        if t["Basics"] == nil then t["Basics"] = "Essentiel" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Toutes les options, les sections rarement ouvertes regroupées sous Plus en bas de la liste." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Toutes les options, chaque section à sa place." end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anneau fin de la minicarte" end
        if t["Diamond"] == nil then t["Diamond"] = "Losange" end
        if t["Rounded"] == nil then t["Rounded"] = "Arrondi" end
        if t["Clipped"] == nil then t["Clipped"] = "Biseauté" end
        if t["Square"] == nil then t["Square"] = "Carré" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "La minicarte ronde est entourée d'un anneau fin à votre accent, avec des graduations et un petit N en haut, pour que toute la carte reste visible. Désactivé : l'anneau et la boussole de votre forme de minicarte, comme en 16.x." end
    end
end
do
    local t = ns.locales.esES
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Separador sobre la barra de acción" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat y misiones sobre cristal legible" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Cada panel con el diseño de 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Mientras la versión 17.0 esté activa, el chat, las bolsas, el seguimiento de misiones, el minimapa, las barras y cada ventana llevan el diseño que elegiste en el estudio de 17.0: sus colores, su ornamento y su marco de ventana. Tu propio tema de 16.x se guarda y vuelve cuando la versión 17.0 o esta opción están desactivadas." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "El chat y el seguimiento de misiones van sobre un cristal más firme, para que sus palabras se lean sobre paisajes claros: el fondo del chat al menos al 55 %, el panel del seguimiento al menos al 78 %. Un fondo más fuerte que hayas elegido se mantiene. Fondo del chat a 0 sigue siendo ninguno." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "El adorno del diseño recorre el borde superior de tu barra de acción principal: la línea estrellada de Astral, la filigrana dorada de Royal Sovereign, la escarcha de Glacier. En otros temas, un separador sencillo de tu color de acento." end
        if t["Basics"] == nil then t["Basics"] = "Básico" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Todas las opciones, con las secciones que poca gente abre reunidas en Más al final de la lista." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Todas las opciones que hay, cada sección en su sitio." end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anillo fino del minimapa" end
        if t["Diamond"] == nil then t["Diamond"] = "Rombo" end
        if t["Rounded"] == nil then t["Rounded"] = "Redondeado" end
        if t["Clipped"] == nil then t["Clipped"] = "Achaflanado" end
        if t["Square"] == nil then t["Square"] = "Cuadrado" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "El minimapa redondo va dentro de un anillo fino de tu color de acento, con marcas alrededor y una pequeña N arriba, para que se vea todo el mapa. Desactivado: el anillo y la brújula de la forma de tu minimapa, como en 16.x." end
    end
end
do
    local t = ns.locales.ruRU
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Разделитель над панелью действий" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Чат и задания на читаемом стекле" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Все панели в оформлении 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Пока включена сборка 17.0, чат, сумки, список заданий, миникарта, панели и все окна носят оформление, выбранное в студии 17.0: его цвета, орнамент и рамку окон. Ваша собственная тема 16.x сохраняется и вернётся, когда сборка 17.0 или эта настройка выключены." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "Чат и список заданий лежат на более плотном стекле, чтобы текст читался на светлом фоне: фон чата не меньше 55 %, панель списка заданий не меньше 78 %. Более плотный фон, выбранный вами, остаётся. Фон чата 0 по-прежнему означает без фона." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "Орнамент стиля тянется по верху основной панели действий: звёздная линия Astral, золотая филигрань Royal Sovereign, иней Glacier. В других темах — простой разделитель вашего акцентного цвета." end
        if t["Basics"] == nil then t["Basics"] = "Основное" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Все настройки, редко открываемые разделы собраны в «Ещё» в конце списка." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Все настройки, каждый раздел на своём месте." end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Тонкое кольцо миникарты" end
        if t["Diamond"] == nil then t["Diamond"] = "Ромб" end
        if t["Rounded"] == nil then t["Rounded"] = "Скруглённая" end
        if t["Clipped"] == nil then t["Clipped"] = "Со срезанными углами" end
        if t["Square"] == nil then t["Square"] = "Квадрат" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "Круглая миникарта помещается в тонкое кольцо вашего акцентного цвета с делениями вокруг и маленькой N сверху, так что видна вся карта. Выкл.: кольцо и компас вашей формы миникарты, как в 16.x." end
    end
end
do
    local t = ns.locales.ptBR
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Divisor sobre a barra de ações" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat e missões em vidro legível" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Todos os painéis no design da 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Enquanto a versão 17.0 estiver ativa, o chat, as bolsas, o rastreador de missões, o minimapa, as barras e todas as janelas usam o design escolhido no estúdio da 17.0: suas cores, seu ornamento e sua moldura de janela. Seu tema 16.x é guardado e volta quando a versão 17.0 ou esta opção estiver desligada." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "O chat e o rastreador de missões ficam sobre um vidro mais firme, para que as palavras se leiam sobre paisagens claras: fundo do chat em pelo menos 55%, painel do rastreador em pelo menos 78%. Um fundo mais forte que você escolheu continua. Fundo do chat em 0 ainda significa nenhum." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "O ornamento do design corre pelo topo da sua barra de ações principal: a linha estrelada de Astral, a filigrana dourada de Royal Sovereign, a geada de Glacier. Em outros temas, um divisor simples na sua cor de destaque." end
        if t["Basics"] == nil then t["Basics"] = "Básico" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Todas as opções, com as seções que pouca gente abre reunidas em Mais no fim da lista." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Todas as opções que existem, cada seção no seu lugar." end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anel fino do minimapa" end
        if t["Diamond"] == nil then t["Diamond"] = "Losango" end
        if t["Rounded"] == nil then t["Rounded"] = "Arredondada" end
        if t["Clipped"] == nil then t["Clipped"] = "Chanfrada" end
        if t["Square"] == nil then t["Square"] = "Quadrada" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "O minimapa redondo fica num anel fino na sua cor de destaque, com marcações ao redor e um pequeno N no topo, para que o mapa inteiro apareça. Desligado: o anel e a bússola do formato do seu minimapa, como na 16.x." end
    end
end
do
    local t = ns.locales.itIT
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "Divisore sopra la barra delle azioni" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "Chat e missioni su vetro leggibile" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "Ogni pannello nel design della 17.0" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "Finché la versione 17.0 è attiva, chat, borse, tracciamento delle missioni, minimappa, barre e ogni finestra indossano il design scelto nello studio della 17.0: i suoi colori, il suo ornamento e la sua cornice delle finestre. Il tuo tema 16.x resta salvato e torna quando la versione 17.0 o questa opzione sono disattivate." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "La chat e l'elenco delle missioni stanno su un vetro più deciso, così le parole si leggono anche su paesaggi chiari: sfondo della chat almeno al 55%, pannello dell'elenco almeno al 78%. Uno sfondo più forte che hai scelto resta. Sfondo della chat a 0 significa sempre nessuno." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "L'ornamento del design corre lungo il bordo superiore della tua barra delle azioni principale: la linea stellata di Astral, la filigrana dorata di Royal Sovereign, la brina di Glacier. Negli altri temi, un semplice divisore nel tuo colore d'accento." end
        if t["Basics"] == nil then t["Basics"] = "Essenziali" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "Tutte le opzioni, con le sezioni che pochi aprono raccolte sotto Altro in fondo all'elenco." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "Tutte le opzioni che ci sono, ogni sezione al suo posto." end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "Anello sottile della minimappa" end
        if t["Diamond"] == nil then t["Diamond"] = "Rombo" end
        if t["Rounded"] == nil then t["Rounded"] = "Arrotondata" end
        if t["Clipped"] == nil then t["Clipped"] = "Smussata" end
        if t["Square"] == nil then t["Square"] = "Quadrata" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "La minimappa rotonda sta in un anello sottile nel tuo colore d'accento, con tacche tutto intorno e una piccola N in alto, così si vede tutta la mappa. Disattivato: l'anello e la bussola della forma della tua minimappa, come nella 16.x." end
    end
end
do
    local t = ns.locales.koKR
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "행동 단축바 위 구분선" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "읽기 쉬운 유리 위의 대화창과 퀘스트" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "모든 패널을 17.0 디자인으로" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "17.0 빌드가 켜져 있는 동안 대화창, 가방, 퀘스트 추적기, 미니맵, 단축바와 모든 창이 17.0 스튜디오에서 고른 디자인을 입습니다: 그 색상, 장식, 창 테두리. 16.x 테마는 저장되어 있다가 17.0 빌드나 이 설정이 꺼지면 돌아옵니다." end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "대화창과 퀘스트 추적기가 더 짙은 유리 위에 놓여 밝은 풍경 위에서도 글자가 잘 읽힙니다: 대화창 배경은 최소 55%, 추적기 패널은 최소 78%. 직접 고른 더 짙은 배경은 그대로입니다. 대화창 배경 0은 여전히 배경 없음입니다." end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "디자인의 장식이 주 행동 단축바 위쪽을 따라 놓입니다: Astral의 별빛 선, Royal Sovereign의 금빛 세공, Glacier의 서리. 다른 테마에서는 강조 색의 단순한 구분선입니다." end
        if t["Basics"] == nil then t["Basics"] = "기본" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "모든 설정, 잘 열지 않는 구역은 목록 끝의 더 보기에 모아 둡니다." end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "모든 설정, 구역마다 제자리에." end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "얇은 미니맵 고리" end
        if t["Diamond"] == nil then t["Diamond"] = "마름모" end
        if t["Rounded"] == nil then t["Rounded"] = "둥근 모서리" end
        if t["Clipped"] == nil then t["Clipped"] = "깎은 모서리" end
        if t["Square"] == nil then t["Square"] = "사각형" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "둥근 미니맵이 강조 색의 얇은 고리 안에 들어가며, 둘레에 눈금과 위쪽에 작은 N이 있어 지도 전체가 보입니다. 끄면 16.x처럼 미니맵 모양의 고리와 나침반이 나옵니다." end
    end
end
do
    local t = ns.locales.zhCN
    if type(t) == "table" then
        if t["Divider over the action bar"] == nil then t["Divider over the action bar"] = "动作条上方的分隔线" end
        if t["Chat and quests on readable glass"] == nil then t["Chat and quests on readable glass"] = "可读玻璃上的聊天与任务" end
        if t["Every panel in the 17.0 design"] == nil then t["Every panel in the 17.0 design"] = "所有面板采用 17.0 设计" end
        if t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] == nil then t["While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is."] = "17.0 版本开启时，聊天、背包、任务追踪、小地图、动作条和每个窗口都采用你在 17.0 工作室中选择的设计：它的颜色、纹饰和窗口边框。你自己的 16.x 主题会被保留，在 17.0 版本或此选项关闭时恢复。" end
        if t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] == nil then t["Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none."] = "聊天框和任务追踪器置于更厚实的玻璃上，在明亮的场景前文字依然清晰：聊天背景至少 55%，追踪器面板至少 78%。你选的更深背景保持不变。聊天背景为 0 仍表示没有背景。" end
        if t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] == nil then t["The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent."] = "设计的装饰沿着你主动作条的顶部：Astral 的星光线、Royal Sovereign 的金色花纹、Glacier 的霜花。其他主题上则是你强调色的普通分隔线。" end
        if t["Basics"] == nil then t["Basics"] = "基础" end
        if t["Every option, with the sections few people open gathered under More at the foot of the list."] == nil then t["Every option, with the sections few people open gathered under More at the foot of the list."] = "所有选项，很少打开的分区收在列表底部的“更多”里。" end
        if t["Every option there is, each section in its own place."] == nil then t["Every option there is, each section in its own place."] = "所有选项，每个分区各在其位。" end
        if t["Slim minimap ring"] == nil then t["Slim minimap ring"] = "细小地图环" end
        if t["Diamond"] == nil then t["Diamond"] = "菱形" end
        if t["Rounded"] == nil then t["Rounded"] = "圆角" end
        if t["Clipped"] == nil then t["Clipped"] = "切角" end
        if t["Square"] == nil then t["Square"] = "方形" end
        if t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] == nil then t["The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x."] = "圆形小地图置于你强调色的细环中，四周有刻度，顶部有一个小 N，让整张地图都能看见。关闭：如 16.x 那样使用你小地图形状的圆环和罗盘。" end
    end
end

-- (17.0 in Fantasy Glass UI: commands, help and greetings) The words of 17.0's place in /fgui help, the /reload
-- line when the 17.0 HUD is switched in a session, and /fgui move more.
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
    ns.locales.deDE["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "Eigene Boss- und Arenafenster, Tooltips im Design, und es läuft jetzt auch im aktuellen World of Warcraft (Retail)."
end
if type(ns.locales.frFR) == "table" then
    ns.locales.frFR["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Les cadres Remastered de la 17.0 prennent le relais : votre cadre et votre cible, groupe, raid, sorts, auras et ressources de classe, avec une santé visible même quand le jeu cache les chiffres."
    ns.locales.frFR["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui ouvre le studio de la 17.0 : neuf designs, dispositions, portraits et une étape de revue avant de garder quoi que ce soit. /fgui move place vos cadres."
    ns.locales.frFR["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Le chat, les sacs, la minicarte, la liste des quêtes et les barres portent le design choisi dans le studio."
    ns.locales.frFR["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Rien n'est perdu : /fgui classic ouvre les réglages classiques et /fgui move more déplace le reste."
    ns.locales.frFR["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "Des cadres de boss et d’arène à lui, des infobulles dans le design, et il fonctionne aussi sur World of Warcraft (retail)."
end
if type(ns.locales.esES) == "table" then
    ns.locales.esES["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Los marcos Remastered de la 17.0 toman el relevo: tu marco y tu objetivo, grupo, banda, hechizos, auras y recursos de clase, con salud que se ve incluso donde el juego oculta los números."
    ns.locales.esES["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui abre el estudio de la 17.0: nueve diseños, disposiciones, retratos y un paso de revisión antes de guardar nada. /fgui move coloca tus marcos."
    ns.locales.esES["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "El chat, las bolsas, el minimapa, la lista de misiones y las barras llevan el diseño que elijas en el estudio."
    ns.locales.esES["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "No se pierde nada: /fgui classic abre los ajustes clásicos y /fgui move more mueve el resto."
    ns.locales.esES["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "Marcos propios de jefe y de arena, descripciones emergentes con el diseño, y ahora funciona también en World of Warcraft (retail)."
end
if type(ns.locales.ruRU) == "table" then
    ns.locales.ruRU["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Рамки Remastered из 17.0 берут всё на себя: ваша рамка и цель, группа, рейд, заклинания, ауры и ресурсы класса, со здоровьем, видимым даже там, где игра скрывает числа."
    ns.locales.ruRU["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui открывает студию 17.0: девять стилей, расположения, портреты и шаг проверки перед сохранением. /fgui move расставляет ваши рамки."
    ns.locales.ruRU["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Чат, сумки, миникарта, список заданий и панели принимают стиль, выбранный в студии."
    ns.locales.ruRU["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Ничего не теряется: /fgui classic открывает классические настройки, а /fgui move more перемещает остальное."
    ns.locales.ruRU["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "Свои рамки боссов и арены, подсказки в выбранном стиле, и теперь он работает и в актуальной World of Warcraft (retail)."
end
if type(ns.locales.ptBR) == "table" then
    ns.locales.ptBR["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "Os quadros Remastered da 17.0 assumem: seu quadro e seu alvo, grupo, raide, magias, auras e recursos de classe, com vida que aparece mesmo onde o jogo esconde os números."
    ns.locales.ptBR["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui abre o estúdio da 17.0: nove designs, posicionamentos, retratos e uma etapa de revisão antes de guardar algo. /fgui move posiciona seus quadros."
    ns.locales.ptBR["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Chat, bolsas, minimapa, lista de missões e barras usam o design que você escolher no estúdio."
    ns.locales.ptBR["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Nada se perde: /fgui classic abre as configurações clássicas e /fgui move more move o resto."
    ns.locales.ptBR["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "Quadros próprios de chefe e de arena, dicas no design escolhido, e agora funciona também no World of Warcraft (retail)."
end
if type(ns.locales.itIT) == "table" then
    ns.locales.itIT["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "I riquadri Remastered della 17.0 prendono il posto dei vecchi: il tuo riquadro e il bersaglio, gruppo, incursione, incantesimi, aure e risorse di classe, con la salute visibile anche dove il gioco nasconde i numeri."
    ns.locales.itIT["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui apre lo studio della 17.0: nove design, disposizioni, ritratti e una revisione prima di salvare qualcosa. /fgui move posiziona i tuoi riquadri."
    ns.locales.itIT["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "Chat, borse, minimappa, elenco delle missioni e barre indossano il design scelto nello studio."
    ns.locales.itIT["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "Non si perde nulla: /fgui classic apre le impostazioni classiche e /fgui move more sposta il resto."
    ns.locales.itIT["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "Riquadri propri per boss e arena, suggerimenti nel design scelto, e ora funziona anche su World of Warcraft (retail)."
end
if type(ns.locales.koKR) == "table" then
    ns.locales.koKR["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "17.0의 리마스터 프레임이 자리를 이어받습니다: 내 프레임과 대상, 파티, 공격대, 주문, 효과, 직업 자원, 게임이 숫자를 숨기는 곳에서도 생명력이 보입니다."
    ns.locales.koKR["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui로 17.0 스튜디오를 엽니다: 디자인 아홉 가지, 배치, 초상화, 저장 전 검토 단계. /fgui move로 프레임을 배치합니다."
    ns.locales.koKR["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "대화창, 가방, 미니맵, 퀘스트 목록, 바가 스튜디오에서 고른 디자인을 입습니다."
    ns.locales.koKR["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "잃는 것은 없습니다: /fgui classic은 기존 설정을 열고 /fgui move more는 나머지를 옮깁니다."
    ns.locales.koKR["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "전용 우두머리·투기장 프레임, 디자인을 입은 툴팁, 그리고 이제 정식 World of Warcraft(리테일)에서도 작동합니다."
end
if type(ns.locales.zhCN) == "table" then
    ns.locales.zhCN["17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers."] = "17.0 的重制框体全面接管：你的框体和目标、小队、团队、施法、光环和职业资源，即使游戏隐藏数值，生命值也能显示。"
    ns.locales.zhCN["/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames."] = "/fgui 打开 17.0 工作室：九种设计、布局、头像，以及保存前的审核步骤。/fgui move 放置你的框体。"
    ns.locales.zhCN["Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio."] = "聊天框、背包、小地图、任务列表和动作条都穿上你在工作室中选择的设计。"
    ns.locales.zhCN["Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest."] = "什么都没丢：/fgui classic 打开经典设置，/fgui move more 移动其余部分。"
    ns.locales.zhCN["Boss and arena frames of its own, tooltips in the design, and it runs on retail World of Warcraft too."] = "自带首领与竞技场框体，鼠标提示也换上所选设计，并且现在也能在正式服 World of Warcraft 上运行。"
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

-- (17.0 in Fantasy Glass UI: role profiles and share codes) The /fgui help lines for /fgui share and /fgui roles.
do
    local keys = {
        "your whole 17.0 setup as one code to copy; paste one there to preview it",
        "link a saved 17.0 profile to each role and spec",
    }
    local T = {
        deDE = { "dein ganzes 17.0-Setup als ein Code zum Kopieren; füge dort einen ein, um ihn vorab anzusehen",
                 "ein gespeichertes 17.0-Profil mit jeder Rolle und Spezialisierung verknüpfen" },
        frFR = { "toute votre configuration 17.0 en un code à copier ; collez-en un ici pour le prévisualiser",
                 "lier un profil 17.0 enregistré à chaque rôle et spécialisation" },
        esES = { "toda tu configuración 17.0 como un código para copiar; pega uno ahí para previsualizarlo",
                 "vincular un perfil 17.0 guardado a cada rol y especialización" },
        ruRU = { "вся ваша настройка 17.0 одним кодом для копирования; вставьте код туда, чтобы посмотреть его",
                 "привязать сохранённый профиль 17.0 к каждой роли и специализации" },
        ptBR = { "toda a sua configuração 17.0 em um código para copiar; cole um ali para pré-visualizá-lo",
                 "vincular um perfil 17.0 salvo a cada função e especialização" },
        itIT = { "tutta la tua configurazione 17.0 in un codice da copiare; incollane uno lì per vederne l'anteprima",
                 "collegare un profilo 17.0 salvato a ogni ruolo e specializzazione" },
        koKR = { "17.0 설정 전체를 복사할 코드 하나로; 그곳에 코드를 붙여 넣어 미리 보기",
                 "저장한 17.0 프로필을 역할과 전문화마다 연결" },
        zhCN = { "把你的整套 17.0 设置变成一个可复制的代码；在那里粘贴代码即可预览",
                 "把已保存的 17.0 配置关联到每个职责和专精" },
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

-- (17.0 in Fantasy Glass UI: one Move for everything) The /fgui help lines for /fgui move and /fgui move panels.
do
    local keys = {
        "move everything: each 17.0 frame on its own and the 16.x panels (Review and Apply keeps the frames)",
        "moves only the minimap, bags, quest list and bars (/fgui move moves everything)",
    }
    local T = {
        deDE = { "alles verschieben: jeden 17.0-Rahmen für sich und die 16.x-Bereiche (Prüfen und Übernehmen behält die Rahmen)",
                 "verschiebt nur Minikarte, Taschen, Questliste und Leisten (/fgui move verschiebt alles)" },
        frFR = { "tout déplacer : chaque cadre 17.0 à part et les panneaux 16.x (Vérifier puis Appliquer garde les cadres)",
                 "déplace seulement la minicarte, les sacs, la liste de quêtes et les barres (/fgui move déplace tout)" },
        esES = { "moverlo todo: cada marco 17.0 por separado y los paneles 16.x (Revisar y Aplicar conserva los marcos)",
                 "mueve solo el minimapa, las bolsas, la lista de misiones y las barras (/fgui move lo mueve todo)" },
        ruRU = { "переместить всё: каждую рамку 17.0 отдельно и панели 16.x (Проверка и Применить сохраняют рамки)",
                 "перемещает только миникарту, сумки, список заданий и панели (/fgui move перемещает всё)" },
        ptBR = { "mover tudo: cada quadro 17.0 por si e os painéis 16.x (Revisar e Aplicar mantém os quadros)",
                 "move só o minimapa, as bolsas, a lista de missões e as barras (/fgui move move tudo)" },
        itIT = { "sposta tutto: ogni riquadro 17.0 per conto suo e i pannelli 16.x (Rivedi e Applica tiene i riquadri)",
                 "sposta solo la minimappa, le borse, l'elenco missioni e le barre (/fgui move sposta tutto)" },
        koKR = { "모두 옮기기: 17.0 프레임 하나하나와 16.x 패널 (검토 후 적용하면 프레임이 유지됩니다)",
                 "미니맵, 가방, 퀘스트 목록, 단축바만 옮깁니다 (/fgui move는 모두 옮깁니다)" },
        zhCN = { "移动全部：逐个移动 17.0 框体以及 16.x 面板（检查并应用后保留框体位置）",
                 "只移动小地图、背包、任务列表和动作条（/fgui move 移动全部）" },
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
-- (17.0 in Fantasy Glass UI: nameplate extras) The four nameplate switches of FantasyGlassUI/PlatesPlus.lua.
do
    local keys = {
        "Nameplate threat by my role",
        "Nameplate casts: who it is aimed at",
        "Nameplate casts: glow on casts to interrupt",
        "Nameplate casts: my interrupt ready",
        "Enemy nameplates take the threat color for the role you play now, read from your spec and group role (else the role you chose): as a tank, the safe color while you hold it, the warning color as it slips or a party member comes close, the danger color once it is lost; as anyone else, the warning color as you start to pull it and the danger color once it is on you. Where the game hides the answer, no color.",
        "Under an enemy's cast bar on its nameplate, the name of the one the cast is aimed at, in their class color, or You in the warning color when it is you. Needs Nameplate casts & debuffs.",
        "A glow in the warning color round an enemy's cast bar when the cast can be interrupted and is worth stopping: a heal, a fear, a polymorph and the like, a spell you watch in the 17.0 build, or any cast of an elite or a boss. Needs Nameplate casts & debuffs.",
        "Your own interrupt's icon beside an enemy's cast bar when the cast can be interrupted: bright when it is ready, grey while it cools down. On by itself while the 17.0 build's interrupt ready mark is on. Information only: nothing is cast for you. Needs Nameplate casts & debuffs.",
    }
    local T = {
        deDE = { "Namensplaketten-Bedrohung nach meiner Rolle",
                 "Namensplaketten-Zauber: auf wen er zielt",
                 "Namensplaketten-Zauber: Leuchten bei Zaubern zum Unterbrechen",
                 "Namensplaketten-Zauber: meine Unterbrechung bereit",
                 "Feindliche Namensplaketten nehmen die Bedrohungsfarbe für die Rolle an, die du gerade spielst, gelesen aus deiner Spezialisierung und Gruppenrolle (sonst die gewählte Rolle): als Tank die sichere Farbe, solange du ihn hältst, die Warnfarbe, wenn er entgleitet oder ein Gruppenmitglied nahe herankommt, die Gefahrenfarbe, sobald er verloren ist; für alle anderen die Warnfarbe, wenn du ihn zu ziehen beginnst, und die Gefahrenfarbe, sobald er auf dir ist. Wo das Spiel die Antwort verbirgt, keine Farbe.",
                 "Unter dem Zauberbalken eines Feindes auf seiner Namensplakette der Name dessen, auf den der Zauber zielt, in seiner Klassenfarbe, oder Du in der Warnfarbe, wenn du es bist. Braucht Plaketten: Zauber & Debuffs.",
                 "Ein Leuchten in der Warnfarbe um den Zauberbalken eines Feindes, wenn der Zauber unterbrochen werden kann und es sich lohnt: eine Heilung, eine Furcht, eine Verwandlung und Ähnliches, ein Zauber, den du im 17.0-Build beobachtest, oder jeder Zauber eines Elite-Gegners oder Bosses. Braucht Plaketten: Zauber & Debuffs.",
                 "Das Symbol deiner eigenen Unterbrechung neben dem Zauberbalken eines Feindes, wenn der Zauber unterbrochen werden kann: hell, wenn sie bereit ist, grau, solange sie abklingt. Von selbst an, solange die Unterbrechungsmarke des 17.0-Builds an ist. Nur zur Information: nichts wird für dich gewirkt. Braucht Plaketten: Zauber & Debuffs." },
        frFR = { "Menace des barres de nom selon mon rôle",
                 "Incantations des barres de nom : sur qui elle vise",
                 "Incantations des barres de nom : lueur sur les sorts à interrompre",
                 "Incantations des barres de nom : mon interruption prête",
                 "Les barres de nom ennemies prennent la couleur de menace du rôle que vous jouez maintenant, lu dans votre spécialisation et votre rôle de groupe (sinon le rôle choisi) : en tank, la couleur sûre tant que vous le tenez, la couleur d'alerte quand il vous échappe ou qu'un membre du groupe s'en approche, la couleur de danger une fois perdu ; pour les autres, la couleur d'alerte quand vous commencez à le prendre et la couleur de danger une fois sur vous. Quand le jeu cache la réponse, aucune couleur.",
                 "Sous la barre d'incantation d'un ennemi sur sa barre de nom, le nom de celui que le sort vise, dans la couleur de sa classe, ou Vous dans la couleur d'alerte quand c'est vous. Nécessite Barres de nom : sorts et affaiblissements.",
                 "Une lueur dans la couleur d'alerte autour de la barre d'incantation d'un ennemi quand le sort peut être interrompu et vaut la peine : un soin, une peur, une métamorphose et autres, un sort que vous surveillez dans la version 17.0, ou tout sort d'un élite ou d'un boss. Nécessite Barres de nom : sorts et affaiblissements.",
                 "L'icône de votre propre interruption à côté de la barre d'incantation d'un ennemi quand le sort peut être interrompu : vive quand elle est prête, grise pendant sa recharge. Active d'elle-même tant que la marque d'interruption de la version 17.0 est active. Information seulement : rien n'est lancé pour vous. Nécessite Barres de nom : sorts et affaiblissements." },
        esES = { "Amenaza en placas de nombre según mi rol",
                 "Lanzamientos en placas de nombre: a quién apunta",
                 "Lanzamientos en placas de nombre: brillo en hechizos que interrumpir",
                 "Lanzamientos en placas de nombre: mi interrupción lista",
                 "Las placas de nombre enemigas toman el color de amenaza del rol que juegas ahora, leído de tu especialización y tu rol de grupo (si no, el rol que elegiste): como tanque, el color seguro mientras lo mantienes, el color de aviso cuando se escapa o un miembro del grupo se acerca, el color de peligro cuando lo pierdes; para los demás, el color de aviso cuando empiezas a atraerlo y el color de peligro cuando está sobre ti. Donde el juego oculta la respuesta, sin color.",
                 "Bajo la barra de lanzamiento de un enemigo en su placa de nombre, el nombre de aquel al que apunta el hechizo, en su color de clase, o Tú en el color de aviso cuando eres tú. Necesita Placas: lanzamientos y perjuicios.",
                 "Un brillo en el color de aviso alrededor de la barra de lanzamiento de un enemigo cuando el hechizo se puede interrumpir y merece la pena: una sanación, un miedo, una polimorfia y similares, un hechizo que vigilas en la versión 17.0, o cualquier lanzamiento de un élite o un jefe. Necesita Placas: lanzamientos y perjuicios.",
                 "El icono de tu propia interrupción junto a la barra de lanzamiento de un enemigo cuando el hechizo se puede interrumpir: brillante cuando está lista, gris mientras se recarga. Activo por sí solo mientras la marca de interrupción de la versión 17.0 está activa. Solo información: no se lanza nada por ti. Necesita Placas: lanzamientos y perjuicios." },
        itIT = { "Minaccia sulle targhette per il mio ruolo",
                 "Lanci sulle targhette: a chi è diretto",
                 "Lanci sulle targhette: bagliore sui lanci da interrompere",
                 "Lanci sulle targhette: la mia interruzione pronta",
                 "Le targhette nemiche prendono il colore di minaccia per il ruolo che giochi ora, letto dalla tua specializzazione e dal ruolo nel gruppo (altrimenti il ruolo scelto): da tank, il colore sicuro finché lo tieni, il colore di avviso quando ti sfugge o un membro del gruppo si avvicina, il colore di pericolo quando è perso; per tutti gli altri, il colore di avviso quando inizi ad attirarlo e il colore di pericolo quando è su di te. Dove il gioco nasconde la risposta, nessun colore.",
                 "Sotto la barra di lancio di un nemico sulla sua targhetta, il nome di chi è il bersaglio del lancio, nel colore della sua classe, oppure Tu nel colore di avviso quando sei tu. Richiede Lanci e penalità sulle targhette.",
                 "Un bagliore nel colore di avviso attorno alla barra di lancio di un nemico quando il lancio si può interrompere e conviene farlo: una cura, una paura, una metamorfosi e simili, un incantesimo che osservi nella versione 17.0, o qualsiasi lancio di un élite o di un boss. Richiede Lanci e penalità sulle targhette.",
                 "L'icona della tua interruzione accanto alla barra di lancio di un nemico quando il lancio si può interrompere: luminosa quando è pronta, grigia mentre si ricarica. Attiva da sola finché il segno di interruzione della versione 17.0 è attivo. Solo informazione: nulla viene lanciato per te. Richiede Lanci e penalità sulle targhette." },
        ptBR = { "Ameaça nas placas de nome pela minha função",
                 "Lançamentos nas placas de nome: em quem mira",
                 "Lançamentos nas placas de nome: brilho nos que devo interromper",
                 "Lançamentos nas placas de nome: minha interrupção pronta",
                 "As placas de nome inimigas ganham a cor de ameaça da função que você joga agora, lida da sua especialização e função no grupo (senão, a função escolhida): como tanque, a cor segura enquanto você o segura, a cor de aviso quando ele escapa ou um membro do grupo chega perto, a cor de perigo quando o perde; para os demais, a cor de aviso quando você começa a puxá-lo e a cor de perigo quando está em você. Quando o jogo esconde a resposta, nenhuma cor.",
                 "Sob a barra de lançamento de um inimigo na placa de nome, o nome de quem o feitiço mira, na cor da classe, ou Você na cor de aviso quando é você. Precisa de Lançamentos e penalidades nas placas.",
                 "Um brilho na cor de aviso em volta da barra de lançamento de um inimigo quando o feitiço pode ser interrompido e vale a pena: uma cura, um medo, uma metamorfose e afins, um feitiço que você vigia na versão 17.0, ou qualquer lançamento de um elite ou chefe. Precisa de Lançamentos e penalidades nas placas.",
                 "O ícone da sua própria interrupção ao lado da barra de lançamento de um inimigo quando o feitiço pode ser interrompido: claro quando está pronta, cinza enquanto recarrega. Ligado sozinho enquanto a marca de interrupção da versão 17.0 estiver ligada. Só informação: nada é lançado por você. Precisa de Lançamentos e penalidades nas placas." },
        ruRU = { "Угроза на индикаторах по моей роли",
                 "Заклинания на индикаторах: на кого направлено",
                 "Заклинания на индикаторах: свечение на тех, что стоит прервать",
                 "Заклинания на индикаторах: моё прерывание готово",
                 "Индикаторы врагов окрашиваются в цвет угрозы для роли, которую вы играете сейчас, по вашей специализации и роли в группе (иначе по выбранной роли): танку безопасный цвет, пока он держит цель, цвет предупреждения, когда она ускользает или член группы подбирается близко, цвет опасности, когда она потеряна; всем остальным цвет предупреждения, когда вы начинаете срывать цель, и цвет опасности, когда она на вас. Когда игра скрывает ответ, цвета нет.",
                 "Под полосой заклинания врага на его индикаторе имя того, на кого направлено заклинание, в цвете его класса, или Вы в цвете предупреждения, если это вы. Нужны Заклинания и дебаффы на индикаторах.",
                 "Свечение в цвете предупреждения вокруг полосы заклинания врага, когда заклинание можно прервать и стоит это сделать: исцеление, страх, превращение и подобное, заклинание, за которым вы следите в версии 17.0, или любое заклинание элиты или босса. Нужны Заклинания и дебаффы на индикаторах.",
                 "Значок вашего прерывания рядом с полосой заклинания врага, когда его можно прервать: яркий, когда оно готово, серый, пока восстанавливается. Включается само, пока включена метка прерывания версии 17.0. Только информация: ничего не применяется за вас. Нужны Заклинания и дебаффы на индикаторах." },
        koKR = { "내 역할에 따른 이름표 위협",
                 "이름표 시전: 시전 대상",
                 "이름표 시전: 차단할 시전에 빛",
                 "이름표 시전: 내 차단 준비",
                 "적 이름표가 지금 맡은 역할에 맞는 위협 색을 띱니다. 전문화와 파티 역할로 읽으며, 없으면 고른 역할을 씁니다. 방어 전담이라면 어그로를 지키는 동안 안전 색, 빠져나가거나 파티원이 가까이 따라오면 경고 색, 잃으면 위험 색입니다. 그 밖의 역할이라면 어그로를 끌기 시작할 때 경고 색, 자신에게 오면 위험 색입니다. 게임이 답을 숨기면 색이 없습니다.",
                 "적 이름표의 시전 바 아래에 그 시전의 대상 이름을 직업 색으로 보여 주며, 대상이 나라면 경고 색으로 나를 표시합니다. 이름표 시전 및 약화 효과가 필요합니다.",
                 "차단할 수 있고 차단할 가치가 있는 시전일 때 적 시전 바 둘레에 경고 색 빛을 냅니다: 치유, 공포, 변이 같은 주문, 17.0 빌드에서 지켜보는 주문, 또는 정예나 우두머리의 모든 시전. 이름표 시전 및 약화 효과가 필요합니다.",
                 "차단할 수 있는 시전일 때 적 시전 바 옆에 내 차단 기술 아이콘을 보여 줍니다: 준비되면 밝게, 재사용 대기 중에는 회색으로. 17.0 빌드의 차단 준비 표시가 켜져 있으면 저절로 켜집니다. 정보만 보여 주며 대신 시전하는 것은 없습니다. 이름표 시전 및 약화 효과가 필요합니다." },
        zhCN = { "按我的职责显示姓名板仇恨",
                 "姓名板施法：施法目标",
                 "姓名板施法：该打断的施法发光",
                 "姓名板施法：我的打断已就绪",
                 "敌方姓名板按你当前扮演的职责显示仇恨颜色，职责取自你的专精和队伍职责（否则取你选择的职责）：坦克稳稳拉住时为安全色，仇恨不稳或有队友接近时为警告色，丢失后为危险色；其他职责开始拉到仇恨时为警告色，仇恨在你身上时为危险色。游戏隐藏答案时不显示颜色。",
                 "在敌人姓名板的施法条下方，以职业颜色显示该施法的目标名字；目标是你时以警告色显示你。需要开启姓名板施法与减益。",
                 "当敌人的施法可以打断且值得打断时，其施法条周围以警告色发光：治疗、恐惧、变形之类，你在 17.0 版本中关注的法术，或精英和首领的任何施法。需要开启姓名板施法与减益。",
                 "当敌人的施法可以打断时，在其施法条旁显示你自己的打断技能图标：就绪时明亮，冷却中为灰色。17.0 版本的打断就绪标记开启时会自动开启。仅供参考：不会替你施放任何技能。需要开启姓名板施法与减益。" },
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
-- (17.0 in Fantasy Glass UI: one Move, finished) moveFinishTerms: Discard and /fgui undo put the 16.x panels back too.
do
    local keys = {
        "The panels go back when the fight ends.",
        "putting the panels back",
    }
    local moveFinishTerms = {
        deDE = { "Die Bereiche kehren zurück, wenn der Kampf endet.", "das Zurücksetzen der Bereiche" },
        frFR = { "Les panneaux reviennent à la fin du combat.", "la remise en place des panneaux" },
        esES = { "Los paneles vuelven cuando termine el combate.", "la vuelta de los paneles a su sitio" },
        itIT = { "I pannelli tornano al loro posto a fine combattimento.", "il ritorno dei pannelli al loro posto" },
        ptBR = { "Os painéis voltam quando a luta terminar.", "a volta dos painéis ao lugar" },
        ruRU = { "Панели вернутся на место после боя.", "возврат панелей на место" },
        koKR = { "전투가 끝나면 패널이 제자리로 돌아갑니다.", "패널 되돌리기" },
        zhCN = { "战斗结束后面板会回到原位。", "面板归位" },
    }
    for code, words in pairs(moveFinishTerms) do
        local t = ns.locales[code]
        if type(t) == "table" then
            for i, key in ipairs(keys) do
                if t[key] == nil then t[key] = words[i] end
            end
        end
    end
end

-- (17.0 in Fantasy Glass UI: the "What changed" tour) The /fgui help line for /fgui tour.
do
    local key = "what changed in 17.0: a short tour"
    local T = {
        deDE = "was sich in 17.0 geändert hat: eine kurze Tour",
        frFR = "ce qui a changé dans la 17.0 : une courte visite",
        esES = "qué ha cambiado en la 17.0: un recorrido corto",
        ruRU = "что изменилось в 17.0: короткий обзор",
        ptBR = "o que mudou na 17.0: um tour rápido",
        itIT = "cosa è cambiato nella 17.0: un breve giro",
        koKR = "17.0에서 달라진 점: 짧은 둘러보기",
        zhCN = "17.0 有哪些变化：简短导览",
    }
    for code, word in pairs(T) do
        local t = ns.locales[code]
        if type(t) == "table" and t[key] == nil then t[key] = word end
    end
end

-- (17.0 in Fantasy Glass UI: speed) The Cost section of the self-check and /fgui selftest cost.
do
    local keys = {
        "Memory unavailable in this game client.",
        "Memory per folder",
        "This game client has no add-on profiler: memory only.",
        "The game's add-on profiler is off: memory only.",
        "A cost run is already measuring.",
        "The game's add-on profiler is on: the game's add-on list shows CPU per add-on.",
        "Measuring for %d seconds: play as usual. The cost report opens after that.",
        "memory per add-on folder, CPU where the game offers it, and the heaviest 17.0 features, measured while you play",
    }
    local speedTerms = {
        deDE = { "Speicher in diesem Spielclient nicht verfügbar.", "Speicher pro Ordner", "Dieser Spielclient hat keinen Add-on-Profiler: nur Speicher.", "Der Add-on-Profiler des Spiels ist aus: nur Speicher.", "Eine Kostenmessung läuft bereits.", "Der Add-on-Profiler des Spiels ist an: Die Add-on-Liste des Spiels zeigt die CPU pro Add-on.", "Messung für %d Sekunden: spiel wie gewohnt. Danach öffnet sich der Kostenbericht.", "Speicher pro Add-on-Ordner, CPU, wo das Spiel sie bietet, und die aufwendigsten 17.0-Funktionen, gemessen beim Spielen" },
        frFR = { "Mémoire indisponible dans ce client de jeu.", "Mémoire par dossier", "Ce client de jeu n’a pas de profileur d’add-ons : mémoire seulement.", "Le profileur d’add-ons du jeu est désactivé : mémoire seulement.", "Une mesure du coût est déjà en cours.", "Le profileur d’add-ons du jeu est activé : la liste des add-ons du jeu montre le processeur par add-on.", "Mesure pendant %d secondes : jouez normalement. Le rapport de coût s’ouvre ensuite.", "mémoire par dossier d’add-on, processeur quand le jeu le permet, et les fonctions 17.0 les plus lourdes, mesurées pendant que vous jouez" },
        esES = { "Memoria no disponible en este cliente del juego.", "Memoria por carpeta", "Este cliente del juego no tiene perfilador de addons: solo memoria.", "El perfilador de addons del juego está apagado: solo memoria.", "Ya hay una medición de coste en curso.", "El perfilador de addons del juego está encendido: la lista de addons del juego muestra la CPU de cada addon.", "Midiendo durante %d segundos: juega como siempre. Después se abre el informe de coste.", "memoria por carpeta de addon, CPU donde el juego la ofrece y las funciones 17.0 más pesadas, medidas mientras juegas" },
        itIT = { "Memoria non disponibile in questo client di gioco.", "Memoria per cartella", "Questo client di gioco non ha un profiler degli add-on: solo memoria.", "Il profiler degli add-on del gioco è spento: solo memoria.", "Una misurazione del costo è già in corso.", "Il profiler degli add-on del gioco è acceso: l’elenco add-on del gioco mostra la CPU per add-on.", "Misuro per %d secondi: gioca come sempre. Poi si apre il rapporto sul costo.", "memoria per cartella dell’add-on, CPU dove il gioco la offre e le funzioni 17.0 più pesanti, misurate mentre giochi" },
        ptBR = { "Memória indisponível neste cliente do jogo.", "Memória por pasta", "Este cliente do jogo não tem perfilador de addons: só memória.", "O perfilador de addons do jogo está desligado: só memória.", "Uma medição de custo já está em andamento.", "O perfilador de addons do jogo está ligado: a lista de addons do jogo mostra a CPU de cada addon.", "Medindo por %d segundos: jogue normalmente. Depois o relatório de custo abre.", "memória por pasta de addon, CPU onde o jogo oferece e os recursos 17.0 mais pesados, medidos enquanto você joga" },
        ruRU = { "Память недоступна в этом клиенте игры.", "Память по папкам", "В этом клиенте игры нет профилировщика модификаций: только память.", "Профилировщик модификаций игры выключен: только память.", "Замер затрат уже идёт.", "Профилировщик модификаций игры включён: список модификаций в игре показывает процессор для каждой.", "Замер %d с: играйте как обычно. Затем откроется отчёт о затратах.", "память по папкам модификации, процессор, где игра его показывает, и самые затратные функции 17.0, замеренные во время игры" },
        koKR = { "이 게임 클라이언트에서는 메모리를 읽을 수 없습니다.", "폴더별 메모리", "이 게임 클라이언트에는 애드온 프로파일러가 없습니다: 메모리만 표시합니다.", "게임의 애드온 프로파일러가 꺼져 있습니다: 메모리만 표시합니다.", "비용 측정이 이미 진행 중입니다.", "게임의 애드온 프로파일러가 켜져 있습니다: 게임의 애드온 목록에서 애드온별 CPU를 볼 수 있습니다.", "%d초 동안 측정합니다: 평소처럼 플레이하세요. 그다음 비용 보고서가 열립니다.", "애드온 폴더별 메모리, 게임이 제공하는 경우 CPU, 그리고 플레이 중 측정한 가장 무거운 17.0 기능" },
        zhCN = { "此游戏客户端无法读取内存。", "各文件夹内存", "此游戏客户端没有插件性能分析器：仅显示内存。", "游戏的插件性能分析器已关闭：仅显示内存。", "开销测量已在进行中。", "游戏的插件性能分析器已开启：游戏的插件列表会显示每个插件的 CPU。", "正在测量 %d 秒：照常游戏。之后会打开开销报告。", "各插件文件夹的内存、游戏提供时的 CPU，以及游戏时测得的最耗时 17.0 功能" },
    }
    for code, words in pairs(speedTerms) do
        local t = ns.locales[code]
        if type(t) == "table" then
            for i, key in ipairs(keys) do
                if t[key] == nil then t[key] = words[i] end
            end
        end
    end
end
-- (end speed)
-- (17.0 in Fantasy Glass UI: extras on demand) the extras folder (Folders.lua) and the cost report's lines (Check.lua)
do
    local keys = {
        "Extras folders (loaded only while an extra that needs them is on)",
        "loaded",
        "An extra could not start: /fgui check lists why.",
        "The extras folder is switched off: tick \"Fantasy Glass UI - extras\" in the AddOns list, then try again.",
        "This extra could not be loaded (%s). It is in a folder, FantasyGlassUI_Extras, which must sit beside FantasyGlassUI in Interface/AddOns and be enabled.",
    }
    local lodTerms = {
        deDE = { "Extras-Ordner (nur geladen, solange ein Extra an ist, das sie braucht)", "geladen", "Ein Extra konnte nicht starten: /fgui check nennt den Grund.", "Der Extras-Ordner ist ausgeschaltet: Hake \"Fantasy Glass UI - extras\" in der Add-on-Liste an und versuche es dann erneut.", "Dieses Extra konnte nicht geladen werden (%s). Es liegt im Ordner FantasyGlassUI_Extras, der neben FantasyGlassUI in Interface/AddOns liegen und aktiviert sein muss." },
        frFR = { "Dossiers des extras (chargés seulement quand un extra qui en a besoin est activé)", "chargé", "Un extra n’a pas pu démarrer : /fgui check indique pourquoi.", "Le dossier des extras est désactivé : cochez \"Fantasy Glass UI - extras\" dans la liste des add-ons, puis réessayez.", "Cet extra n’a pas pu être chargé (%s). Il se trouve dans le dossier FantasyGlassUI_Extras, qui doit être à côté de FantasyGlassUI dans Interface/AddOns et être activé." },
        esES = { "Carpetas de extras (solo se cargan mientras haya activo un extra que las necesite)", "cargado", "Un extra no pudo iniciarse: /fgui check indica por qué.", "La carpeta de extras está desactivada: marca \"Fantasy Glass UI - extras\" en la lista de addons y vuelve a intentarlo.", "No se pudo cargar este extra (%s). Está en la carpeta FantasyGlassUI_Extras, que debe estar junto a FantasyGlassUI en Interface/AddOns y activada." },
        itIT = { "Cartelle degli extra (caricate solo mentre è attivo un extra che ne ha bisogno)", "caricato", "Un extra non è partito: /fgui check dice perché.", "La cartella degli extra è disattivata: spunta \"Fantasy Glass UI - extras\" nell’elenco degli add-on, poi riprova.", "Questo extra non è stato caricato (%s). È nella cartella FantasyGlassUI_Extras, che deve stare accanto a FantasyGlassUI in Interface/AddOns ed essere attiva." },
        ptBR = { "Pastas de extras (carregadas só enquanto um extra que precisa delas estiver ligado)", "carregado", "Um extra não pôde iniciar: /fgui check diz por quê.", "A pasta de extras está desativada: marque \"Fantasy Glass UI - extras\" na lista de addons e tente de novo.", "Este extra não pôde ser carregado (%s). Ele está na pasta FantasyGlassUI_Extras, que deve ficar ao lado de FantasyGlassUI em Interface/AddOns e estar ativada." },
        ruRU = { "Папки дополнений (загружаются, только пока включено дополнение, которому они нужны)", "загружено", "Дополнение не запустилось: /fgui check покажет причину.", "Папка дополнений выключена: отметьте \"Fantasy Glass UI - extras\" в списке модификаций и попробуйте снова.", "Это дополнение не удалось загрузить (%s). Оно в папке FantasyGlassUI_Extras, которая должна лежать рядом с FantasyGlassUI в Interface/AddOns и быть включена." },
        koKR = { "추가 기능 폴더 (필요한 추가 기능이 켜져 있을 때만 불러옴)", "불러옴", "추가 기능을 시작하지 못했습니다: /fgui check에서 이유를 볼 수 있습니다.", "추가 기능 폴더가 꺼져 있습니다: 애드온 목록에서 \"Fantasy Glass UI - extras\"를 선택한 뒤 다시 시도하세요.", "이 추가 기능을 불러오지 못했습니다 (%s). FantasyGlassUI_Extras 폴더에 있으며, 이 폴더는 Interface/AddOns에서 FantasyGlassUI 옆에 있고 켜져 있어야 합니다." },
        zhCN = { "附加功能文件夹（仅在需要它们的附加功能开启时加载）", "已加载", "有附加功能无法启动：/fgui check 会列出原因。", "附加功能文件夹已关闭：请在插件列表中勾选“Fantasy Glass UI - extras”，然后重试。", "无法加载此附加功能（%s）。它在 FantasyGlassUI_Extras 文件夹中，该文件夹必须与 FantasyGlassUI 并排放在 Interface/AddOns 中并已启用。" },
    }
    for code, words in pairs(lodTerms) do
        local t = ns.locales[code]
        if type(t) == "table" then
            for i, key in ipairs(keys) do
                if t[key] == nil then t[key] = words[i] end
            end
        end
    end
end
-- (end extras on demand)
