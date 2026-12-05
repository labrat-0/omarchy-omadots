# OmaDots

One small panel for how your Omarchy desktop looks.

<p align="center"><img src="in-action.webp" alt="OmaDots in use: an editor and a browser at 70% opacity with the dot grid glowing through them, the cursor trail, and the OmaDots panel in teal" width="760"></p>

[Watch the 40-second reel (in-action.mp4)](in-action.mp4): see-through windows over the dots,
switching colors and opacity, then the trail on a bare desktop.

<p align="center"><img src="demo.webp" alt="OmaDots switching colors: the dot clusters, the panel accent and the whole wallpaper change together" width="420"></p>

- **Dots** ([Dot Matrice](https://github.com/labrat-0/omarchy-dot-matrice)): color by name,
  density (fine, normal, wide), brightness (dims grid and trail together) and the trail glow.
  Right-click the colors for a color per workspace.
- **Window** ([OmaFade](https://github.com/labrat-0/omarchy-omafade)): opacity of the focused
  window; ALL sets every open window and every new one to that level, BORDERLESS drops borders
  everywhere, SOLID puts everything back. Video apps and sites always stay solid.

OmaDots holds no copy of either plugin. It drives them through their command interfaces
(`omarchy-shell <target> <command>`), because Omarchy lets a plugin reach only its own service.
Each keeps working without it; a missing one grays out its section.

## Install

```bash
omarchy plugin add https://github.com/labrat-0/omarchy-dot-matrice.git --enable
omarchy plugin add https://github.com/labrat-0/omarchy-omafade.git --enable
omarchy plugin add <this repository> --enable
```

## Use

Click the palette icon in the bar. Sliders follow the mouse and the scroll wheel; right-click a
slider to reset it.

## What it saves

The dot settings (`dotBrightness`, `dotGlowStrength`, `dotDensity`, `dotWorkspaceColors`)
live in its own bar entry in `~/.config/omarchy/shell.json`, written through the shell's own
settings API, and are sent to the wallpaper when the shell starts. It writes no other files.

## Remove

```bash
omarchy plugin remove labrat.omadots
```

## License

MIT
