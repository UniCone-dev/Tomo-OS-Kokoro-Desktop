# Licence and credit notice

**Everything in this package written by UniCone-dev is licensed under the MIT License** (see `LICENSE`):
the three scripts, the Plasma styles, global themes and layout, window decorations, colour schemes,
icon themes, wallpapers and wallpaper plugin, Kokoro widgets, Konsole skins, SDDM and Plymouth themes,
branding and the generator tools. Copyright (c) 2026 UniCone-dev <https://github.com/UniCone-dev>.
Their `metadata.json` / `metadata.desktop` files now say `MIT` and list UniCone-dev as author.

## The one exception: Tomo Drawer's derived files

`themes/drawer/dev.unicone.tomo-drawer/` is built on code by other people, and a licence cannot be
changed by someone other than the copyright holder:

- **Plasma Drawer** - Copyright (C) Connor Popp (https://github.com/p-connor/plasma-drawer)
- **Kicker** - Copyright (C) 2013-2017 Eike Hein and others, KDE

The files that are derived from them (`ActionMenu.qml`, `ItemGridView.qml`, `MenuRepresentation.qml`,
`main.qml`, `ConfigGeneral.qml`, `ConfigSearch.qml`, the list/grid delegates, `RunnerResultsView.qml`,
`CompactRepresentation.qml`, `tools.js`, `config.qml`) keep their original headers and stay under
**GPL-2.0-or-later** (`COPYING`). The eight files UniCone-dev wrote from scratch
(`TomoAppGrid`, `TomoTile`, `TomoBackground`, `TomoPetals`, `DrawerTheme`, `EdgeHandle`,
`WorkspaceStrip`, `ConfigTomo`) are marked `SPDX-License-Identifier: MIT` and can be reused on
their own under MIT. Because the plasmoid combines both, it is distributed as a whole under
GPL-2.0-or-later, which is what its `metadata.json` declares. The drawer's `NOTICE` explains this.

Do not remove those copyright headers. If you want a drawer that is MIT end to end, the derived files
would have to be rewritten without using the original code.

## TomoSoft application style

Written from scratch by UniCone-dev (MIT). It uses Qt (LGPL-3.0 / GPL) as a library through its public API and builds on
the Fusion style at run time. The WhiteSur-kde archive the author looked at is GPL-3.0 Kvantum configuration; none of its
files or code are included or copied here.

## Fuji Sakura wallpapers (Tomo Fuji Sakura Day / Night)

These two images were supplied by the project owner for inclusion. The daytime photograph looks like a stock photograph and the night image looks like digital artwork; their licences were **not** provided. Confirm that you own them or have the right to redistribute them (OpenDesktop.org and GitHub both require this) before publishing. If you cannot, delete `themes/wallpapers/TomoFuji*` - the themes then fall back to the animated Kokoro wallpaper automatically.

## External service credit

Kokoro Weather uses the Open-Meteo API (https://open-meteo.com). Keep that credit when redistributing the widget.
