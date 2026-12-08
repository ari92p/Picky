-- Picky / Locale.lua : texts in English and German
-- The code uses L["English text"] everywhere. A German client (deDE) gets the translation from DE,
-- every other client gets the English text. If an entry is missing, the English key itself appears,
-- so there is never an empty field. New language: add another table like DE and register it below.
-- Keys like "default.welcome" are identifiers for long texts; their English text is in EN.
local ADDON, LP = ...

-- English texts for identifier keys (all other keys are already the English text)
local EN = {
    ["default.welcome"] = "Hello! Please open a trade and put the box in the bottom slot. Tips are welcome :)",
    ["default.thanks"] = "Thank you so much for the tip! Enjoy the contents :)",
    ["default.thanksNoTip"] = "Enjoy the contents! :)",
    ["default.ad"] = "Hi, offering {pick} {skill}! Whisper me or just invite me! Tips welcome :)",
    ["nonrogue.1"] = "Only rogues pick locks.\nEveryone else just stares at the chest.",
    ["nonrogue.2"] = "No daggers, no lockpicks, no service.\nCome back as a rogue.",
    ["nonrogue.3"] = "Your class (%s) opens chests with hope.\nA rogue opens them with skill.",
    ["nonrogue.4"] = "Locked chest? Try hitting it harder.\nOr roll a rogue.",
    ["nonrogue.5"] = "Stealth, daggers and a lockpick:\nthe rogue starter pack. You have none of it.",
    ["nonrogue.6"] = "This window is for rogues only.\nThe rest of you may admire the loot from afar.",
    ["default.toohigh"] = "Sorry, I can't open that yet: it needs {need}, my skill is only {skill}.",
    ["empty.requests"] = "No requests yet.\nTurn on duty above and stay in a city\nor a trade channel.",
}

local DE = {
    -- Core
    ["Picky window"] = "Picky-Fenster",
    ["Picky sleeps while you fight. Try again after the fight."] = "Picky schläft im Kampf. Versuche es nach dem Kampf noch einmal.",
    ["Announce service in trade chat"] = "Dienst im Handelschat ankündigen",
    ["default.welcome"] = "Hallo! Bitte öffne den Handel und lege die Kiste in den untersten Slot. Trinkgeld ist willkommen :)",
    ["default.thanks"] = "Vielen Dank für das Trinkgeld! Viel Spaß mit dem Inhalt :)",
    ["default.thanksNoTip"] = "Viel Spaß mit dem Inhalt! :)",
    ["default.ad"] = "Hi, biete {pick} {skill}! Flüstert oder ladet mich einfach ein! Trinkgeld willkommen :)",
    ["default.toohigh"] = "Sorry, das kann ich noch nicht öffnen: Es benötigt {need}, mein Skill ist erst {skill}.",
    ["Skill list"] = "Skill-Liste",
    ["stored"] = "gespeichert",
    ["estimated"] = "geschätzt",
    ["not learned"] = "nicht gelernt",
    ["Lockpicking: not learned yet"] = "Schlossknacken: noch nicht gelernt",
    ["You are not a rogue - most features are inactive."] = "Du bist kein Schurke - die meisten Funktionen sind inaktiv.",
    ["v%s loaded. /picky opens the window. Right-click a locked box to pick it."] = "v%s geladen. /picky öffnet das Fenster. Rechtsklick auf eine Schließkiste knackt sie.",
    ["Skill list in client: %s | C_TradeSkillUI: %s"] = "Skill-Liste im Client: %s | C_TradeSkillUI: %s",
    ["Source: %s | Base %d + bonus %d = |cffffd100%d|r"] = "Quelle: %s | Basis %d + Bonus %d = |cffffd100%d|r",
    ["The value is only estimated."] = "Der Wert ist nur geschätzt.",
    ["Picked: %d | Invites: %d | Total tips: %s | Thanks sent: %d"] = "Geknackt: %d | Einladungen: %d | Trinkgeld gesamt: %s | Danke gesendet: %d",
    ["%s will be ignored."] = "%s wird ignoriert.",

    -- Finder
    ["New"] = "Neu",
    ["Waiting"] = "Wartet",
    ["Invited"] = "Eingeladen",
    ["In group"] = "In Gruppe",
    ["Done"] = "Erledigt",
    ["Skill too low"] = "Skill zu niedrig",
    ["Manual"] = "Manuell",
    ["No answer"] = "Keine Antwort",
    ["Please wait (at least 60 seconds between announcements)."] = "Bitte kurz warten (mind. 60 Sek. zwischen Ankündigungen).",
    ["Announced in %d channel(s)."] = "Angekündigt in %d Kanal/Kanälen.",
    ["No matching channel found (trade only works in cities). Pick channels with the Channels button."] = "Kein passender Kanal gefunden (Handel nur in Städten). Kanäle über den Button Kanäle wählen.",

    -- Data
    ["Bronze box"] = "Bronze-Kiste",
    ["Iron box"] = "Eisen-Kiste",
    ["Steel box"] = "Stahl-Kiste",
    ["Mithril box"] = "Mithril-Kiste",
    ["Thorium box"] = "Thorium-Kiste",
    ["Eternium box"] = "Eternium-Kiste",

    -- State
    ["Duty: "] = "Dienst: ",
    ["Duty"] = "Dienst",
    ["ON"] = "AN",
    ["OFF"] = "AUS",
    ["New request from |cffffd100%s|r"] = "Neue Anfrage von |cffffd100%s|r",
    ["Tip from %s: |cffffd100%s|r"] = "Trinkgeld von %s: |cffffd100%s|r",

    -- Toast
    ["Open Picky"] = "Picky öffnen",
    ["Box, skill %d"] = "Kiste, Skill %d",
    ["Box unknown"] = "Kiste unbekannt",
    ["New request"] = "Neue Anfrage",
    ["Will be invited automatically"] = "Wird automatisch eingeladen",
    ["Already in your group"] = "Ist schon in deiner Gruppe",
    ["Waiting - click: invite now"] = "Wartet - Klick: jetzt einladen",
    ["Click: invite"] = "Klick: einladen",
    ["Tip"] = "Trinkgeld",
    ["Thank-you message sent"] = "Danke-Nachricht wurde gesendet",
    ["Thank-you follows when you leave"] = "Das Danke folgt beim Verlassen",
    ["Whisper to %s failed: %s"] = "Flüstern an %s fehlgeschlagen: %s",
    ["EasyLockpick is also active: two lockpicking addons on the same slots can disturb each other. Disable one of them."] = "EasyLockpick ist ebenfalls aktiv: zwei Schlossknack-Addons auf denselben Plätzen können sich stören. Schalte eines davon ab.",
    ["Request from %s (%s)"] = "Anfrage von %s (%s)",
    ["Request from %s"] = "Anfrage von %s",
    ["%s: skill too low (needs %d)"] = "%s: Skill zu niedrig (braucht %d)",
    ["%s is waiting"] = "%s wartet",
    ["%s invited"] = "%s eingeladen",
    ["%s did not join"] = "%s ist nicht beigetreten",
    ["%s joined the group"] = "%s ist beigetreten",
    ["Group with %s ended"] = "Gruppe mit %s beendet",
    ["Box picked"] = "Kiste geknackt",
    ["Open (%d)"] = "Offen (%d)",
    ["Done (%d)"] = "Erledigt (%d)",
    ["Boxes %d"] = "Kisten %d",
    ["Delete finished"] = "Erledigte löschen",
    ["Really delete?"] = "Wirklich löschen?",
    ["Nothing finished yet."] = "Noch nichts erledigt.",
    ["Leave"] = "Gehen",
    ["Leaving in %d s"] = "Gehe in %d s",
    ["(invited you)"] = "(hat dich eingeladen)",
    ["%s invited you"] = "%s hat dich eingeladen",
    ["Announcement posted"] = "Ankündigung gesendet",

    -- Pick
    ["Right-click to pick"] = "Rechtsklick zum Knacken",

    -- UI: window
    ["Announce"] = "Ankündigen",
    ["%s needs lockpicking %d, you have %d"] = "%s braucht Schlossknacken %d, du hast %d.",
    ["Box too high"] = "Kiste zu hoch",
    ["Reply to whispers that need a higher skill"] = "Auf Flüstern antworten, wenn der Skill nicht reicht",
    ["Skill too high reply ({need} = needed skill, {skill} = your skill)"] = "Antwort bei zu hohem Skill ({need} = nötiger Skill, {skill} = dein Skill)",
    ["%s trades with you (without joining the group)"] = "%s handelt mit dir (ohne der Gruppe beizutreten)",
    ["The game blocked the announcement"] = "Das Spiel hat die Ankündigung blockiert",
    ["Trade complete"] = "Handel abgeschlossen",
    ["No tip"] = "Kein Trinkgeld",
    ["Click: thank & leave group"] = "Klick: danken und Gruppe verlassen",
    ["Click: thank"] = "Klick: danken",
    ["Click: close"] = "Klick: schließen",
    ["Click: leave group"] = "Klick: Gruppe verlassen",
    ["Click: tell the customer"] = "Klick: dem Kunden Bescheid sagen",
    ["Sorry, your box needs lockpicking %d, but my skill is only %d."] = "Sorry, deine Kiste braucht Schlossknacken %d, mein Skill ist aber nur %d.",
    ["nonrogue.1"] = "Nur Schurken knacken Schlösser.\nAlle anderen starren die Kiste an.",
    ["nonrogue.2"] = "Keine Dolche, keine Dietriche, kein Dienst.\nKomm als Schurke wieder.",
    ["nonrogue.3"] = "Deine Klasse (%s) öffnet Kisten mit Hoffnung.\nEin Schurke öffnet sie mit Können.",
    ["nonrogue.4"] = "Verschlossene Kiste? Hau fester drauf.\nOder spiel einen Schurken.",
    ["nonrogue.5"] = "Verstohlenheit, Dolche und ein Dietrich:\ndas Schurken-Starterpaket. Du hast nichts davon.",
    ["nonrogue.6"] = "Dieses Fenster ist nur für Schurken.\nDer Rest darf die Beute aus der Ferne bewundern.",
    ["Channels"] = "Kanäle",
    ["Listen in: Picky only reacts to the ticked chats (whispers are always read). Advertise in: the Announce button posts only into the ticked channels."] = "Lesen in: Picky reagiert nur auf die angehakten Chats (Flüstern wird immer gelesen). Werben in: Der Button Ankündigen schickt nur in die angehakten Kanäle.",
    ["Listen in (%d/%d)"] = "Lesen in (%d/%d)",
    ["Advertise in (%d/%d)"] = "Werben in (%d/%d)",
    ["Say"] = "Sagen",
    ["Yell"] = "Schreien",
    ["Guild"] = "Gilde",
    ["You have not joined any channels yet."] = "Du bist noch keinem Kanal beigetreten.",
    ["empty.requests"] = "Noch keine Anfragen.\nSchalte oben den Dienst ein und bleib in einer Stadt\noder einem Handelskanal.",
    ["Invite"] = "Einladen",
    ["Free - waiting for requests"] = "Frei - warte auf Anfragen",
    ["Queue"] = "Warteschlange",
    ["Picked %d   ·   Tips %s"] = "Geknackt %d   ·   Trinkgeld %s",
    ["needs"] = "braucht",
    ["Lockpicking %d%s / %d"] = "Schlossknacken %d%s / %d",
    ["Lockpicking %d%s / %d%s"] = "Schlossknacken %d%s / %d%s",
    ["Current stage %s  ·  %d points to the next"] = "Aktuelle Stufe %s  ·  noch %d Punkte bis zur nächsten",
    ["Practice on these boxes"] = "Übe an diesen Kisten",
    ["Where to find them?"] = "Wo findest du sie?",
    ["Hint"] = "Tipp",
    ["Box"] = "Kiste",
    ["In your bags"] = "In deinen Taschen",
    ["no locked boxes"] = "keine Schließkisten",
    ["Requests"] = "Anfragen",
    ["Settings"] = "Einstellungen",
    ["Guide: leveling lockpicking"] = "Guide: Schlossknacken skillen",
    ["Click: pick the next box"] = "Klick: nächste Kiste knacken",
    ["Click: open the next box"] = "Klick: nächste Kiste öffnen",
    ["%d to pick, %d to open"] = "%d zu knacken, %d zu öffnen",
    ["%d boxes in your bags"] = "%d Kisten in den Taschen",
    ["No box to pick or open in your bags"] = "Keine Kiste zum Knacken oder Öffnen in den Taschen",
    ["%d need more skill"] = "%d brauchen mehr Skill",
    ["On duty"] = "Dienst AN",
    ["Off duty"] = "Dienst AUS",
    ["on"] = "an",
    ["off"] = "aus",
    ["Picked %d  ·  Tips %s"] = "Geknackt %d  ·  Trinkgeld %s",
    ["Click"] = "Klick",
    ["Shift-click"] = "Umschalt-Klick",
    ["announce"] = "ankündigen",
    ["open window"] = "Fenster öffnen",
    ["Right-click"] = "Rechtsklick",
    ["toggle duty"] = "Dienst an/aus",
    -- Guide
    ["Lockpicking"] = "Schlossknacken",
    ["Trained skill: %d"] = "Gelernter Skill: %d",
    ["Bonus (gear, buffs): +%d"] = "Bonus (Ausrüstung, Buffs): +%d",
    ["Limit of your rank: %d, train for more"] = "Grenze deines Rangs: %d, beim Lehrer weitertrainieren",
    ["Limit of your level: %d (5 x level)"] = "Grenze deiner Stufe: %d (5 x Stufe)",
    ["You can reach %d right now. The maximum is 300."] = "Du kannst im Moment bis %d kommen. Das Maximum ist 300.",
    ["Buccaneer's Strongbox"] = "Piratenkiste (Buccaneer's Strongbox)",
    ["Practice Lockbox"] = "Übungsschlosskiste (Practice Lockbox)",
    ["Footlocker"] = "Schließkiste (Footlocker)",
    ["Battered Footlocker"] = "Ramponierte Schließkiste (Battered Footlocker)",
    ["Waterlogged Footlocker"] = "Durchnässte Schließkiste (Waterlogged Footlocker)",
    ["Dented Footlocker (lower)"] = "Verbeulte Schließkiste, unten (Dented Footlocker, 200)",
    ["Dented Footlocker (175)"] = "Verbeulte Schließkiste (Dented Footlocker, 175)",
    ["Dented Footlocker (upper)"] = "Verbeulte Schließkiste, oben (Dented Footlocker, 225)",
    ["Mossy Footlocker"] = "Moosige Schließkiste (Mossy Footlocker)",
    ["Scarlet Footlocker"] = "Scharlachrote Schließkiste (Scarlet Footlocker)",
    ["Heavy Junkbox"] = "Schwere Plunderkiste (Heavy Junkbox)",
    ["Good for skill points up to about 100."] = "Gibt Skillpunkte bis etwa 100.",
    ["Respawns very fast."] = "Respawnt sehr schnell.",
    ["Upstairs in Angor Fortress."] = "Oben in der Angor-Festung.",
    ["The ones on the shore open from the start, the ones in the water from skill 110."] = "Die am Ufer lassen sich gleich öffnen, die im Wasser ab Skill 110.",
    ["Gives points in the lower part until they stop coming, then move to the upper part."] = "Im unteren Teil bekommst du Punkte, bis keine mehr kommen. Dann wechsle in den oberen Teil.",
    ["Downstairs in Angor Fortress. Gives a point every time until skill 215."] = "Unten in der Angor-Festung. Gibt bis Skill 215 jedes Mal einen Punkt.",
    ["Gives points up to skill 300."] = "Gibt Punkte bis Skill 300.",
    ["Found in Desolace, Swamp of Sorrows, Tanaris and Azshara."] = "Zu finden in Desolace, im Sumpf der Sorgen, in Tanaris und Azshara.",
    ["Found in Tyr's Hand, which is full of level 55-60 elites."] = "Zu finden in Tyrs Hand, voller Elite-Gegner der Stufen 55-60.",
    ["Comes from pickpocketing level 51-60 humanoids."] = "Kommt vom Taschendiebstahl bei Humanoiden der Stufen 51-60.",
    ["Ship south of Ratchet"] = "Schiff südlich von Ratschet",
    ["Inside the ship. Fast respawn, two rogues can skill up together."] = "Im Inneren des Schiffs. Schneller Respawn, zwei Schurken können zusammen skillen.",
    ["Alther's Mill"] = "Altherns Mühle",
    ["Practice Lockboxes also stand north of Lake Everstill. They respawn very fast."] = "Übungsschlosskisten stehen auch nördlich vom Immersee. Sie respawnen sehr schnell.",
    ["Windshear Crag"] = "Windscherenkluft",
    ["The higher boxes are further inside and higher up (Windshear Mine)."] = "Die höheren Kisten stehen weiter drinnen und weiter oben (Windscherenmine).",
    ["Murloc camps"] = "Murloc-Lager",
    ["The higher boxes are in the inner camps."] = "Die höheren Kisten stehen in den inneren Lagern.",
    ["Durnholde Keep"] = "Burg Durnholde",
    ["The higher boxes are on the upper ring."] = "Die höheren Kisten stehen auf dem oberen Ring.",
    ["Angor Fortress"] = "Angor-Festung",
    ["Sar'theris Strand"] = "Sar'theris-Strand",
    ["Other rogues often camp at Angor Fortress."] = "An der Angor-Festung stehen oft andere Schurken.",
    ["The Slag Pit"] = "Die Schlackengrube",
    ["The cave in the middle of Searing Gorge. Lower ones need 200, upper ones 225."] = "Die Höhle in der Mitte der Sengenden Schlucht. Die unteren brauchen 200, die oberen 225.",
    ["Lost Rigger Cove"] = "Lost Rigger Cove",
    ["Tyr's Hand"] = "Tyrs Hand",
    ["Tyr's Hand is full of level 55-60 elites. Only go if you can handle them."] = "Tyrs Hand ist voller Elite-Gegner der Stufen 55-60. Geh nur hin, wenn du dem gewachsen bist.",
    ["Keep Thieves' Tools in your bags, or Pick Lock will not work."] = "Du brauchst das Diebeswerkzeug in deinen Taschen, sonst funktioniert Schloss knacken nicht.",
    ["Then go to Zoram Strand (Ashenvale) for the Waterlogged Footlockers: they take you to 110."] = "Danach zum Zoram-Strand (Ashenvale) zu den Durchnässten Schließkisten: Sie bringen dich bis 110.",
    ["Then go inside Lake Everstill for the Waterlogged Footlockers: they take you to 110."] = "Danach in den Immersee zu den Durchnässten Schließkisten: Sie bringen dich bis 110.",
    ["Quests from level 16: Alliance 'Redridge Rendezvous' then 'Alther's Mill', Horde 'Wrenix of Ratchet' then 'Plundering the Plunders'. They give the Thieves' Tools."] = "Quests ab Stufe 16: Allianz 'Redridge Rendezvous' und dann 'Alther's Mill', Horde 'Wrenix of Ratchet' und dann 'Plundering the Plunders'. Sie geben dir das Diebeswerkzeug.",
    ["Pick the Practice Lockboxes up to at least 80, then move on to the Waterlogged Footlockers."] = "Knacke die Übungsschlosskisten bis mindestens 80, dann zieh zu den Durchnässten Schließkisten weiter.",
    ["Northeast of Menethil Harbor."] = "Nordöstlich von Menethil.",
    ["Deep below the water on the coast of the Veiled Sea. You can reach 200 here."] = "Tief unter Wasser an der Küste des Verhüllten Meeres. Hier kommst du bis 200.",
    ["Underwater mobs and a short breath bar: bring Water Breathing."] = "Gegner unter Wasser und wenig Atem: Nimm Wasseratmung mit.",
    ["Temple of Atal'Hakkar"] = "Tempel von Atal'Hakkar",
    ["Swamp of Sorrows. From 175 you can open the Mossy Footlockers; they give points up to 200."] = "Sumpf des Elends. Ab 175 kannst du die Moosigen Schließkisten öffnen, sie geben Punkte bis 200.",
    ["Battered upstairs from 150 to 175, then Dented downstairs up to 200."] = "Ramponierte oben von 150 bis 175, dann Verbeulte unten bis 200.",
    ["Circle the area until 225, then work the upper levels to reach 250."] = "Lauf das Gebiet ab, bis du 225 hast, dann arbeite die oberen Ebenen bis 250 ab.",
    ["You can also pickpocket mobs here for extra boxes."] = "Du kannst hier auch Gegner ausrauben, um an weitere Kisten zu kommen.",
    ["Bay of Storms"] = "Bucht der Stürme",
    ["Azshara. Mossy Footlockers from 225 up to 250. Harder, but handy when Searing Gorge is crowded."] = "Azshara. Moosige Schließkisten ab 225 bis 250. Schwerer, aber praktisch, wenn die Sengende Schlucht voll ist.",
    ["Tanaris, east of the Caverns of Time. Dented Footlockers from 225, slower than the Slag Pit."] = "Tanaris, östlich der Höhlen der Zeit. Verbeulte Schließkisten ab 225, langsamer als die Schlackengrube.",
    ["Scarlet Footlockers from 265. You can spam them up to 300. The boxes respawn slowly."] = "Scharlachrote Schließkisten ab 265. Du kannst sie bis 300 immer wieder öffnen. Die Kisten respawnen langsam.",
    ["250 to 265: the Shadowforge Lock in Blackrock Depths. It only works until 265; reset the instance to get back to it."] = "250 bis 265: das Schattenschmiede-Schloss in den Schwarzfels-Tiefen. Es funktioniert nur bis 265, setze die Instanz zurück, um wieder hinzukommen.",
    ["Very easy, tested from 160 to 170: only the upper Battered Footlockers still give points after 150, one point each. The lower ones are green and give nothing. The boxes respawn slowly. A good choice while your level holds you back."] = "Sehr einfach, getestet von 160 bis 170: Nur die oberen Ramponierten Schließkisten geben nach 150 noch Punkte, jeweils einen. Die unteren sind grün und geben nichts. Die Kisten respawnen langsam. Eine gute Wahl, solange deine Stufe dich bremst.",
    ["Map"] = "Karte",
    ["Where to practice"] = "Wo üben",
    ["All boxes"] = "Alle Kisten",
    ["Best spot"] = "Bester Ort",
    ["Alliance"] = "Allianz",
    ["Horde"] = "Horde",
    ["Level %d-%d"] = "Stufe %d-%d",
    ["Your level limits your skill. Reach level %d to raise it further."] = "Deine Stufe begrenzt deinen Skill. Erreiche Stufe %d, um weiter zu steigen.",
    ["Needs skill %d"] = "Braucht Skill %d",
    ["No skill requirement"] = "Keine Skill-Anforderung",
    ["Click: open the map and set a pin"] = "Klick: Karte öffnen und Markierung setzen",
    ["Pin set: %s (%.1f, %.1f)"] = "Markierung gesetzt: %s (%.1f, %.1f)",
    ["Map opened: %s"] = "Karte geöffnet: %s",
    ["Could not open the map."] = "Die Karte konnte nicht geöffnet werden.",
    ["Boxes by required skill. Hover for details."] = "Kisten nach benötigtem Skill. Maus darüber für Details.",
    ["Pick Pocket only"] = "Nur per Taschendiebstahl",
    ["Boxes here"] = "Kisten hier",

    -- UI: settings
    ["Group"] = "Gruppe",
    ["Display"] = "Anzeige",
    ["Messages"] = "Nachrichten",
    ["Announcement"] = "Ankündigung",
    ["Invite players automatically"] = "Spieler automatisch einladen",
    ["A customer is in the group: invite the next one when he has left."] = "Ein Kunde ist in der Gruppe: lade den nächsten ein, wenn er gegangen ist.",
    ["Invite one customer, the others wait"] = "Nur einen Kunden einladen, die anderen warten",
    ["Also invite when no box is mentioned"] = "Auch einladen, wenn keine Kiste genannt wird",
    ["Accept invites automatically"] = "Einladungen automatisch annehmen",
    ["Whisper a greeting after joining"] = "Begrüßung nach Beitritt flüstern",
    ["Leave the group automatically"] = "Gruppe automatisch verlassen",
    ["Only when nobody else is in the group."] = "Nur wenn niemand sonst in der Gruppe ist.",
    ["Wait after the last trade:"] = "Nach dem Handel warten:",
    ["Thank-you after:"] = "Danke nach:",
    ["Sent right away when leaving the group or clicking the pop-up."] = "Sofort beim Verlassen der Gruppe oder per Klick auf das Pop-up.",
    ["seconds"] = "Sekunden",
    ["Thank-you message after a trade"] = "Danke-Nachricht nach dem Handel",
    ["Pop-up (toast) for requests and tips"] = "Meldung (Toast) bei Anfragen und Trinkgeld",
    ["Chat line for new requests"] = "Zeile im Chat bei neuer Anfrage",
    ["Flash the taskbar"] = "Taskleiste blinken lassen",
    ["Sound for new requests"] = "Ton bei neuer Anfrage",
    ["Request sound (click to hear and choose)"] = "Ton für neue Anfragen (Klick = anhören und wählen)",
    ["Whisper"] = "Flüstern",
    ["Auction"] = "Auktion",
    ["Auction 2"] = "Auktion 2",
    ["Raid"] = "Raid",
    ["Box button also opens picked boxes"] = "Geknackte Kisten mit dem Kisten-Button öffnen",
    ["%d to pick"] = "%d zu knacken",
    ["Tooltip hint on locks"] = "Hinweis im Tooltip bei Schlössern",
    ["Minimap button"] = "Minimap-Button",
    ["Window size"] = "Fenstergröße",
    ["Greeting (after joining the group)"] = "Begrüßung (nach Gruppenbeitritt)",
    ["Thanks (for tips)"] = "Danke (bei Trinkgeld)",
    ["Thanks (no tip)"] = "Danke (ohne Trinkgeld)",
    ["Text ({skill} = skill, {pick} = spell link, {zone} = current zone; links can be inserted with Shift-click)"] = "Text ({skill} = Skill, {pick} = Zauber-Link, {zone} = aktuelle Zone; Links per Shift-Klick einfügbar)",

    -- Debug
    ["Inspecting what is under the mouse in 3 seconds ..."] = "Prüfe in 3 Sekunden, was unter der Maus liegt ...",
    ["Nothing under the mouse."] = "Nichts unter der Maus.",
    ["Clear log"] = "Protokoll leeren",
    ["Copy"] = "Kopieren",
    ["Press Ctrl+C to copy, then Esc"] = "Strg+C zum Kopieren, danach Esc",
    ["1. Simulate a request"] = "1. Anfrage simulieren",
    ["As chat"] = "Als Chat",
    ["As whisper"] = "Als Flüstern",
    ["No tip"] = "Kein Trinkgeld",
    ["Target: %s"] = "Ziel: %s",
    ["2. Invite a customer (several possible), target = active one"] = "2. Kunde einladen (mehrere möglich), Ziel = aktiver Kunde",
    ["3. Lockpicking: trade with and without a tip"] = "3. Lockpicking: Handel mit und ohne Trinkgeld",
    ["Reset settings"] = "Einstellungen zurücksetzen",
    ["Reset statistics"] = "Statistik zurücksetzen",
    ["Really? Click again"] = "Wirklich? Nochmal klicken",
    ["The settings of this window are back to the defaults (duty, statistics, orders, chat words and the positions stay)."] = "Die Einstellungen dieses Fensters sind wieder auf Standard (Dienst, Statistik, Aufträge, Chat-Wörter und die Positionen bleiben).",
    ["The statistics are back to zero."] = "Die Statistik steht wieder auf null.",
    ["Version"] = "Version",
    ["Never show this again"] = "Nicht mehr automatisch anzeigen",
    ["Changed"] = "Geändert",
    ["Fixed"] = "Behoben",
    ["Note"] = "Hinweis",
    ["Customer joins"] = "Kunde tritt bei",
    ["Customer leaves"] = "Kunde geht",
    ["Log"] = "Protokoll",
    ["Test mode"] = "Testmodus",
    ["Test mode: "] = "Testmodus: ",
    ["Test mode is on: a log is kept and invites, whispers and announcements are only simulated. The Test tab has the tools."] = "Der Testmodus ist an: Es wird ein Protokoll geführt, Einladungen, Flüstern und Ankündigungen werden nur simuliert. Der Test-Tab hat die Werkzeuge.",
    ["Test mode is ON: invites, whispers and announcements are only simulated. Turn it off in the Test tab."] = "Testmodus ist AN: Einladungen, Flüstern und Ankündigungen werden nur simuliert. Im Test-Tab ausschalten.",
    ["Test mode: announcement not sent"] = "Testmodus: Ankündigung nicht gesendet",
    ["Test mode: would have announced in %d channel(s) - nothing was sent. Turn off the test mode in the Test tab."] = "Testmodus: hätte in %d Kanal/Kanälen angekündigt - es wurde nichts gesendet. Testmodus im Test-Tab ausschalten.",
    ["Test mode is ON: everything is simulated, nothing real is sent. The log below records what Picky does."] = "Der Testmodus ist AN: Alles wird nur simuliert, es wird nichts Echtes gesendet. Das Protokoll unten zeigt, was Picky tut.",
    ["Live: Picky works normally. Turn the test mode on to use the tools below."] = "Live: Picky arbeitet normal. Schalte den Testmodus ein, um die Werkzeuge darunter zu nutzen.",
    ["Also print to chat"] = "Auch im Chat anzeigen",

    -- Chat words (Words.lua, WordsUI.lua)
    ["Chat filter"] = "Chat-Filter",
    ["Chat filter..."] = "Chat-Filter...",
    ["The words Picky looks for in chat. Look at them, add words of your language and try a sentence."] = "Die Wörter, nach denen Picky im Chat sucht. Sieh sie dir an, ergänze Wörter deiner Sprache und probiere einen Satz aus.",
    ["Picky: chat filter"] = "Picky: Chat-Filter",
    ["Picky reads chat for these words. A new language needs at least a rogue word, a box word and a request word. Own words are found at the start of a word, in any language (not inside another word)."] = "Picky sucht im Chat nach diesen Wörtern. Eine neue Sprache braucht mindestens ein Schurken-Wort, ein Kisten-Wort und ein Anfrage-Wort. Eigene Wörter werden am Anfang eines Wortes gefunden, in jeder Sprache (nicht mitten in einem anderen Wort).",
    ["Rogue words"] = "Schurken-Wörter",
    ["Box words"] = "Kisten-Wörter",
    ["Open words"] = "Öffnen-Wörter",
    ["Request words"] = "Anfrage-Wörter",
    ["Ignore: Words"] = "Ignor.: Wörter",
    ["Ignore: Ads"] = "Ignor.: Werbung",
    ["The report is in the box. Press Ctrl+C to copy it."] = "Der Bericht steht im Fenster. Mit Strg+C kopieren.",
    ["Boxes"] = "Kisten",
    ["Words for the rogue you are looking for: rogue, rogues ..."] = "Wörter für den gesuchten Schurken: rogue, schurke ...",
    ["Words for the box or the lock: chest, lockbox, junkbox ..."] = "Wörter für die Kiste oder das Schloss: chest, lockbox, kiste, truhe ...",
    ["Words for opening it: open, unlock, lockpick ..."] = "Wörter fürs Öffnen: open, unlock, öffnen, aufmachen ...",
    ["Words that show somebody is asking: lf, need, please, anyone ..."] = "Wörter, die zeigen, dass jemand fragt: lf, need, suche, please, anyone ...",
    ["A message with one of these is never a request: lfm, dps, wts, raid ..."] = "Eine Nachricht mit einem dieser Wörter ist nie eine Anfrage: lfm, dps, wts, raid ...",
    ["A message with one of these is an offer of another rogue: tips welcome, invite me, offering ..."] = "Eine Nachricht mit einem dieser Wörter ist das Angebot eines anderen Schurken: tips welcome, invite me, offering ...",
    ["Material words in a box name and the skill they need, for a guess when the message has no item link, then every box and chest Picky knows. Add a material word and its skill: bronzo 25"] = "Material-Wörter im Kistennamen und der nötige Skill, als Schätzung, wenn die Nachricht keinen Gegenstandslink hat, danach alle Kisten und Truhen, die Picky kennt. Ergänze ein Material-Wort mit Skill: bronzo 25",
    ["Built in"] = "Eingebaut",
    ["Built in (click a word to switch it off)"] = "Eingebaut (Klick auf ein Wort schaltet es ab)",
    ["Click: switch this word off or on again"] = "Klick: dieses Wort ab- oder wieder anschalten",
    ["Your own words (click a word to remove it)"] = "Eigene Wörter (Klick auf ein Wort entfernt es)",
    ["Click: remove this word"] = "Klick: dieses Wort entfernen",
    ["None yet."] = "Noch keine.",
    ["Add a word"] = "Wort hinzufügen",
    ["Add"] = "Hinzufügen",
    ["Troubleshooting"] = "Fehlerbehebung",
    ["Report a problem"] = "Problem melden",
    ["English"] = "Englisch",
    ["German"] = "Deutsch",
    ["Spanish"] = "Spanisch",
    ["French"] = "Französisch",
    ["Russian"] = "Russisch",
    ["Apply"] = "Übernehmen",
    ["Addon language: the texts of Picky. A change reloads the UI."] = "Addon-Sprache: die Texte von Picky. Eine Änderung lädt die Oberfläche neu.",
    ["Chat languages: the languages Picky understands in chat messages."] = "Chat-Sprachen: die Sprachen, die Picky in Chat-Nachrichten versteht.",
    ["Language"] = "Sprache",
    ["Automatic"] = "Automatisch",
    ["Addon language: %s"] = "Addon-Sprache: %s",
    ["Chat languages (%d/%d)"] = "Chat-Sprachen (%d/%d)",
    ["At least one language must stay on."] = "Mindestens eine Sprache muss an bleiben.",
    ["Found a bug? Something broken? Click the button and send the report it shows to the author."] = "Fehler gefunden? Etwas kaputt? Klicke auf den Button und schicke den angezeigten Bericht an den Autor.",
    ["Try a sentence"] = "Satz ausprobieren",
    ["Words found"] = "Gefundene Wörter",
    ["Type a chat sentence to see what Picky makes of it."] = "Schreibe einen Chat-Satz, um zu sehen, was Picky daraus macht.",
    ["Request"] = "Anfrage",
    ["No request"] = "Keine Anfrage",
    ["but as a whisper"] = "aber als Flüstern",
    ["No request in public chat"] = "Keine Anfrage im öffentlichen Chat",
    ["Skill needed: %d"] = "Nötiger Skill: %d",
    ["box"] = "Kiste",
    ["rogue"] = "Schurke",
    ["open"] = "öffnen",
    ["request"] = "Anfrage",
    ["ignore"] = "ignorieren",
    ["ad"] = "Werbung",
    ["An ignore word for groups and sales is in it."] = "Ein Ignorier-Wort für Gruppen und Verkäufe ist enthalten.",
    ["It looks like an offer of another rogue."] = "Es sieht nach dem Angebot eines anderen Schurken aus.",
    ["No box word (or open word and rogue word) found."] = "Kein Kisten-Wort (oder Öffnen-Wort und Schurken-Wort) gefunden.",
    ["It needs a rogue word, or a request word and an open word."] = "Es braucht ein Schurken-Wort oder ein Anfrage-Wort und ein Öffnen-Wort.",
    ["Write a word first."] = "Schreibe zuerst ein Wort.",
    ["This word has characters that are not allowed."] = "Dieses Wort enthält nicht erlaubte Zeichen.",
    ["This word is too long."] = "Dieses Wort ist zu lang.",
    ["This word is too short."] = "Dieses Wort ist zu kurz (mindestens 2 Buchstaben).",
    ["Unknown group."] = "Unbekannte Gruppe.",
    ["Not loaded yet."] = "Noch nicht geladen.",
    ["The skill must be between 1 and 300."] = "Der Skill muss zwischen 1 und 300 liegen.",
    ["This group is full."] = "Diese Gruppe ist voll.",
    ["You added this word already."] = "Dieses Wort hast du schon hinzugefügt.",
    ["This word is built in. Click it to switch it on again."] = "Dieses Wort ist eingebaut. Klicke darauf, um es wieder anzuschalten.",
    ["This word is built in already."] = "Dieses Wort ist schon eingebaut.",
    ["Write the word and the skill, for example: bronzo 25"] = "Schreibe das Wort und den Skill, zum Beispiel: bronzo 25",
    ["Not added."] = "Nicht hinzugefügt.",
    ["Export"] = "Export",
    ["Import"] = "Import",
    ["Cancel"] = "Abbrechen",
    ["%d added, %d skipped"] = "%d hinzugefügt, %d übersprungen",
    ["Paste your words here, one per line (commas also work). Materials: the word and the skill, for example bronzo 25. Lines that start with # are ignored."] = "Füge deine Wörter hier ein, eines pro Zeile (Kommas gehen auch). Material: das Wort und der Skill, zum Beispiel bronzo 25. Zeilen, die mit # beginnen, werden ignoriert.",
}

-- The other languages are in LocaleES.lua, LocaleFR.lua and LocaleRU.lua (they register themselves here).
LP.TRANSLATIONS = { de = DE }
function LP.RegisterLocale(code, t) LP.TRANSLATIONS[code] = t end
LP.UI_LANGS = { "en", "de", "es", "fr", "ru" }   -- the languages of Picky's own texts
local LOCALE_CODE = { deDE = "de", esES = "es", esMX = "es", frFR = "fr", ruRU = "ru" }
function LP.LangOfLocale(locale) return LOCALE_CODE[locale] or "en" end   -- the language of Picky's texts for a client locale
local lang = LP.LangOfLocale(GetLocale())
LP.lang = lang
local isGerman = (lang == "de")
LP.isGerman = isGerman
LP.LOCALE = { EN = EN, DE = DE }   -- for the self tests

local L = setmetatable({}, {
    __index = function(_, key)
        local t = lang ~= "en" and LP.TRANSLATIONS[lang]
        if t and t[key] then return t[key] end
        return EN[key] or key
    end,
})
LP.L = L

-- Language can be switched at runtime (Developer tab). Texts that are built once at load time register a builder with
-- LP.OnLanguage(fn): it runs immediately and again whenever the language changes.
-- code: "en", "de", "es", "fr", "ru" or nil (= automatic, by client language)
LP.langHooks = {}
function LP.OnLanguage(fn)
    LP.langHooks[#LP.langHooks + 1] = fn
    fn()
end
function LP.SetLanguage(code)
    lang = nil
    for _, c in ipairs(LP.UI_LANGS) do if c == code then lang = c end end
    lang = lang or LP.LangOfLocale(GetLocale())
    LP.lang = lang
    isGerman = (lang == "de")
    LP.isGerman = isGerman
    for _, fn in ipairs(LP.langHooks) do pcall(fn) end
end

-- The language menu of the settings: Automatic and the languages of Picky's texts, each in its own language. Russian is only offered on a
-- Russian client (or when it is chosen already): the fonts of the other clients have no Cyrillic letters.
local NATIVE = { en = "English", de = "Deutsch", es = "Español", fr = "Français", ru = "Русский" }
function LP.UiLangName(code)
    if code == "auto" then return L["Automatic"] end
    if code == "ru" and GetLocale() ~= "ruRU" then return "Russian" end
    return NATIVE[code] or code
end
function LP.UiLangSources()
    local t = { { key = "auto", label = L["Automatic"] } }
    for _, c in ipairs(LP.UI_LANGS) do
        if c ~= "ru" or GetLocale() == "ruRU" or (LP.db and LP.db.lang == "ru") then t[#t + 1] = { key = c, label = LP.UiLangName(c) } end
    end
    return t
end

-- Both language versions of a text (to carry saved default texts along when the language changes)
function LP.Both(key)
    return EN[key] or key, DE[key] or EN[key] or key
end
-- The text of a key in every language (a saved default text in any of them is still a default)
function LP.AllVersions(key)
    local t = { EN[key] or key }
    for _, tr in pairs(LP.TRANSLATIONS) do if tr[key] then t[#t + 1] = tr[key] end end
    return t
end
