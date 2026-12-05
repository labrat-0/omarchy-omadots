# OmaDots

One small panel for how your Omarchy desktop looks.

- **Dots** ([Dot Matrice](https://github.com/labrat-0/omarchy-dot-matrice)): colour by name,
  density (fine, normal, wide), brightness, cursor glow, waves, and a colour per workspace.
- **Window** ([OmaFade](https://github.com/labrat-0/omarchy-omafade)): opacity of the focused
  window, presets, borderless everywhere, one level on all windows, all solid. Video apps and
  sites always stay solid.
- **Animations**: Omarchy's own animations switch, so you do not need a terminal for it. Waves
  follow it.

OmaDots holds no copy of either plugin. It drives them through their command interfaces
(`omarchy-shell <target> <command>`), because Omarchy lets a plugin reach only its own service.
Each keeps working without it; a missing one greys out its section.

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

The dot settings (`dotBrightness`, `dotGlow`, `dotWaves`, `dotDensity`, `dotWorkspaceColors`)
live in its own bar entry in `~/.config/omarchy/shell.json`, written through the shell's own
settings API, and are sent to the wallpaper when the shell starts. It writes no other files.

## Remove

```bash
omarchy plugin remove labrat.omadots
```

## License

MIT
