# WoWPhotographer

A World of Warcraft: Forever addon for taking clean screenshots.

- **Photo mode key:** hides the whole interface (like ALT+Z) and also turns off nameplates, player and NPC names, and chat bubbles. Press it again to bring everything back exactly as it was.
- **Screenshot key:** takes a screenshot (saved to `_forever_\Screenshots`).

## Install

Copy this folder to `World of Warcraft\_forever_\Interface\AddOns\WoWPhotographer` and restart the game (or `/reload`).

## Setup

Set both keys in **Options > AddOns > WoWPhotographer**, or in **Options > Key Bindings > AddOns**. The options page also has checkboxes for what photo mode hides.

## Commands

| Command | What it does |
| --- | --- |
| `/wowphoto` | Toggle photo mode |
| `/wowphoto shot` | Take a screenshot |
| `/wowphoto options` | Open the options page |
| `/wowphoto restore` | Bring back the UI and all name and nameplate settings |
| `/wowphoto cvars` | List the settings photo mode controls and their current values |

## Notes

- Targets WoW Forever (TOC `## Interface: 16001`, Mainline API).
- Addons can't hide the UI or change nameplate settings during combat, so a toggle pressed in combat runs when combat ends. ALT+Z still works in combat.
- Your original settings are saved in `WoWPhotographerDB`, so they are restored even if the game closes while photo mode is on.
