<img width="840" height="258" alt="banner" src="https://github.com/user-attachments/assets/f039c387-97e8-4c71-9a74-2a774ab08cab" />

# Picky - Lockpick Assistant

Lockpicking for other players, made easier. Right-click a box, let Duty mode find customers in chat, and keep track of every request. Includes a leveling guide with map pins. For WoW Forever.

## Install
**CurseForge (recommended):** get Picky on [CurseForge](https://www.curseforge.com/projects/1820051) and install it with the CurseForge app. It then updates automatically.

**Manual:** download the latest release and copy the `Picky` folder to:
`World of Warcraft\_forever_\Interface\AddOns\`

## Use
- **Right-click** a locked box in your bags or in the trade window to pick it.
- **Shift-click** the minimap button to post your announcement. The game only allows channel posts from a click, so there is no automatic timed announcement.
- Turn **Duty** on in the window (`/picky`). It finds players asking for a rogue in chat, invites them, greets everyone who joins, thanks for tips (also for a trade without a tip) and, if you switch it on, leaves the group afterwards. Several customers can be in the group at once: the first is served first, the others wait.
- The arrow next to **Announce** posts into a single channel (each channel pauses 60 seconds on its own). The notification popup can be dragged; its place is remembered.
- Channel menu next to **Announce**: tick the channels to announce in (trade in cities, General elsewhere); a click anywhere else closes it. The choice is remembered per channel name, so it applies again when you return to a city.

- The **Requests** page has two tabs: **Open** and **Done**. Every order is saved permanently (it survives `/reload` and restarts) until you delete it (x per row, or "Delete finished"). Each order shows boxes picked, tip received and how long the customer stayed.
- While a customer is in the group, the Requests page shows a **Leave** button (thanks + leave immediately). Leaving by itself is off by default; switch on "Leave the group automatically" in the settings, then Picky leaves when nobody but the customer is in the group.
- The **Changelog** window shows what changed. It opens once after an update (when you first open the Picky window) and any time from the button in the settings.
- **Troubleshooting:** the button "Report a problem" in the settings (or `/picky report`) opens one text to copy and send to the author. Player names in it become P1, P2 ... (you are ME) and your own message texts are left out.

## Commands
`/picky` opens the window, `/picky duty` turns duty on or off, `/picky stats` prints your totals, `/picky filter` shows the words the chat detection looks for, `/picky report` opens the problem report. Diagnosis: `/picky guard`, `/picky block`, `/picky taint`, `/picky copy` (the last diagnosis text again in a box).

## Test mode
- The **Test** tab has one big switch. On: everything is only simulated (no real invites, whispers or announcements), a log is kept, and the tools below the switch work: simulate requests (chat / whisper), play a whole visit with several customers in the group (customers join one after the other, the target button picks who the buttons act on, a trade with a tip or without one, a customer leaves, reset). Off: Picky works normally.

## For developers
- A hidden **Developer** tab (switched on with a hidden command) has the self tests (chat detection, skill/gear parsing, decisions, translations, full simulated flow; they restore your state afterwards), a hover inspector, skill diagnostics, state dump, client info, an announcement test, sound buttons and a language switch.
- Internal log lines (skill scans, hover checks, roster polling) are only written to the developer log while this tab is on; the normal Test log shows just what Picky does and why.

## Notes
- Chat detection understands English, German, Spanish, French and Russian requests (more words can be added in the Words window). The button **Addon language** in the settings (next to the Changelog button) sets the language of Picky's own texts (a change reloads the UI). The chat languages Picky understands (by default English and your own) are ticked with the button **Chat languages** in the chat filter window, which lists the words of every language that is on. The texts of Picky are in English, German, Spanish, French and Russian. Place and item names in the guide stay in English in Spanish, French and Russian.
- The texts of the Changelog window are English only; the rest of the interface is in the languages above.
- Box list, skill values and the guide are in `Data.lua`, all texts in `Locale.lua`.
- Saved default messages follow the client language unless you changed them.

## Support

If this app is useful to you, you can buy me a coffee:

<p>
  <a href="https://ko-fi.com/ari92p"><img alt="Support me on Ko-fi" src="https://ko-fi.com/img/githubbutton_sm.svg" height="36"></a>
  <a href="https://buymeacoffee.com/ari92p"><img alt="Buy Me a Coffee" src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" height="36"></a>
</p>

## License
MIT, see `LICENSE`.
