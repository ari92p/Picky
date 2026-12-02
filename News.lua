-- Picky / News.lua : what is new, for the players (the window "What's new" shows it once after an update, and from the settings).
-- Newest version first. Short and written for players; the long list for developers is CHANGELOG.md.
-- When a version is released: add its entry here (a test fails when the version of Picky.toc is newer than the newest entry).
local ADDON, LP = ...

-- Per version, per language: three lists, "new", "changed", "fixed"; every point is { short title, ONE short sentence }.
-- Few points, so that it is read.
LP.NEWS = {
    { version = "1.5.0",
      en = {
        new = {
          { "Several customers", "They can be in the group at once, the first one is served first." },
          { "Greeting for everyone", "Everyone who joins the group gets it." },
          { "Thank-you without tip", "Its own text, sent right after the trade." },
          { "Yell", "A new place to advertise." },
          { "Reset", "Buttons for the settings and the statistics." },
        },
        changed = {
          { "Box button", "It only picks. Opening is a setting." },
          { "Leaving the group", "Only if you switch it on and nobody else is in it." },
        },
        fixed = {
          { "Whole names", "Invites and whispers work without \"player not online\"." },
          { "Off duty", "Gold from a trade is no tip any more." },
          { "Trade pop-up", "It no longer takes you out of a group with others." },
        },
      },
      de = {
        new = {
          { "Mehrere Kunden", "Sie können gleichzeitig in der Gruppe sein, der erste wird zuerst bedient." },
          { "Begrüßung für alle", "Jeder, der der Gruppe beitritt, bekommt sie." },
          { "Danke ohne Trinkgeld", "Eigener Text, gleich nach dem Handel gesendet." },
          { "Schreien", "Ein neuer Ort für die Werbung." },
          { "Zurücksetzen", "Knöpfe für die Einstellungen und die Statistik." },
        },
        changed = {
          { "Kisten-Knopf", "Er knackt nur noch. Öffnen ist eine Einstellung." },
          { "Gruppe verlassen", "Nur wenn du es einschaltest und sonst niemand drin ist." },
        },
        fixed = {
          { "Ganze Namen", "Einladen und Flüstern ohne \"Spieler nicht online\"." },
          { "Außer Dienst", "Gold aus einem Handel ist kein Trinkgeld mehr." },
          { "Handel-Pop-up", "Es nimmt dich nicht mehr aus einer Gruppe mit anderen." },
        },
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
-- The lists of an entry in the language of the game: { new = {...}, changed = {...}, fixed = {...} }
function LP.NewsLines(entry)
    if not entry then return {} end
    return (LP.isGerman and entry.de) or entry.en or {}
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
