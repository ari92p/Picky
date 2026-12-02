-- Picky / News.lua : what is new, for the players (the window "What's new" shows it once after an update, and from the settings).
-- Newest version first. Short and written for players; the long list for developers is CHANGELOG.md.
-- When a version is released: add its entry here (a test fails when the version of Picky.toc is newer than the newest entry).
local ADDON, LP = ...

LP.NEWS = {
    { version = "1.5.0",
      en = {
        "Several customers can be in the group at once. The first one is served first, the others wait in the group.",
        "Everyone who joins the group gets the greeting, not only the players Picky invited.",
        "The box button in the window only picks the boxes in your bags now. A new setting lets it open them too.",
        "The thank-you comes a few seconds after the trade. New text for a trade without a tip (Settings > Messages).",
        "Invites and whispers use the whole name of a player. Before, the short name could fail (\"player not online\").",
        "Off duty, gold from a trade is no tip any more: no pop-up, no thank-you, not counted.",
        "Picky leaves the group by itself only when you switch it on, and only when nobody else is in the group. The trade pop-up never takes you out of a group with others.",
        "New: yell as a place to advertise. New: buttons to reset the settings and the statistics (Settings, at the end).",
        "The Test tab plays a whole visit with several customers, with the whole names of the players.",
      },
      de = {
        "Mehrere Kunden können gleichzeitig in der Gruppe sein. Der erste wird zuerst bedient, die anderen warten in der Gruppe.",
        "Jeder, der der Gruppe beitritt, bekommt die Begrüßung, nicht nur die Spieler, die Picky eingeladen hat.",
        "Der Kisten-Knopf im Fenster knackt jetzt nur noch die Kisten in deinen Taschen. Eine neue Einstellung lässt ihn sie auch öffnen.",
        "Das Danke kommt ein paar Sekunden nach dem Handel. Neuer Text für einen Handel ohne Trinkgeld (Einstellungen > Nachrichten).",
        "Einladungen und Flüstern nutzen den ganzen Namen eines Spielers. Vorher konnte der kurze Name scheitern (\"Spieler nicht online\").",
        "Außer Dienst ist Gold aus einem Handel kein Trinkgeld mehr: kein Pop-up, kein Danke, keine Zählung.",
        "Picky verlässt die Gruppe nur noch von selbst, wenn du es einschaltest, und nur wenn sonst niemand in der Gruppe ist. Das Pop-up nach dem Handel nimmt dich nie aus einer Gruppe mit anderen.",
        "Neu: Schreien als Ort für die Werbung. Neu: Knöpfe zum Zurücksetzen der Einstellungen und der Statistik (Einstellungen, ganz unten).",
        "Der Test-Tab spielt einen ganzen Besuch mit mehreren Kunden durch, mit den ganzen Namen der Spieler.",
      },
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
function LP.NewsLines(entry)
    if not entry then return {} end
    return (LP.isGerman and entry.de) or entry.en or {}
end
