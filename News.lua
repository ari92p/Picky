-- Picky / News.lua : what is new, for the players (the Changelog window shows it once after an update, and from the settings).
-- Newest version first. Short and written for players; the long list for developers is CHANGELOG.md.
-- When a version is released: add its entry here (a test fails when the version of Picky.toc is newer than the newest entry).
local ADDON, LP = ...

-- Per version, per language: three lists, "new", "changed", "fixed"; every point is one sentence for the player.
LP.NEWS = {
    { version = "1.6.1",
      en = {
        new = {
          "A small arrow next to \"Announce\" opens a list of your channels: a click posts only there. Each channel pauses 60 seconds on its own.",
          "The notification popup can be dragged with the left mouse button and stays where you put it. A click still does the usual action.",
        },
        changed = {},
        fixed = {},
      },
    },
    { version = "1.6.0",
      en = {
        new = {
          "Picky understands requests in Spanish, French and Russian too. The button \"Chat languages\" in the Chat filter window chooses the languages (by default English and your own) and the list shows their words.",
          "The texts of Picky are available in Spanish, French and Russian. The button \"Addon language\" at the top of the settings switches the language (a change reloads the UI).",
        },
        changed = {},
        fixed = {},
      },
    },
    { version = "1.5.7",   -- (from here on only English: the window shows it on a German client too)
      en = {
        new = {
          "New \"Report a problem\" button in the settings (or /picky report): a text to copy and send to the author when something goes wrong. Player names become P1, P2 ... and your own message texts are left out.",
        },
        changed = {},
        fixed = {
          "Picking a box in the trade window no longer uses a script command (/run). The game can warn \"attempting to run a custom script\" about those.",
        },
      },
    },
    { version = "1.5.6",
      en = {
        new = {
          "Your own words in the Words window can have two letters (for example \"uc\" or \"tb\"). A two-letter word only counts as a whole word, so \"tb\" does not match \"tbc\".",
        },
        changed = {},
        fixed = {
          "In the Words window, the sentence test is tried again when you remove a word or switch a built-in word off.",
        },
      },
      de = {
        new = {
          "Eigene Wörter im Wörter-Fenster dürfen zwei Buchstaben haben (zum Beispiel \"uc\" oder \"tb\"). Ein Wort mit zwei Buchstaben zählt nur als ganzes Wort, \"tb\" trifft also nicht \"tbc\".",
        },
        changed = {},
        fixed = {
          "Im Wörter-Fenster wird der Testsatz neu bewertet, wenn du ein Wort entfernst oder ein eingebautes Wort ausschaltest.",
        },
      },
    },
    { version = "1.5.5",
      en = {
        new = {},
        changed = {},
        fixed = {
          "When you are invited into someone else's group, the greeting is no longer whispered to everyone in it. It only goes to the players in your own group.",
          "A box picked for a group member who is not your customer no longer counts for your customer, and the customer no longer gets a thank-you without a tip for it.",
          "The \"Trade complete\" pop-up closes when the customer opens the next trade.",
          "A public chat message with \"rogue\" and a box word but nothing that asks or says open (for example advertisements in other languages) is no longer taken for a request.",
        },
      },
      de = {
        new = {},
        changed = {},
        fixed = {
          "Wirst du in die Gruppe eines anderen eingeladen, bekommt nicht mehr jeder dort die Begrüßung. Sie geht nur noch an Spieler in deiner eigenen Gruppe.",
          "Eine Kiste für ein Gruppenmitglied, das nicht dein Kunde ist, zählt nicht mehr für deinen Kunden, und er bekommt dafür kein Danke ohne Trinkgeld mehr.",
          "Das Pop-up \"Handel abgeschlossen\" schließt sich, wenn der Kunde den nächsten Handel öffnet.",
          "Eine Nachricht im öffentlichen Chat mit \"Rogue\" und einem Kistenwort, aber ohne Frage oder \"open\" (zum Beispiel Werbung in anderen Sprachen), gilt nicht mehr als Anfrage.",
        },
      },
    },
    { version = "1.5.4",
      en = {
        new = {},
        changed = {},
        fixed = {
          "A customer who is already in your group no longer shows up as a second request when he writes again later.",
          "After a /reload the greeting is not sent a second time to people who are already in your group.",
        },
      },
      de = {
        new = {},
        changed = {},
        fixed = {
          "Ein Kunde, der schon in deiner Gruppe ist, erscheint nicht mehr als zweite Anfrage, wenn er später wieder schreibt.",
          "Nach einem /reload wird die Begrüßung nicht noch einmal an Leute geschickt, die schon in deiner Gruppe sind.",
        },
      },
    },
    { version = "1.5.3",
      en = {
        new = {
          "New setting \"Thank-you after N seconds\" (Settings > Group, 5 by default). Leaving the group or a click on the pop-up still thanks right away.",
        },
        changed = {},
        fixed = {},
      },
      de = {
        new = {
          "Neue Einstellung \"Danke nach N Sekunden\" (Einstellungen > Gruppe, standardmäßig 5). Beim Verlassen der Gruppe oder per Klick auf das Pop-up kommt das Danke weiter sofort.",
        },
        changed = {},
        fixed = {},
      },
    },
    { version = "1.5.1",
      en = {
        new = {},
        changed = {
          "Picky no longer sleeps while you are stealthed, only in a fight. Chat requests and the box count work in stealth now.",
        },
        fixed = {
          "The box count could stay stale after a fight or a zone change until a reload. It counts again after the next change in your bags.",
        },
        note = {
          "Want to help shape Picky? Message me on Discord: ari92p. Ideas, bugs and wishes are welcome.",
        },
      },
      de = {
        new = {},
        changed = {
          "Picky schläft nicht mehr in Verstohlenheit, nur noch im Kampf. Chat-Anfragen und die Kistenzahl funktionieren jetzt auch in Verstohlenheit.",
        },
        fixed = {
          "Die Kistenzahl konnte nach einem Kampf oder Zonenwechsel bis zum Reload veraltet bleiben. Sie zählt jetzt nach der nächsten Änderung in deinen Taschen wieder.",
        },
        note = {
          "Du willst Picky mitgestalten? Schreib mir auf Discord: ari92p. Ideen, Fehler und Wünsche sind willkommen.",
        },
      },
    },
    { version = "1.5.0",
      en = {
        new = {
          "Several customers can be in the group at once. The first one is served first, the others wait in the group.",
          "Everyone who joins the group gets the greeting, not only the players Picky invited.",
          "New text for a trade without a tip (Settings > Messages). The thank-you comes a few seconds after the trade.",
          "New: yell as a place to advertise. New: buttons to reset the settings and the statistics (Settings, at the end).",
        },
        changed = {
          "The box button in the window only picks the boxes in your bags now. A new setting lets it open them too.",
          "The announcement placeholder is now {zone} (it was {city}, later {area}). Saved texts are changed once, the old names still work.",
          "Picky leaves the group by itself only when you switch it on, and only when nobody else is in the group. The trade pop-up never takes you out of a group with others.",
        },
        fixed = {
          "Invites and whispers use the whole name of a player. Before, the short name could fail (\"player not online\").",
          "Off duty, gold from a trade is no tip any more: no pop-up, no thank-you, not counted.",
        },
      },
      de = {
        new = {
          "Mehrere Kunden können gleichzeitig in der Gruppe sein. Der erste wird zuerst bedient, die anderen warten in der Gruppe.",
          "Jeder, der der Gruppe beitritt, bekommt die Begrüßung, nicht nur die Spieler, die Picky eingeladen hat.",
          "Neuer Text für einen Handel ohne Trinkgeld (Einstellungen > Nachrichten). Das Danke kommt ein paar Sekunden nach dem Handel.",
          "Neu: Schreien als Ort für die Werbung. Neu: Buttons zum Zurücksetzen der Einstellungen und der Statistik (Einstellungen, ganz unten).",
        },
        changed = {
          "Der Kisten-Button im Fenster knackt jetzt nur noch die Kisten in deinen Taschen. Eine neue Einstellung lässt ihn sie auch öffnen.",
          "Der Platzhalter in der Werbung heißt jetzt {zone} (vorher {city}, später {area}). Gespeicherte Texte werden einmal umgestellt, die alten Namen funktionieren weiter.",
          "Picky verlässt die Gruppe nur noch von selbst, wenn du es einschaltest, und nur wenn sonst niemand in der Gruppe ist. Das Pop-up nach dem Handel nimmt dich nie aus einer Gruppe mit anderen.",
        },
        fixed = {
          "Einladungen und Flüstern nutzen den ganzen Namen eines Spielers. Vorher konnte der kurze Name scheitern (\"Spieler nicht online\").",
          "Außer Dienst ist Gold aus einem Handel kein Trinkgeld mehr: kein Pop-up, kein Danke, keine Zählung.",
        },
      },
    },
    { version = "1.4.1",
      en = { new = {}, changed = {
          "The Chat filter's export now holds all built-in words of a group, followed by your own words, so you can translate the whole list and import it again.",
        }, fixed = {} },
      de = { new = {}, changed = {
          "Der Export im Chat-Filter enthält jetzt alle eingebauten Wörter einer Gruppe, danach deine eigenen. So kannst du die ganze Liste übersetzen und wieder importieren.",
        }, fixed = {} },
    },
    { version = "1.4.0",
      en = {
        new = {
          "The Chat filter window (Settings > Chat filter, or /picky filter) shows every word the chat detection uses. You can add your own words, switch built-in ones off, and export or import them, so other languages work too.",
          "\"Try a sentence\" in that window shows whether Picky takes a chat message for a request, and why or why not.",
        },
        changed = {
          "A whispered message follows the same exclusions as public chat: offers of other rogues, group searches and sales are no requests when whispered either.",
          "The announcement placeholder {city} is now {area}. Saved texts are changed once, the old name still works.",
        },
        fixed = {
          "Capital letters outside A-Z (umlauts, accents, Greek and Cyrillic) were not lowercased, so requests using them were not recognised.",
          "Blocked action reports at the start of a fight (ActionButton:SetAttribute): Picky no longer hooks the game's tooltip handling.",
        },
      },
      de = {
        new = {
          "Das Chat-Filter-Fenster (Einstellungen > Chat-Filter oder /picky filter) zeigt jedes Wort der Chat-Erkennung. Du kannst eigene Wörter hinzufügen, eingebaute abschalten sowie exportieren und importieren, so geht Picky auch in anderen Sprachen.",
          "\"Satz ausprobieren\" in diesem Fenster zeigt, ob Picky eine Chat-Nachricht für eine Anfrage hält, und warum oder warum nicht.",
        },
        changed = {
          "Geflüsterte Nachrichten folgen den gleichen Ausschlüssen wie der öffentliche Chat: Angebote anderer Schurken, Gruppensuchen und Verkäufe sind auch geflüstert keine Anfragen.",
          "Der Platzhalter in der Werbung heißt jetzt {area} statt {city}. Gespeicherte Texte werden einmal umgestellt, der alte Name funktioniert weiter.",
        },
        fixed = {
          "Große Buchstaben wie Ö wurden nicht klein gemacht, darum galt \"Öffnet jemand meine Truhe?\" nicht als Anfrage.",
          "Meldungen über blockierte Aktionen am Kampfbeginn (ActionButton:SetAttribute): Picky hängt sich nicht mehr in die Tooltip-Verarbeitung des Spiels.",
        },
      },
    },
    { version = "1.3.4",
      en = {
        new = {
          "New commands /picky taint, /picky guard, /picky block and /picky copy to find out what is behind a report of a blocked action.",
        },
        changed = {
          "Picky shows its tooltips in its own tooltip and no longer writes the key binding names of the game. The keys still work, in the key binding list they show as PICKY_TOGGLE and PICKY_AD.",
          "Picky also sleeps while you are stealthed, not only in a fight, and wakes up when the stealth ends.",
        },
        fixed = {},
      },
      de = {
        new = {
          "Neue Befehle /picky taint, /picky guard, /picky block und /picky copy, um herauszufinden, was hinter einer Meldung über eine blockierte Aktion steckt.",
        },
        changed = {
          "Picky zeigt seine Tooltips in einem eigenen Tooltip und schreibt die Tastenbelegungs-Namen des Spiels nicht mehr. Die Tasten gehen weiter, in der Tastenliste heißen sie PICKY_TOGGLE und PICKY_AD.",
          "Picky schläft auch in Verstohlenheit, nicht nur im Kampf, und wacht auf, wenn die Verstohlenheit endet.",
        },
        fixed = {},
      },
    },
    { version = "1.3.3",
      en = {
        new = {
          "Picky sleeps while you fight: its events are off, its timers wait, and the window, toast, click area and box button are gone. After the fight it wakes up and reads equipment, skill, group and bags once.",
        },
        changed = {
          "Advertisements of other rogues (\"services are now available ... tips accepted\", \"can open all lockboxes\") are no longer taken for requests.",
        },
        fixed = {
          "A reload or login in the middle of a fight no longer loses the login events.",
        },
      },
      de = {
        new = {
          "Picky schläft, solange du kämpfst: Seine Ereignisse sind aus, seine Zeitgeber warten, und Fenster, Hinweis, Klickfläche und Kisten-Button sind weg. Nach dem Kampf wacht es auf und liest Ausrüstung, Skill, Gruppe und Taschen einmal neu.",
        },
        changed = {
          "Werbung anderer Schurken (\"services are now available ... tips accepted\", \"can open all lockboxes\") gilt nicht mehr als Anfrage.",
        },
        fixed = {
          "Ein Reload oder Login mitten im Kampf verliert die Login-Ereignisse nicht mehr.",
        },
      },
    },
    { version = "1.3.2",
      en = { new = {}, changed = {}, fixed = {
          "More advertisements of other rogues are no longer taken for requests, for example \"can open ...\" as a statement or \"tip whatever you want or nothing at all\".",
          "Requests that were taken for advertisements are found again: a question mark counts as asking, and so do \"der mir\", \"die mir\" and \"meine\".",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Weitere Werbung anderer Schurken gilt nicht mehr als Anfrage, zum Beispiel \"can open ...\" als Aussage oder \"tip whatever you want or nothing at all\".",
          "Anfragen, die für Werbung gehalten wurden, werden wieder erkannt: Ein Fragezeichen zählt als Fragen, ebenso \"der mir\", \"die mir\" und \"meine\".",
        } },
    },
    { version = "1.3.1",
      en = { new = {}, changed = {
          "Safer in combat: the buttons that cast Pick Lock (right-click area, box button) no longer run any Picky code inside their click. This was the cause of blocked action bars in combat.",
        }, fixed = {
          "Which box is being picked is noticed when the cast starts. The guard against clicking twice while a pick runs is removed for now, so a second quick click can cancel the pick.",
        } },
      de = { new = {}, changed = {
          "Sicherer im Kampf: Die Buttons, die Schlösser knacken (Rechtsklick-Fläche, Kisten-Button), führen in ihrem Klick keinen Picky-Code mehr aus. Das war die Ursache für blockierte Aktionsleisten im Kampf.",
        }, fixed = {
          "Welche Kiste gerade geknackt wird, merkt Picky beim Start des Zaubers. Der Schutz gegen doppeltes Klicken während des Knackens ist vorerst entfernt, ein zweiter schneller Klick kann das Knacken abbrechen.",
        } },
    },
    { version = "1.3.0",
      en = {
        new = {
          "The box button is back in the Picky window: one click picks or opens the next box, with cooldown swipe, tooltip and box count.",
        },
        changed = {
          "In combat Picky no longer does anything with the mouse that could disturb Blizzard's UI.",
        },
        fixed = {
          "Clicking the pick button over and over no longer cancels the running Pick Lock just before it finishes.",
          "The box button no longer causes Lua errors from \"secret\" cast times in combat.",
        },
      },
      de = {
        new = {
          "Der Kisten-Button ist zurück im Picky-Fenster: Ein Klick knackt oder öffnet die nächste Kiste, mit Abklingzeit, Tooltip und Kistenzahl.",
        },
        changed = {
          "Im Kampf macht Picky mit der Maus nichts mehr, was Blizzards Oberfläche stören könnte.",
        },
        fixed = {
          "Wildes Klicken auf den Knack-Button bricht das laufende Schloss knacken nicht mehr kurz vor dem Ende ab.",
          "Der Kisten-Button verursacht keine Lua-Fehler mehr durch \"geheime\" Zauberzeiten im Kampf.",
        },
      },
    },
    { version = "1.2.9",
      en = { new = {}, changed = {}, fixed = {
          "A box that can be picked can be moved in your bags again. The click area over it swallowed every mouse button, now only the right button belongs to it.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Eine Kiste, die man knacken kann, lässt sich in den Taschen wieder verschieben. Die Klickfläche darüber hat jede Maustaste verschluckt, jetzt gehört ihr nur noch die rechte.",
        } },
    },
    { version = "1.2.8",
      en = { new = {}, changed = {}, fixed = {
          "The right-click pick on locked boxes in your bags is back. It had been taken out by mistake in 1.2.7.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Das Knacken per Rechtsklick auf verschlossene Kisten in den Taschen ist zurück. Es war in 1.2.7 aus Versehen entfernt worden.",
        } },
    },
    { version = "1.2.7",
      en = { new = {}, changed = {
          "Picky no longer puts a button over or next to your bags, because that blocked Blizzard's action bars in combat. The box count on the minimap button stays.",
          "The box button in the window header was removed.",
        }, fixed = {} },
      de = { new = {}, changed = {
          "Picky legt keinen Button mehr über oder neben deine Taschen, weil das Blizzards Aktionsleisten im Kampf blockiert hat. Die Kistenzahl am Minimap-Button bleibt.",
          "Der Kisten-Button in der Kopfzeile des Fensters wurde entfernt.",
        }, fixed = {} },
    },
    { version = "1.2.6",
      en = { new = {}, changed = {}, fixed = {
          "Lua error \"attempt to index local 'msg' (a secret string value)\": Picky now skips the \"secret\" values the client hands out in some situations, for example in combat.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Lua-Fehler \"attempt to index local 'msg' (a secret string value)\": Picky überspringt jetzt die \"geheimen\" Werte, die der Client in manchen Situationen herausgibt, zum Beispiel im Kampf.",
        } },
    },
    { version = "1.2.4",
      en = { new = {}, changed = {}, fixed = {
          "The pick click area kept coming back over boxes that were already picked, so a right-click did nothing (\"Invalid target\") and the tooltip flickered. It now hides when its box is no longer locked.",
          "The box button no longer shows up over a closed window.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Die Knack-Klickfläche kam immer wieder über bereits geknackte Kisten zurück, ein Rechtsklick tat nichts (\"Ungültiges Ziel\") und der Tooltip flackerte. Sie verschwindet jetzt, wenn ihre Kiste nicht mehr verschlossen ist.",
          "Der Kisten-Button erscheint nicht mehr über einem geschlossenen Fenster.",
        } },
    },
    { version = "1.2.3",
      en = { new = {
          "Each guide stage shows its level range, for example \"Level 30-40\".",
        }, changed = {
          "The leveling guide follows the Warcraft Tavern WoW Forever route now: stages 1-110, 110-150, 150-200, 200-250 and 250-300.",
          "Burg Durnholde is the first spot for 150-200.",
        }, fixed = {
          "The guide no longer warns \"your level limits your skill\" when only the gear bonus reached the cap.",
        } },
      de = { new = {
          "Jede Stufe der Anleitung zeigt ihren Stufenbereich, zum Beispiel \"Stufe 30-40\".",
        }, changed = {
          "Die Leveling-Anleitung folgt jetzt der Route der Warcraft Tavern für WoW Forever: Stufen 1-110, 110-150, 150-200, 200-250 und 250-300.",
          "Burg Durnholde ist der erste Ort für 150-200.",
        }, fixed = {
          "Die Anleitung warnt nicht mehr \"dein Level begrenzt deinen Skill\", wenn nur der Ausrüstungsbonus das Limit erreicht hat.",
        } },
    },
    { version = "1.2.2",
      en = { new = {}, changed = {}, fixed = {
          "Blocked action reports in combat (PickyFrame:Hide, SetPassThroughButtons): the buttons that cast Pick Lock no longer sit inside the Picky window or on the bag buttons.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Meldungen über blockierte Aktionen im Kampf (PickyFrame:Hide, SetPassThroughButtons): Die Buttons, die Schlösser knacken, sitzen nicht mehr im Picky-Fenster oder auf den Taschen-Buttons.",
        } },
    },
    { version = "1.2.1",
      en = { new = {}, changed = {
          "A number right before \"lockbox\" or \"junkbox\" counts as the required skill, so \"LF rogue for 175 lockbox\" is recognised as skill 175.",
        }, fixed = {
          "The box button no longer causes a Lua error (IsEquippableItem) when it opens a box.",
        } },
      de = { new = {}, changed = {
          "Eine Zahl direkt vor \"lockbox\" oder \"junkbox\" zählt als nötiger Skill, so wird \"Suche Schurke für 175 Lockbox\" als Skill 175 erkannt.",
        }, fixed = {
          "Der Kisten-Button verursacht keinen Lua-Fehler (IsEquippableItem) mehr, wenn er eine Kiste öffnet.",
        } },
    },
    { version = "1.2.0",
      en = { new = {
          "A box button in the window header: one click does the next step on the next box in your bags. It shows the cooldown, a tooltip, and how many boxes you carry.",
          "The minimap button shows the number of boxes in your bags.",
        }, changed = {
          "The skill bar in the window header is gone, the statistics line moved up into its place.",
          "Less work in the background: Picky only listens to your own spell events, and the chat word lists are matched with patterns built once.",
        }, fixed = {} },
      de = { new = {
          "Ein Kisten-Button in der Kopfzeile des Fensters: Ein Klick macht den nächsten Schritt an der nächsten Kiste in deinen Taschen. Er zeigt die Abklingzeit, einen Tooltip und wie viele Kisten du dabeihast.",
          "Der Minimap-Button zeigt die Zahl der Kisten in deinen Taschen.",
        }, changed = {
          "Die Skill-Leiste in der Kopfzeile ist weg, die Statistikzeile ist an ihre Stelle gerückt.",
          "Weniger Arbeit im Hintergrund: Picky hört nur noch auf deine eigenen Zauber-Ereignisse, und die Chat-Wortlisten werden mit einmal gebauten Mustern geprüft.",
        }, fixed = {} },
    },
    { version = "1.1.3",
      en = { new = {}, changed = {}, fixed = {
          "The click area on a box now hides itself when combat starts. Before, it stayed on the bag button and Blizzard's bag code was blocked.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Die Klickfläche auf einer Kiste versteckt sich jetzt, wenn ein Kampf beginnt. Vorher blieb sie auf dem Taschen-Button und Blizzards Taschen-Code wurde blockiert.",
        } },
    },
    { version = "1.1.2",
      en = { new = {}, changed = {
          "Guide: the tips of the stages 100-150, 150-225 and 225-300 sit directly with the places they belong to. The tips block with the level note is shown first.",
        }, fixed = {} },
      de = { new = {}, changed = {
          "Anleitung: Die Tipps der Stufen 100-150, 150-225 und 225-300 stehen direkt bei den Orten, zu denen sie gehören. Der Tipp-Block mit dem Level-Hinweis steht zuerst.",
        }, fixed = {} },
    },
    { version = "1.1.1",
      en = { new = {
          "Guide: Lost Rigger Cove (Tanaris) and Tyr's Hand (Eastern Plaguelands) set a map pin too.",
        }, changed = {}, fixed = {
          "Buttons in the Test and Developer tabs fit their text, also for the longer German labels.",
        } },
      de = { new = {
          "Anleitung: Auch Lost Rigger Cove (Tanaris) und Tyr's Hand (Östliche Pestländer) setzen eine Kartenmarkierung.",
        }, changed = {}, fixed = {
          "Buttons im Test- und Entwickler-Tab passen sich dem Text an, auch bei den längeren deutschen Beschriftungen.",
        } },
    },
    { version = "1.1.0",
      en = { new = {
          "The guide page is rebuilt: each skill stage lists several places with zone, coordinates and a \"Map\" button that opens the world map and sets a pin. Horde and Alliance get their own places.",
          "The stage buttons show your progress in that stage. A new tab \"All boxes\" lists every box by required skill, boxes above your skill are greyed out.",
          "Tips are shown in a bronze frame with a sign for the kind: a warning, a tip or a note. A note tells you when your level holds your skill back.",
        }, changed = {
          "The skill bar in the window header shows what you can reach right now, the lower of your rank limit and your level limit.",
        }, fixed = {} },
      de = { new = {
          "Die Anleitung ist neu gebaut: Jede Skill-Stufe listet mehrere Orte mit Zone, Koordinaten und einem \"Karte\"-Button, der die Weltkarte öffnet und eine Markierung setzt. Horde und Allianz haben eigene Orte.",
          "Die Stufen-Buttons zeigen deinen Fortschritt in der Stufe. Ein neuer Reiter \"Alle Kisten\" listet jede Kiste nach nötigem Skill, Kisten über deinem Skill sind ausgegraut.",
          "Tipps stehen in einem Bronze-Rahmen mit einem Zeichen für die Art: Warnung, Tipp oder Hinweis. Ein Hinweis sagt dir, wenn dein Level deinen Skill bremst.",
        }, changed = {
          "Die Skill-Leiste in der Kopfzeile zeigt, was du jetzt erreichen kannst, den niedrigeren Wert aus Rang-Grenze und Level-Grenze.",
        }, fixed = {} },
    },
    { version = "1.0.22",
      en = { new = {
          "A request that a player splits into several short messages is recognised in any order, for example \"LF rogue\", \"for\", then the item link.",
        }, changed = {}, fixed = {
          "Running the self tests no longer taints game functions, which made Blizzard's own code (nameplates, unit frames) fail until the next /reload.",
        } },
      de = { new = {
          "Eine Anfrage, die ein Spieler in mehrere kurze Nachrichten aufteilt, wird in jeder Reihenfolge erkannt, zum Beispiel \"LF rogue\", \"for\", dann der Gegenstandslink.",
        }, changed = {}, fixed = {
          "Die Selbsttests verunreinigen keine Spielfunktionen mehr. Das hatte Blizzards eigenen Code (Namensplaketten, Einheitenfenster) bis zum nächsten /reload scheitern lassen.",
        } },
    },
    { version = "1.0.21",
      en = { new = {}, changed = {}, fixed = {
          "A customer who uses an offer word is no longer taken for an advertisement: \"can someone open my lockbox for free pls\" and \"any rogue available to open a lockbox?\" are requests again.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Ein Kunde, der ein Angebotswort benutzt, gilt nicht mehr als Werbung: \"Kann mir jemand umsonst meine Kisten öffnen?\" ist wieder eine Anfrage.",
        } },
    },
    { version = "1.0.20",
      en = { new = {}, changed = {}, fixed = {
          "Advertisements of other rogues that say they are looking for work (\"Rogue LFW Locking!\", \"for hire\") are no longer taken as requests, so Picky does not invite them.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Werbung anderer Schurken, die Arbeit suchen (\"Rogue LFW Locking!\", \"for hire\"), gilt nicht mehr als Anfrage, Picky lädt sie nicht mehr ein. \"umsonst\" zählt auch als Angebotswort.",
        } },
    },
    { version = "1.0.19",
      en = { new = {
          "Guild chat can be read: \"Guild\" is in the \"Listen in\" menu (on by default).",
          "\"Advertise in\" can include the guild: the Announce button then also posts into guild chat. It is never part of the default.",
        }, changed = {
          "The two menus only list what your character really has: the channels it joined, and the guild only when it is in one.",
        }, fixed = {} },
      de = { new = {
          "Der Gildenchat kann gelesen werden: \"Gilde\" steht im Menü \"Mithören in\" (standardmäßig an).",
          "\"Werben in\" kann die Gilde enthalten: Der Werbe-Button schreibt dann auch in den Gildenchat. Sie gehört nie zum Standard.",
        }, changed = {
          "Die beiden Menüs listen nur, was dein Charakter wirklich hat: die Kanäle, in denen er ist, und die Gilde nur, wenn er in einer ist.",
        }, fixed = {} },
    },
    { version = "1.0.18",
      en = { new = {
          "A rogue who has not learned Pick Lock yet shows \"Lockpicking: not learned yet\" with skill 0 instead of a guess from the level. An alt no longer inherits the skill of your main.",
          "A request that is split into two messages (\"LF rogue for\", then the item link a few seconds later) is taken as one request.",
        }, changed = {
          "Statistics, orders and the stored skill are shared by the whole account again. The per-character storage of the withdrawn 1.0.17 was taken back, existing entries are merged once.",
          "The wait before leaving the group after the last trade is 5 seconds by default (was 10). The only slash command is /picky now.",
        }, fixed = {} },
      de = { new = {
          "Ein Schurke, der Schloss knacken noch nicht gelernt hat, zeigt \"Schlossknacken: noch nicht gelernt\" mit Skill 0 statt einer Schätzung aus dem Level. Ein Zweitcharakter erbt den Skill des Hauptcharakters nicht mehr.",
          "Eine Anfrage, die in zwei Nachrichten aufgeteilt ist (\"LF rogue for\", wenige Sekunden später der Gegenstandslink), wird als eine Anfrage genommen.",
        }, changed = {
          "Statistik, Aufträge und gespeicherter Skill gelten wieder für den ganzen Account. Die Speicherung pro Charakter der zurückgezogenen Version 1.0.17 wurde zurückgenommen, vorhandene Einträge werden einmal zusammengeführt.",
          "Die Wartezeit vor dem Verlassen der Gruppe nach dem letzten Handel beträgt standardmäßig 5 Sekunden (vorher 10). Der einzige Slash-Befehl ist jetzt /picky.",
        }, fixed = {} },
    },
    { version = "1.0.16",
      en = { new = {
          "A \"Channels\" section in the settings: \"Listen in\" chooses which chats Picky reads for requests (whispers are always read), \"Advertise in\" chooses where the Announce button posts.",
        }, changed = {
          "By default Picky advertises in the normal trade channel, not in the local one. New installations start with automatic inviting off.",
        }, fixed = {
          "Advertisements of other rogues (\"Rogue 300 lockpicking, PM me\", \"free lockbox opening\") are no longer taken as requests, so Picky does not invite other rogues.",
        } },
      de = { new = {
          "Ein Abschnitt \"Kanäle\" in den Einstellungen: \"Mithören in\" legt fest, welche Chats Picky nach Anfragen liest (Flüstern wird immer gelesen), \"Werben in\" legt fest, wohin der Werbe-Button schreibt.",
        }, changed = {
          "Standardmäßig wirbt Picky im normalen Handelskanal, nicht im lokalen. Neue Installationen starten mit ausgeschaltetem automatischem Einladen.",
        }, fixed = {
          "Werbung anderer Schurken (\"Rogue 300 lockpicking, PM me\", \"free lockbox opening\") gilt nicht mehr als Anfrage, Picky lädt keine anderen Schurken mehr ein.",
        } },
    },
    { version = "1.0.15",
      en = { new = {}, changed = {}, fixed = {
          "The Battered Chest (only from pickpocketing) has no lockpicking requirement, so it is never refused for a too low skill.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Die Ramponierte Truhe (nur durch Taschendiebstahl) braucht keinen Skill, sie wird nie wegen zu niedrigem Skill abgelehnt.",
        } },
    },
    { version = "1.0.14",
      en = { new = {}, changed = {}, fixed = {
          "Box skill values corrected against the item tooltips in WoW Forever: Ornate Bronze Lockbox 1, Heavy Bronze Lockbox 25, Eternium Lockbox 225 and Reinforced Locked Chest 250.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Skill-Werte der Kisten anhand der Item-Tooltips in WoW Forever korrigiert: Verzierte Bronzekiste 1, Schwere Bronzekiste 25, Eterniumkiste 225 und Verstärkte verschlossene Truhe 250.",
        } },
    },
    { version = "1.0.13",
      en = { new = {}, changed = {}, fixed = {
          "The Thorium Lockbox needs lockpicking 225, not 250, so requests for it are no longer refused at skill 225 to 249.",
          "The word \"iron\" in chat only counts as a box hint when it stands alone, so \"ironforge\" no longer gives a skill estimate of 125.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Die Thoriumkiste braucht Schlossknacken 225, nicht 250. Anfragen dafür werden bei Skill 225 bis 249 nicht mehr abgelehnt.",
          "Das Wort \"iron\" im Chat zählt nur noch als Kistenhinweis, wenn es allein steht. \"Ironforge\" ergibt keine Skill-Schätzung von 125 mehr.",
        } },
    },
    { version = "1.0.12",
      en = { new = {}, changed = {}, fixed = {
          "At a vendor you can sell a locked box again: while a vendor, bank, mail, auction house or guild bank window is open, the click area no longer covers your boxes.",
          "An empty amount now shows \"0g\" instead of \"0k\".",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Beim Händler kannst du eine verschlossene Kiste wieder verkaufen: Solange ein Händler-, Bank-, Post-, Auktionshaus- oder Gildenbank-Fenster offen ist, liegt die Klickfläche nicht mehr auf den Kisten.",
          "Ein leerer Betrag zeigt jetzt \"0g\" statt \"0k\".",
        } },
    },
    { version = "1.0.11",
      en = { new = {}, changed = {}, fixed = {
          "A false request in public chat is gone: a message that only mentions boxes (for example someone sitting on them) was taken for a request. Without the word rogue, a public message now also needs an open or pick word.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Eine falsche Anfrage im öffentlichen Chat ist weg: Eine Nachricht wie \"suche ... sitze auf den Kisten\" wurde für eine Anfrage gehalten. Ohne das Wort Schurke braucht eine öffentliche Nachricht jetzt auch ein Öffnen- oder Knacken-Wort.",
        } },
    },
    { version = "1.0.10",
      en = { new = {}, changed = {}, fixed = {
          "On clients that only have the newer skill API, a fresh install did not find your lockpicking skill and fell back to the level estimate. Picky now reads the skill list through C_SkillInfo as well.",
          "The lockpicking bonus from equipment (for example gloves with +4) is also read through a hidden tooltip when the normal data is empty.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Bei Clients, die nur die neuere Skill-Schnittstelle haben, fand eine frische Installation deinen Schlossknacken-Skill nicht und schätzte ihn aus dem Level. Picky liest die Skill-Liste jetzt auch über C_SkillInfo.",
          "Der Schlossknacken-Bonus von der Ausrüstung (zum Beispiel Handschuhe mit +4) wird auch über einen versteckten Tooltip gelesen, wenn die normalen Daten leer sind.",
        } },
    },
    { version = "1.0.9",
      en = { new = {}, changed = {
          "The slash commands are trimmed to what players need: /lp (window), /lp duty and /lp stats.",
        }, fixed = {} },
      de = { new = {}, changed = {
          "Die Slash-Befehle sind auf das gekürzt, was Spieler brauchen: /lp (Fenster), /lp duty und /lp stats.",
        }, fixed = {} },
    },
    { version = "1.0.8",
      en = { new = {
          "Whispers that need a higher skill than yours get an automatic reply (never in public chat, once per request). The text is editable in the settings and can be switched off.",
          "If someone you invited never joins the group but trades with you anyway, the order counts as accepted.",
          "The request sound can be chosen in the settings (Whisper, Auction, Auction 2, Raid).",
        }, changed = {
          "The sparkle on locked boxes in the bags is gone.",
        }, fixed = {
          "The login message shows the real version (it was stuck on 1.0.0).",
        } },
      de = { new = {
          "Geflüsterte Anfragen, die mehr Skill brauchen als du hast, bekommen eine automatische Antwort (nie im öffentlichen Chat, einmal pro Anfrage). Der Text ist in den Einstellungen änderbar und lässt sich ausschalten.",
          "Wenn jemand, den du eingeladen hast, nie der Gruppe beitritt, aber trotzdem mit dir handelt, gilt der Auftrag als angenommen.",
          "Der Anfrage-Ton kann in den Einstellungen gewählt werden (Flüstern, Auktion, Auktion 2, Raid).",
        }, changed = {
          "Das Funkeln auf verschlossenen Kisten in den Taschen ist weg. Die deutsche Standard-Werbung beginnt jetzt mit \"Hi, biete ...\".",
        }, fixed = {
          "Die Login-Meldung zeigt die echte Version (sie hing auf 1.0.0).",
        } },
    },
    { version = "1.0.7",
      en = { new = {}, changed = {
          "Announcements are click-only now: Shift-click the minimap button, or use the Announce button or /picky ad. The game blocks addons from posting to a channel on a timer, so the automatic repeat was removed.",
        }, fixed = {} },
      de = { new = {}, changed = {
          "Die Werbung geht nur noch per Klick: Umschalt-Klick auf den Minimap-Button, der Werbe-Button oder /picky ad. Das Spiel blockiert Beiträge in einen Kanal per Zeitgeber, darum wurde die automatische Wiederholung entfernt.",
        }, fixed = {} },
    },
    { version = "1.0.6",
      en = { new = {}, changed = {
          "The \"Announcement due\" popup from 1.0.5 is removed. A blocked announcement now only shows a red chat line.",
        }, fixed = {} },
      de = { new = {}, changed = {
          "Das Fenster \"Werbung fällig\" aus 1.0.5 ist entfernt. Eine blockierte Werbung zeigt nur noch eine rote Chat-Zeile.",
        }, fixed = {} },
    },
    { version = "1.0.5",
      en = { new = {}, changed = {}, fixed = {
          "The automatic announcement was blocked by the game and silently never sent while Picky reported it as posted. Picky now detects the block, and a blocked manual announcement shows a red message in chat.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Die automatische Werbung wurde vom Spiel blockiert und nie gesendet, während Picky sie als gesendet meldete. Picky erkennt die Sperre jetzt, und eine blockierte manuelle Werbung zeigt eine rote Meldung im Chat.",
        } },
    },
    { version = "1.0.4",
      en = { new = {}, changed = {
          "No more sound, flash or popup for requests that need a higher skill than yours. They still appear in the list.",
        }, fixed = {} },
      de = { new = {}, changed = {
          "Kein Ton, Blinken oder Fenster mehr für Anfragen, die mehr Skill brauchen als du hast. Sie stehen weiter in der Liste.",
        }, fixed = {} },
    },
    { version = "1.0.3",
      en = { new = {
          "A \"Trade complete\" popup after every trade with a customer, with or without a tip: click to thank and leave the group. Picky also leaves the group automatically after every completed trade.",
          "A \"Box too high\" popup stays while the box is in the trade, a click tells the customer your skill is too low.",
          "Chat detection reads explicit skill numbers like \"lockpick 175\" or \"skill 225+\".",
        }, changed = {
          "Popups are smart now: only one at a time, each stays only while it is still relevant and can always be closed with the X. Test mode is shown in the window title on every tab.",
        }, fixed = {} },
      de = { new = {
          "Ein Fenster \"Handel abgeschlossen\" nach jedem Handel mit einem Kunden, mit oder ohne Trinkgeld: Ein Klick bedankt sich und verlässt die Gruppe. Picky verlässt die Gruppe auch automatisch nach jedem abgeschlossenen Handel.",
          "Ein Fenster \"Kiste zu schwer\" bleibt, solange die Kiste im Handel liegt, ein Klick sagt dem Kunden, dass dein Skill zu niedrig ist.",
          "Die Chat-Erkennung liest ausdrückliche Skill-Zahlen wie \"lockpick 175\" oder \"skill 225+\".",
        }, changed = {
          "Fenster sind jetzt schlau: immer nur eins, jedes bleibt nur, solange es noch gilt, und lässt sich immer mit dem X schließen. Der Testmodus steht auf jedem Reiter im Fenstertitel.",
        }, fixed = {} },
    },
    { version = "1.0.2",
      en = { new = {}, changed = {}, fixed = {
          "Picky is listed for WoW Forever only now, no longer as Classic.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Picky ist jetzt nur noch für WoW Forever eingetragen, nicht mehr als Classic.",
        } },
    },
    { version = "1.0.1",
      en = { new = {}, changed = {}, fixed = {
          "Leveling guide: Angor Fortress is in the Badlands.",
        } },
      de = { new = {}, changed = {}, fixed = {
          "Die deutsche Leveling-Anleitung: Die Festung Angor liegt im Ödland.",
        } },
    },
    { version = "1.0.0",
      en = { new = {
          "Right-click lockpicking on locked boxes in your bags and in the trade window.",
          "Duty mode: detects lockpicking requests in chat (English and German), invites automatically, greets, thanks for tips and leaves the group. It also accepts invites from customers.",
          "Trade-chat announcements with channel selection and placeholders, an order history with boxes, tips and time spent, a warning when a box needs more skill than you have, and a leveling guide in English and German.",
        }, changed = {}, fixed = {} },
      de = { new = {
          "Schloss knacken per Rechtsklick auf verschlossene Kisten in deinen Taschen und im Handelsfenster.",
          "Dienst-Modus: erkennt Anfragen zum Schlossknacken im Chat (Englisch und Deutsch), lädt automatisch ein, begrüßt, bedankt sich für Trinkgeld und verlässt die Gruppe. Er nimmt auch Einladungen von Kunden an.",
          "Werbung im Handelschat mit Kanalauswahl und Platzhaltern, eine Auftragsliste mit Kisten, Trinkgeld und Zeitaufwand, eine Warnung, wenn eine Kiste mehr Skill braucht als du hast, und eine Leveling-Anleitung auf Englisch und Deutsch.",
        }, changed = {}, fixed = {} },
    },
}

-- "1.5.0" -> 1005000 (to compare versions); nil when it is no version
function LP.VersionNumber(v)
    local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.?(%d*)")
    if not a then return nil end
    return tonumber(a) * 1000000 + tonumber(b) * 1000 + (tonumber(c) or 0)
end

-- The entry for a version (nil when there is none), and its lines in the language of the game
function LP.NewsEntry(version)
    for _, e in ipairs(LP.NEWS) do
        if e.version == version then return e end
    end
end
-- The lists of an entry in the language of the game: { new = {...}, changed = {...}, fixed = {...} }
function LP.NewsLines(entry)
    if not entry then return {} end
    return (LP.isGerman and entry.de) or entry.en or {}
end

-- The entries newer than the version that was seen last (nil = never seen one: all of them), newest first. Whoever skips versions
-- sees the changes of every version in between.
function LP.NewsSince(seen)
    local from = LP.VersionNumber(seen)
    local list = {}
    for _, e in ipairs(LP.NEWS) do
        if not from or LP.VersionNumber(e.version) > from then list[#list + 1] = e end
    end
    return list
end

-- What to show for this version: its entry; in a build that is newer than the last released version (the entry was written before the
-- version number was raised) the newest entry
function LP.NewsEntryToShow(version)
    local e = LP.NewsEntry(version)
    if e then return e end
    local newest = LP.NEWS[1]
    local v, nv = LP.VersionNumber(version), newest and LP.VersionNumber(newest.version)
    if newest and nv and (not v or nv > v) then return newest end
end
