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

## Releasing (maintainers)

Releases are built by the [BigWigs packager](https://github.com/BigWigsMods/packager) in `.github/workflows/release.yml`. Pushing a tag builds `WoWPhotographer-<tag>-forever.zip` with a single `WoWPhotographer/` folder, attaches it to a GitHub release, and uploads it to CurseForge.

```
git tag v0.2.0
git push origin v0.2.0
```

- The tag becomes the addon version (`## Version: @project-version@` in the TOC is replaced at build time).
- Tags with `alpha` or `beta` in them are uploaded as alpha or beta files; other tags are full releases.
- The changelog is generated from the commit messages since the previous tag.
- The packager reads `## Interface: 16001` and tags the CurseForge file with the WoW Forever game version. If CurseForge doesn't list that exact version yet, it picks the closest Forever version it has.

One-time CurseForge setup:

1. Create the addon project at [authors.curseforge.com](https://authors.curseforge.com) (World of Warcraft > Addons) and copy its **Project ID** from the About Project box.
2. Put the ID in `## X-Curse-Project-ID` in `WoWPhotographer.toc` (currently 1873447).
3. Create an API token at [authors.curseforge.com API tokens](https://authors.curseforge.com/#/settings/api-tokens) and save it as the repository secret `CF_API_TOKEN` (Settings > Secrets and variables > Actions).

Until both are set, tags still produce the zip on the GitHub release and the CurseForge upload is skipped.

## License

Apache License 2.0. See [LICENSE](LICENSE).
