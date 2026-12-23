# Changelog

## 1.6.1
- Added: an arrow right of "Announce" opens a list of all targets; a click posts only there. Each target has its own 60-second pause, shown as a countdown.
- Added: the notification popup can be dragged; its position is saved and reset by "Reset settings".

## 1.6.0
- Added: chat detection in Spanish, French and Russian (words for rogue, box, request, ignore and advertisement, offers, place phrases like "voleur à <city>", skill words). The Russian words are found inside other words (no word boundaries for Cyrillic).
- Added: chat languages. Each built-in word belongs to a language; by default English and the language of Picky's texts are on. The button "Chat languages" in the chat filter window (with "Apply") chooses them, at least one stays on. The window lists the words of every language that is on, words of a language that is neither English nor the client's carry a tag like [fr]. "Reset settings" goes back to the default, the problem report names the languages.
- Added: the texts of Picky in Spanish, French and Russian (LocaleES.lua, LocaleFR.lua, LocaleRU.lua). The button "Addon language" at the top of the settings chooses Auto or a language (each named in its own language, a change reloads the UI). Place and item names in the guide stay English.
- Changed: no middle dot in texts (the Russian font has no such glyph).
- Tools: check_all.sh runs the tests with a German, Spanish, French and Russian client; mutations for every language list; check_changelog.py.

## 1.5.7
- Added: a "Report a problem" button in the settings (section Troubleshooting) that opens the report, like `/picky report` (also `bug`, `debug`, `log`): one copyable text with version, client, settings (own texts only as "default" or "own text"), loaded addons, state, the last orders, the history and the black box. Names become P1, P2 ..., your own name ME.
- Added: the black box: Picky always keeps the last 400 log lines (also with test mode and live log off), plus chat near misses and blocked actions. The last 150 survive a /reload or logout.
- Fixed: the macro of the trade slot click area used `/run ClickTargetTradeButton(7)`; it is now `/click TradeRecipientItem7ItemButton`.
- Changed: from this version on the changelog window has English texts only (also on a German client).
- Tools: tests for the report, the black box and the macro; the test runner knows an addon list.

## 1.5.6
- Changed: own words need only 2 letters (before: 3), for city names like UC and TB. A word of two letters is only found as a whole word, never at the start of a longer one ("tbc", "ucky").
- Fixed: in the Words window the sentence test did not update when an own word was removed or a built-in word switched off.

## 1.5.5
- Fixed: when you are invited into someone else's group, the greeting is no longer whispered to everyone in it. It only goes out in your own group (you are the leader); in a group you were invited into nobody is greeted except the one who invited you.
- Fixed: a box picked for a group member who is not your customer is no longer counted for your customer, does not mark him as served, and does not make Picky leave the group. He no longer gets a thank-you without a tip for it.
- Fixed: the "Trade complete" pop-up closes when the customer opens the next trade.
- Fixed: a public chat message with "rogue" and a box word but nothing that asks (LF, need, a question mark ...) or says open is no longer taken for a request, so advertisements in other languages do not count.
- Changed: German texts say "Button" instead of "Knopf".
- Fixed: the self tests overwrote your own thank-you texts with the defaults at the end of a run. They restore them now.
- Tools: the test runner answers like a guest in a group by default (tests that need the leader say so).

## 1.5.4
- Changed: clearer German text for the setting "Box button also opens picked boxes".
- Fixed: a customer who is in the group made a second order when he wrote more than 3 minutes after the first one; a customer in the group is never a new order now.
- Fixed: after a /reload the greeting whisper was sent again to everyone in the group (they count as greeted now).

## 1.5.3
- Fixed: a question like "rogue in <city> who can open my box [Strong Iron Lockbox]?" was taken for an advertisement because of the place phrase ("rogue in "). A question mark after that phrase now says somebody asks; a question mark before it (an ad that ends with a question) is still an ad.
- Changed: the thank-you after a trade can be set: "Thank-you after N seconds" under "Thank-you message after a trade" (5 by default, at least 5). A hint above it says that leaving the group or a click on the pop-up thanks right away. Raise it for customers with a second box: a thank-you right after the first box sounded like a goodbye. A new trade of his still starts the wait again.
- Changed: the default text for a trade without a tip no longer ends with a "have a nice day" wish (it sounded like a goodbye): it is "Enjoy the contents! :)" now. A saved text that is still exactly the old default becomes the new one.
- Tools: the taint check also forbids listening to the events at which the game rebuilds its action bars (stealth, forms, bar pages), new hooks, and calls on Blizzard's frames; the rules test themselves.

## 1.5.1
- Changed: Picky no longer sleeps while you are stealthed, only in a fight. It does not touch Blizzard's UI any more (`/picky taint` shows nothing), so the reason for the stealth sleep is gone. Chat requests and the box count now work in stealth.
- Fixed: the box count (and the box button) could stay stale after a fight or a zone change: a recount whose timer got lost blocked all later ones until a reload. A waiting recount now counts for 3 seconds at most.
- Fixed: the self tests no longer leave lines in the Test tab log.
- Developer tab: the sound buttons and the test switches no longer overlap.

## 1.5.0
- New: **several customers can be in the group at once.** The first one who joins is served first, the others wait in the group. They are greeted, a box and a tip go to the order of the player who trades with you, and when the first customer leaves the next one takes his place.
- New: everyone who joins the group gets the greeting (duty mode and the greeting must be on), not only the customer of an order. Nobody is greeted twice.
- New: a thank-you text for a trade WITHOUT a tip (Settings > Messages, "Thanks (no tip)", default "Enjoy the contents! Have a nice day :)"). A customer for whom a box was picked and who gave no tip gets it once; an empty text sends nothing. Everyone who has the thank-you messages switched on gets it after the update: empty the text to switch it off.
- New: "Yell" in the "Advertise in" menu (off by default).
- New: the **Changelog** window with the changes of the update. It opens once, the first time you open the Picky window after an update (not at login, not in a fight), with a tick box "Never show this again", and any time with the button "Changelog" in the Settings (right of "Duty").
- New: two buttons in their own section "Reset" at the end of the settings: "Reset settings" (only the settings that the Settings window shows; duty on/off, statistics, orders, your own chat words, the ignore list and the positions of the window and of the minimap button stay) and "Reset statistics". Each asks first: a second click within 4 seconds does it.
- Changed: the box button in the window only picks the boxes in your bags now, it no longer opens (loots) them. Reason: people trade you boxes to pick and want them back closed. The old behavior is a setting: "Box button also opens picked boxes" (off by default).
- Changed: Picky no longer leaves the group by itself unless you switch on "Leave the group automatically" (off by default for new installations; a saved value stays). With it on, it leaves only when nobody but the customer is in the group; with several people in it, it stays and only thanks. The waiting time is indented below it. The setting "Leave without activity after N seconds" is gone.
- Changed: the "Trade complete" pop-up no longer takes you out of the group when others are in it. A click then only thanks the customer ("Click: thank" or "Click: close"). Alone with the customer, a click still thanks and leaves.
- Changed: the thank-you comes a few seconds after the trade (at least 5), also when Picky does not leave the group, and goes to every customer who tipped. Before it waited until the customer left, which could be too late.
- Changed: "Invite one customer, the others wait" is the last setting of the section Duty and off by default (a saved value stays). With it on there is never more than one customer: a click on "invite" while a customer is in the group, or while an invited player is awaited, only says so.
- Changed: a player you invited has 20 seconds to join (it was 60); then the next request is invited.
- Changed: the default greeting is shorter: "Hello! Please open a trade and put the box in the bottom slot. Tips are welcome :)". A saved greeting that is still exactly the old default becomes the new one; a changed text stays.
- Changed: the announcement placeholder is now `{zone}` (it was `{city}` before 1.4.0 and `{area}` in 1.4.0 and 1.4.1). Saved texts with the old names are changed once at load; a typed `{city}` or `{area}` still works.
- Fixed: invites and whispers (the invite, the thank-you for a tip, the greeting of other players) now use the WHOLE name of a player, with both parts. Picky used the short form before, and the game then said the player was not online.
- Fixed: off duty, gold from a trade (a sale, a transmute ...) no longer brings a tip pop-up, a thank-you whisper or a count in the statistics.
- Fixed: the self tests no longer write their log lines into the chat when "Also print to chat" is on, and a timer started by a self test no longer fires after the run (it could send a real whisper).
- Test tab: it plays a whole visit with several customers. Numbered steps (1. request, 2. customers, 3. trade), the players have whole names (`Testplayer1-Moon`), "Customer joins" takes the next request as often as you like, the target button picks who "Tip", "No tip" and "Customer leaves" act on, "Reset" starts again. The right-click test area is gone.
- Tests: 552 tests and 587 mutations.

## 1.4.1
- Changed: the Chat filter's Export now holds ALL built-in words of the group (every language, also the switched-off ones) followed by your own words, so you can translate the whole list into your language and import it. The import ignores lines that start with # (the export begins with some) and skips the built-in words, so only the new ones are added. For the "Boxes" group the export holds the material rows ("word skill").
- Tests: 508 tests and 424 mutations.

## 1.4.0
- New: the **Chat filter** window (Settings > Chat filter..., or `/picky filter`). It shows every word the chat detection looks for, in seven groups (rogue words, box words, open words, request words, ignore: groups, ignore: ads, boxes). The window lists the English words and those of your client language; the detection always uses all built-in words. You can add your own words, switch built-in words off and on again, reset a group, and export or import the own words of a group as plain text (one per line). So a Russian, French or Spanish client can use Picky too. Only the difference to the built-in words is saved (account wide), so new built-in words from an update still arrive.
- New: "Try a sentence" in that window: type a chat message and see whether Picky takes it for a request, which words made each signal (box, rogue, open, request, ignore, ad) and, if not, why. It says so when a sentence is only a request as a whisper.
- Own words are found at the start of a word, in any language: "lock" is found in "locks", but not in "clock" or "unlocked". Built-in words are unchanged.
- Changed: a whispered message follows the same exclusions as public chat. An offer of another rogue ("rogue here, I open all boxes for tips", "PM me for lockboxes"), a group search (LFM) and a sale (WTS) are no requests when whispered either. A whisper still needs only one box word to count, because you were addressed directly.
- Fixed: capital letters outside A-Z were not lowercased (the game's own lower() only knows ASCII), so a request that starts with a capital letter like an umlaut was not taken for a request. Umlauts, accents and Greek and Cyrillic letters are now handled.
- Changed: the announcement placeholder `{city}` is now `{area}`, because it always was the place you are in right now (a city, but also a zone). Saved texts are changed once at load; a typed `{city}` still works.
- Changed: the guide hint "Your level limits your skill ..." shows only on the stage where your skill is.
- Changed: the requests of the simulation (Test tab) are no longer listed under Open or Done.
- Taint (the reports "ADDON_ACTION_BLOCKED ... ActionButton:SetAttribute()" at the start of a fight, also on the gamepad bars): Picky no longer puts a function into the game's tooltip handling (`TooltipDataProcessor.AddTooltipPostCall`), which ran inside the game's code for every item tooltip, also those of the action bars. The click area on locked boxes is now made by Picky's own frame, which looks at what is under the mouse ten times a second. Picky no longer hides the game's own tooltip and no longer runs the game's `UpdateTooltip` or `OnEnter` of a button: an action bar button (`MultiBarRightButton12`) was found tainted that way, because a bag slot is sometimes only guessed. `/picky taint` now lists no game value under Picky's name. The cause could not be reproduced in a fight, so please report it if "blocked" messages still come.
- When the game reports a blocked Picky action, the report after the fight now also names the values that Picky tainted (the same scan as `/picky taint`, made automatically), so nobody has to type anything. `/picky block` shows it again.
- Self tests: the result is ONE chat message (including the live checks), the window stays open, and the tests also run with a German client.
- Tests: 508 tests and 418 mutations.
- Thanks to desk from Discord for the reports and the help.

## 1.3.4
- Picky now also sleeps while you are stealthed, not only in a fight (the game rebuilds its action bars when you stealth or vanish, which is exactly when blocked action bars were reported). It wakes up when the stealth ends. In stealth the window stays as it is, in a fight it closes. While stealthed Picky does not see chat requests or count boxes; it catches up afterwards.
- Picky shows its tooltips in its own tooltip instead of the game's. Before, Picky had created lines 3-9 of the game's tooltip text (GameTooltipTextLeft3 ... Right9), which the game reads for every tooltip. `/picky taint` listed them; now it does not.
- Picky no longer writes the key binding names (BINDING_NAME_PICKY_TOGGLE and so on) that the game's key binding settings read. The keys still work; in the key binding list they show as PICKY_TOGGLE and PICKY_AD.
- New: `/picky taint` lists the game values that Picky has tainted (the game itself tells who wrote a value), `/picky guard` shows the combat guard and whether Picky is asleep or stealthed, `/picky block` shows the last blocked Picky action with the last events Picky had seen, and `/picky copy` shows the last of these in a box whose text can be copied (the chat cannot be copied). The commands show their text in that box out of combat.
- When the game reports a blocked action for Picky, Picky remembers the last 20 events (names and times only) and prints them after the fight, so that a report says what Picky had been doing.
- The click area, box button and test slots are hidden by a small secure state driver when a fight starts (it only hides; it does not show anything again). An earlier version compared the driver state with the text "1" although the game hands it over as the number 1, so it never hid anything; now the states are words.
- Tests: 465 tests and 273 mutations.

## 1.3.3
- Picky sleeps while you fight. When a fight starts it switches all its events off, its timers wait, and nothing of Picky is left to see or click: the window and a showing toast close, the click area on boxes in your bags and the box button are hidden, and the minimap tooltip goes. The window opens again after the fight if it was open. `/picky`, the minimap button, "on duty" and the announcement do nothing in combat (a short hint says why). Chat requests that arrive during a fight are not seen.
- After the fight Picky wakes up, registers everything again and reads equipment, skill, group and bags once.
- The click area is hidden at the start of a fight by a small secure state driver (addon code cannot hide a secure button in combat). It only hides, it never shows anything again by itself. `/picky guard` shows whether it works.
- A reload or login in the middle of a fight no longer loses the login events.
- Chat detection: advertisements of other rogues are no longer taken for requests ("services are now available ... tips accepted", "can open all lockboxes", "tip whatever you want or nothing at all"), and requests that were taken for advertisements are found (a rogue in a city who can open something, asked as a question). Words like "can" or "any" no longer decide on their own: offer phrases only count when nobody is really asking. A question mark only cancels the offer "can open ...".
- Removed: the combat probe of the Developer tab (it cannot run while Picky sleeps). The two hidden tooltips used for scanning no longer share one name.
- Tests: 453 tests and 247 mutations, among them one for each rule above.
- Thanks to desk from Discord for the help.

## 1.3.2
- Chat detection, advertisements of other rogues are no longer taken for requests: "services are now available ... tips accepted", "can open all lockboxes", "can open ..." as a statement, "tip whatever you want or nothing at all". A word like "can" or "any" no longer cancels such an advertisement.
- Chat detection, requests that were taken for advertisements: a question mark counts as "somebody asks", and so do "for me" and "my" phrases ("rogue here who can open my ...").
- A question or "rogue that can open boxes" stays a request.
- Tests and mutations for every real chat line above.

## 1.3.1
- Safer in combat: Picky's buttons that cast Pick Lock (the right-click area on boxes in your bags, the box button) no longer run any Picky code inside their click. Reports of blocked action bars in combat ("ADDON_ACTION_BLOCKED ... MultiBarBottomRight", "ADDON_ACTION_FORBIDDEN CastSpellByName()") pointed there. The cause is not proven yet, so please report it if you still see one (with your Picky version and your other addons).
- Which box is being picked is now noticed when the cast starts, from the Picky button under your mouse. Nothing is remembered in combat.
- Removed again for now: the guard against clicking twice while a pick runs (it needed code inside the click). A second quick click can cancel the running pick again.
- The box button moves to the next box when the cast or the bags change, not right at the click.
- Tests: the global check ignores tooltip lines that the game creates by itself (false alarm in the game); new tests and mutations for the new pick start handling.

## 1.3.0
- Back: the box button in the Picky window. It picks or opens the next box with one click, with cooldown swipe, tooltip and box count.
- Safer in combat: Picky no longer does anything with the mouse in combat that could disturb Blizzard's UI. No mouse-focus queries, no tooltip building or refreshing and no click hooks while you fight. Bag slots keep working as they do without the addon.
- Fixed: the box button no longer compares "secret" cast times or cooldowns (they can appear in combat and caused Lua errors).
- Fixed: spam clicking the pick button (box button, right-click on a box, test slots) no longer cancels the running Pick Lock a few milliseconds before it finishes. A click while a cast is running is ignored.
- Developer tab: combat probe and test switches to find blocked actions.
- Tests: many new self tests and mutations for all of the above.

## 1.2.9
- Fixed: a box that can be picked could not be moved in your bags (picked up or dragged), because the click area over it swallowed every mouse button. Now only the right button belongs to the click area; left click and drag go through to the bag button. (Shift still hides the area.)
- Tests: two self tests no longer fail in the game when you have right-clicked a box before (they overwrote LP.lastPickTarget and did not put it back).

## 1.2.8
- Back: the right-click pick on locked boxes in your bags (it was taken out in 1.2.7 by mistake; only the box button in the window header was meant to go).
- The box button in the header stays removed.

## 1.2.7
- Removed: the right-click click area on boxes in your bags. It is a secure frame over Blizzard's bag buttons plus a hook on every item tooltip, and in combat Blizzard's action bars were blocked ("ADDON_ACTION_BLOCKED ... MultiBarBottomRightButton:SetAttribute()"). 
- Removed: the box button in the window header (next to the Duty button). Picky no longer puts any button over or next to your bags. The box count on the minimap button stays.
- The click area on the trade slot (customer's box) stays.
- Tests and mutations adjusted.

## 1.2.6
- Fixed: Lua error "attempt to index local 'msg' (a secret string value, while execution tainted by 'Picky')" on CHAT_MSG_SKILL. In some situations (for example in combat) the client hands out chat texts and spell data as "secret" values that tainted code cannot read. Picky now skips secret values everywhere it reads event data: skill messages, chat requests (text, sender and channel), trade info texts, game error texts and cast events.
- Tests: new self tests and mutations for every one of these places.

## 1.2.5
- Self tests that only passed outside the game now pass in the game too (tooltip hint test, placeholder size, tooltip globals). The "Right-click to pick" hint is decided by one small function that the tests check directly.
- No change in behaviour compared to 1.2.4.

## 1.2.4
- Emergency fix: since 1.2.2 the pick click area on a bag box kept coming back over boxes that were already picked, so a right-click did nothing ("Invalid target") and the box could not be opened or looted; the tooltip flickered and still said "Right-click to pick". Cause: a secure state driver showed the click area (and the box button) again by itself about once a second. The state drivers are gone.
- The click area now checks itself a few times a second and hides when its box is no longer locked, the bag closed, or the slot is empty. The hint "Right-click to pick" only appears on a box that is still locked.
- The box button no longer shows up over a closed window; in combat it is made invisible instead of hidden.
- Reading "175 lockbox" in chat as skill 175 stays as in 1.2.1.
- Tests: many new self tests for the click area and the floating buttons, new mutations, a static check (no state drivers, secure frames only on UIParent) and live checks that run after "Run self tests".

## 1.2.3
- Leveling guide reordered to follow the Warcraft Tavern WoW Forever route: stages 1-110, 110-150, 150-200, 200-250, 250-300. Stage 1 now ends with the Waterlogged Footlockers (Lake Everstill / Zoram Strand). 150-200 starts at Sar'theris Strand (underwater, no climb to Angor needed at level 30-35), then the Temple of Atal'Hakkar and Angor Fortress. Azshara and Tanaris were added as alternatives for 200-250, Blackrock Depths is a tip for 250-265, Tyr's Hand from 265.
- Burg Durnholde (upper Battered Footlockers) is now the first spot for 150-200: very easy and still gives a point per box after 150.
- Each guide stage shows its level range (for example "Level 30-40").
- Fixed: the guide warned "your level limits your skill" when only the gear bonus reached the cap. The level limit counts the base skill.

## 1.2.2
- Fixed: "ADDON_ACTION_BLOCKED ... PickyFrame:Hide()" and "SetPassThroughButtons" in combat. The protected buttons (box button, test slots) were children of the Picky window and made the whole window protected, so Blizzard's own code was blocked in combat. They now live outside the window and float over an invisible placeholder; the box button is hidden in combat.
- The right-click pick area on a bag item no longer hangs on the bag button either (same cause).

## 1.2.1
- Fixed: the box button no longer causes the Lua error "bad argument #1 to '?' (Usage: local result = C_Item.IsEquippableItem(itemInfo))" when it opens a box. It now uses a /use macro for that step.
- A number right before "lockbox" or "junkbox" now counts as the required skill, so "LF rogue for 175 lockbox" is recognised as skill 175 (before, such a request had no known skill and ended up as "Manual" even if it was too high for you).

## 1.2.0
- New box button in the window header: one click does the next step on the next box in your bags. It picks a locked box, or opens one that is already picked (open boxes first, then the highest skill you can pick). The yellow ring shows there is something to do, the number is how many boxes you carry, and the swipe shows the cast and the global cooldown. It only changes outside combat.
- The tooltip of the box button updates after every step and tells how many boxes are left to pick and to open.
- The minimap button shows the number of boxes in your bags (inside, bottom right).
- The skill bar in the window header is gone (it only repeated the numbers of the line above); the stats line moved up into its place.
- Less work in the background: Picky only listens to your own spell events (before, the box button also woke up for every unit the client reports), the cooldown swipe refreshes once per burst, the box list no longer refreshes on every item pickup, and the chat word lists are matched with patterns built once.
- Developer tab: "Announce from timer" now reports a blocked post correctly.

## 1.1.3
- Fixed: the click area on a box now hides itself when combat starts (secure state driver). Before, it stayed on the bag button in combat and Blizzard's bag code was blocked with "ADDON_ACTION_BLOCKED ... SetPassThroughButtons".
- Developer tab: the separate "Copy all" button is gone. "Copy" now copies both logs (Test tab and developer output) in one list, sorted by time.

## 1.1.2
- Guide: the tips of the stages 100-150, 150-225 and 225-300 now sit directly with the places they belong to (Water Breathing, crowded spots, pickpocketing, elites at Tyr's Hand).
- Guide: the tips block (level note and general tips) is shown first, above the places, without a heading.

## 1.1.1
- Guide: Lost Rigger Cove (Tanaris) and Tyr's Hand (Eastern Plaguelands) now set a map pin too. The pin marks the place, not the exact box.
- Buttons in the Test and Developer tabs fit their text, also for the longer German labels.
- Self tests: they no longer close the Picky window or switch its tab, they print nothing to the chat while they run (no more "Tip from ..." lines), and the guide test is lighter.

## 1.1.0
- The guide page is rebuilt. Each skill stage lists several places with zone, coordinates and a "Map" button that opens the world map and sets a pin (TomTom if you have it, otherwise the game's own pin). Horde and Alliance get their own places: the guide shows the ones for your faction.
- The stage buttons double as a route: a thin line under each shows your progress in that stage (gold = in progress, green = done).
- Box icons are the game's own icons with a tooltip, boxes above your skill are greyed out. The new tab "All boxes" lists every box by required skill.
- Tips are shown in a bronze frame below the places, with a sign for the kind (red "!" warning, green "+" tip, blue "i" note). A note tells you when your level holds your skill back (skill cannot exceed 5 x level).
- The skill bar in the window header now shows what you can reach right now (the lower of your rank limit and your level limit, 5 x level), e.g. "165 / 165", with the gear bonus in green.
- Texts of the guide reworded in English and German.
- Map coordinates are taken from other guides and still need checking in the game.

## 1.0.22
- A request that a player splits into several short messages is now recognised, in any order: "LF rogue", "for", then the item link; or the link first and "LF rogue" after it; or "LF", "chest", "open it". Picky remembers the last few messages of each player for 5 seconds and checks them together, with the same rules as a single message (advertisements and sales words still block it, and a general question plus a box link is no request).
- Fixed: running the self tests (Developer tab) no longer replaces game functions. Doing so tainted them and made Blizzard's own code (nameplates, unit frames) fail with errors like "execution tainted by 'Picky'" until the next /reload. Normal use of Picky was not affected.
- More self tests for these cases, and tests for the tests (deliberately built-in mistakes that the tests must catch, a check that no test touches a game function, and a check that the tests leave no data behind).

## 1.0.21
- A customer who uses an offer word is no longer taken for an advertisement: "can someone open my boxes for free?", "can someone open my lockbox for free pls" and "any rogue available to open a lockbox?" are requests again. Words like "free", "available" and "service" only mark an advertisement when nobody is being asked.
- More self tests for these messages.

## 1.0.20
- Advertisements of other rogues that say they are looking for work ("Rogue LFW Locking!", "looking for work", "for hire") are no longer taken as requests, so Picky does not invite them. "umsonst" (German for "for free") counts as an offer word too, like "free", "gratis" and "kostenlos".
- More self tests for these messages.

## 1.0.19
- Guild chat can be read: "Guild" is in the "Listen in" menu (on by default, like every other source).
- "Advertise in" can include the guild: the Announce button then also posts into guild chat. It is never part of the default.
- The two menus only list what your character really has: the channels it joined, and the guild only when it is in a guild.
- More self tests (guild chat, the menus, announcing in the guild).

## 1.0.18
- Statistics, orders and the stored skill are shared by the whole account again, as before 1.0.16. The per-character storage of the withdrawn 1.0.17 was taken back. If your saved data still has per-character entries, they are merged into the account data once.
- A rogue who has not learned Pick Lock yet now shows "Lockpicking: not learned yet" with skill 0 instead of a guess from the level. The stored skill is no longer used for a character without Pick Lock, so an alt does not inherit the skill of your main. It switches to the real value as soon as you learn the spell.
- A request that is split into two messages ("LF rogue for", then only the item link a few seconds later) is now taken as one request. The second message has to come from the same player within 5 seconds.
- The wait before leaving the group after the last trade is now 5 seconds by default (was 10). If you still had the old default of 10, it moves to 5.
- Characters that are not rogues see a small saying in the empty requests list.
- Developer tab: Copy all (both logs in one list), logs keep up to 3000 lines, and "Announce (test only)" no longer posts to any channel. The self test can be run twice in a row.
- The slash command is now only `/picky` (`/lp` and `/schloss` were removed).
- About 120 new self tests (box values, chat detection, channels, skill and the merge of older data).

## 1.0.17 (withdrawn)
- Everything is now stored per character: statistics, orders and the stored lockpicking skill. Settings, the ignore list and the channel choices stay shared. The first rogue that logs in after this update takes over the existing statistics, orders and skill; other characters start empty. Characters that are not rogues get no stored profile at all.
- A rogue who has not learned Pick Lock yet now shows "Lockpicking: not learned yet" with skill 0 instead of a guess from the level. It switches to the real value as soon as you learn the spell.
- A request that is split into two messages ("LF rogue for", then only the item link a few seconds later) is now taken as one request. The second message has to come from the same player within 5 seconds.
- The wait before leaving the group after the last trade is now 5 seconds by default (was 10). If you still had the old default of 10, it moves to 5.
- Characters that are not rogues see a small saying in the empty requests list.
- Developer tab: Copy all (both logs in one list), logs keep up to 3000 lines, and "Announce (test only)" no longer posts to any channel. The self test can be run twice in a row.
- About 120 new self tests (box values, chat detection, channels, per-character data and the upgrade from older versions).

## 1.0.16
- New "Channels" section in the settings: "Listen in" chooses which chats Picky reads for requests (say, yell and your channels; whispers are always read), "Advertise in" chooses where the Announce button posts. Both lists update when you join or leave a channel. The channel button moved out of the main window.
- By default Picky advertises in the normal trade channel, not in the local one (TradeLocal / Handel Lokal).
- Advertisements of other rogues ("Rogue 300 lockpicking, PM me", "offering ... tips welcome", "free lockbox opening", "rogue here, I open boxes for tips") are no longer taken as requests, so Picky does not invite other rogues. Such messages are noted in the log.
- New installs start with "Invite players automatically" and "Also invite when no box is mentioned" switched off.
- Developer tab: Copy and Clear output sit above the output field.
## 1.0.15
- The Battered Chest (only from pickpocketing) has no lockpicking requirement, so it is never refused for a too low skill.

## 1.0.14
- Box skill values checked against the item tooltips in WoW Forever and corrected: Ornate Bronze Lockbox 1 (was 25), Heavy Bronze Lockbox 25 (was 50), Eternium Lockbox 225 (was 300) and Reinforced Locked Chest 250 (was 225). The word guesses "bronze" and "eternium" in chat follow these values.

## 1.0.13
- Fixed: the Thorium Lockbox needs lockpicking 225 (not 250), so requests for it are no longer refused at skill 225 to 249.
- Fixed: the word "iron" in chat is only taken as a box hint when it stands alone, so "ironforge" no longer gives a skill estimate of 125.

## 1.0.12
- Fixed: at a vendor you could not sell a locked box, because Picky's right-click area covered it. While a vendor, bank, mail, auction house or guild bank window is open, the click area is no longer placed on boxes, so the normal right-click works there.
- An empty amount (for example the tips at the start) now shows "0g" instead of "0k".

## 1.0.11
- Fixed a false positive in public chat: a message that only mentions boxes (for example someone sitting on them) was taken for a request. Without the word "rogue", a public message now also needs an open/pick word (open, unlock, lockpick ...). Whispers are unchanged.
- Added self tests for this case.

## 1.0.10
- Fixed: on clients that only have the newer skill API, a fresh install did not find your lockpicking skill and fell back to the level estimate. Picky now reads the skill list through `C_SkillInfo` as well, including the bonus.
- Fixed: the lockpicking bonus from equipment (for example gloves with +4) is now also read through a hidden tooltip when the normal tooltip data is empty.
- The skill diagnostics (Developer tab) now show the raw skill line and the gear bonus lines.

## 1.0.9
- Slash commands trimmed to what players need: `/lp` (window), `/lp duty` and `/lp stats`. The other commands were removed; the self tests, hover check, skill diagnostics and test mode are available in the Developer and Test tabs.
- Developer tab: language switch (Auto / English / Deutsch).
- Updated the CurseForge description.

## 1.0.8
- New: whispers that need a higher skill than yours get an automatic reply (never in public chat, once per request). The text is editable in the settings and uses `{need}` and `{skill}`; it can be switched off.
- New: if someone you invited never joins the group but trades with you anyway, the order counts as accepted (boxes and tip are counted, no "did not join" timeout).
- The request sound can be chosen in the settings (Whisper, Auction, Auction 2, Raid). The default is Auction and plays on the Master channel so it does not get drowned out.
- The Test tab log has a Copy button. Internal log lines (skill scans, hover checks, roster polling) now go to a separate developer log that is only shown in the Developer tab, which also got a Copy button, an announcement click/timer test and sound buttons.
- Removed the sparkle on locked boxes in the bags and its background timer.
- The leave timings moved into the Group section of the settings.
- The login message shows the real version (it was stuck on 1.0.0).
- The announcement default text was reworded.
- Added end-to-end tests with real trade events.

## 1.0.7
- Announcements are now click-only: Shift-click the minimap button (or use the Announce button or `/picky ad`). The game blocks addons from posting to a channel on a timer, so the automatic repeat, its countdown and its settings were removed.
- The log no longer repeats the same skill and gear lines; they appear only when something changes.
- Removed the `/picky adtest` diagnostic command.

## 1.0.6
- Removed the "Announcement due" popup from 1.0.5. A blocked announcement now only shows a red chat line (once per session for the automatic one) and a history entry.
- New `/picky adtest`: posts the announcement from a timer and reports whether the game allows that.

## 1.0.5
- Fixed the automatic announcement: the game blocks addons from posting to a channel on a timer, so it was silently never sent while Picky reported it as posted. Picky now detects the block and shows an "Announcement due" popup; one click posts it. A blocked manual announcement shows a red message in chat.

## 1.0.4
- No more sound, flash or popup for requests that need a higher skill than yours (nothing you can do about them); they still appear in the list.
- Added a chat detection test for long compound box names.

## 1.0.3
- Popups are now smart: only one at a time (the newest replaces the older), each stays only while it is still relevant and can always be closed with the X.
- New "Trade complete" popup after every trade with a customer (with or without tip): click to thank and leave the group. Picky now also leaves the group automatically after every completed trade.
- "Box too high" popup stays while the box is in the trade; click to tell the customer your skill is too low.
- New request popup stays until you invite, the customer invites you or joins, or the request expires. The "In the group" popup was removed.
- Test mode is now shown in the window title on every tab.
- The Invite button is also shown for requests that are already "invited" or timed out.
- Chat detection reads explicit skill numbers like "lockpick 175" or "skill 225+".
- Fixed a stale 60 s timer after inviting a customer again.

## 1.0.2
- Fixed the game version: Picky is for WoW Forever only and is no longer listed as Classic.
- All code comments, the README and the CurseForge page are now English.

## 1.0.1
- Fixed the leveling guide: Angor Fortress is in the Badlands.
- Test tab: more room for the "As chat" / "As whisper" buttons.

## 1.0.0
- Right-click lockpicking on locked boxes in bags and the trade window.
- Duty mode: detects lockpicking requests in chat (English and German), auto-invites, greets, thanks once for tips, leaves the group automatically.
- Accepts invites from customers who invite you directly.
- Trade-chat announcements with channel selection, `{skill}`, `{pick}` and `{city}` placeholders.
- Order history (Open / Done) with boxes picked, tips and time spent; saved permanently.
- Warning when a customer's box needs a higher skill than yours.
- Leveling guide for WoW Forever, bilingual English / German window.
- Test mode, developer tab and built-in self tests.
