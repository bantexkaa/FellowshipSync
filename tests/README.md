# FellowshipSync tests

Not part of the addon: `.pkgmeta` leaves this folder out of every release.
Needs `texlua` (comes with TeX Live or MiKTeX) or any Lua 5.3+ named `texlua`.

    ./run_tests.sh          # everything, about a minute
    ./run_tests.sh quick    # quick tests only, about 15 seconds
    ./run_tests.sh full     # full fake game only

## Quick tests (`quick/`)
A light mock of the game. Runs every test in all five games (Forever, Retail, Classic Era,
TBC Anniversary, MoP Classic), each loaded through its own .toc.

| Test | Checks |
|---|---|
| smoke | every view and scope with 1,000 characters |
| logout, logout2 | the logout snapshot when another addon's AceDB strips defaults first |
| forever_realm, realm | realm types on Forever, merging characters saved under old realm names |
| people | People I've Met: logging, keeping, forgetting, expiry |
| altmap, livemap | Alt Map icons, live view, trail, OpenMap |
| legacy | Legacy Points: duplicates and statistics not counted |
| tooltip | the tooltip designer: lines, order, stats, layout, who, combat, options page |
| review | the 3.13.10 fixes: who may send what, guild view, weekly playtime, guild tools, Deathroll names |
| questie | Questie data in the Bestiary: found, missing, or broken |
| forget | forgetting your own and other characters, what others are told and believe, backup reminder |
| meter | damage and healing from the game's damage meter: hidden values, reloads, resets, no double counting |
| quietchat, whatsnew, fixes | chat announcements off by default, What's new, earlier bug fixes |
| fuzz | broken, fake and spoofed sync packets |
| lint | no test-only calls in addon code |

## Full tests (`t_*.lua`)
A fake World of Warcraft (`wowfake.lua`, shared with Steamwheedle Exchange) that loads the
Forever .toc with the real Ace3 and other libraries (in `libs/`; LibDBIcon is a small stand-in).

| Test | Checks |
|---|---|
| t_smoke | every view in every scope, at the smallest window (1040x820) and at 1600x1000 |
| t_layout | nothing sticks out of the window and no two buttons overlap, at both sizes |
| t_features | backup and restore through a real logout and login, the character card, wide pages, the War Hall scenes, heading fonts and artwork files |
| t_audit | hovers, left-clicks and right-clicks every button in every view and the minimap button; lists any Lua error |

`t_load.lua` just loads the addon and lists game functions the fake doesn't have yet.
