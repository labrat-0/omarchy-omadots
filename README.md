<div align="center">

<a href="https://ratlabs.tech"><img src="https://raw.githubusercontent.com/labrat-0/omarchy-omadots/main/.github/ratlabs-banner.svg?v=202612051500" alt="RatLabs · OmaDots" width="100%"></a>

![qml](https://img.shields.io/badge/qml-quickshell-24283b?style=for-the-badge&labelColor=1a1b26&color=24283b&logo=qt&logoColor=7aa2f7)
![omarchy](https://img.shields.io/badge/omarchy-appearance-24283b?style=for-the-badge&labelColor=1a1b26&color=24283b)
![license](https://img.shields.io/badge/license-MIT-24283b?style=for-the-badge&labelColor=1a1b26&color=24283b)
[![ratlabs](https://img.shields.io/badge/ratlabs-lab-24283b?style=for-the-badge&labelColor=1a1b26&color=24283b)](https://ratlabs.tech)

</div>

# OmaDots

> **OmaDots is now part of [Dot Matrice](https://github.com/labrat-0/omarchy-dot-matrice).** The
> panel is built into Dot Matrice 1.2.0 as its bar widget; install that instead. This repository is
> archived.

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

## Requirements

OmaDots is a control panel for two other plugins; install them first. Each works on its own,
and OmaDots greys out the section of any that is missing.

- [Dot Matrice](https://github.com/labrat-0/omarchy-dot-matrice) (with the
  [Dot Matrice theme](https://github.com/labrat-0/omarchy-dot-matrice-theme)) for the dots
- [OmaFade](https://github.com/labrat-0/omarchy-omafade) for window opacity

## Install

```bash
omarchy theme install https://github.com/labrat-0/omarchy-dot-matrice-theme
omarchy plugin add https://github.com/labrat-0/omarchy-dot-matrice.git --enable
omarchy plugin add https://github.com/labrat-0/omarchy-omafade.git --enable
omarchy plugin add https://github.com/labrat-0/omarchy-omadots.git --enable
omarchy theme set "Dot Matrice"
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
omarchy plugin remove io.github.labrat-0.omadots
```

## How it works

Omarchy lets a plugin reach only its own service, so OmaDots talks to the other two through
their command targets (`omarchy-shell <target> <command>`): it reads their state once a second
while the panel is open and sends changes, keeping only the newest pending value per command.
Every command it runs has a deadline (SIGTERM after 3 s, SIGKILL after 5 s), so a stuck call
never blocks later changes. It runs nothing else, uses no network, and writes no files of its own.

The panel's dot backdrop is `shaders/aurora.frag`, compiled with Qt `qsb` 6.12.1; see
[`shaders/BUILD.md`](shaders/BUILD.md) and `tools/check-shader.sh`.

## License

MIT

---

<div align="center">

<a href="https://github.com/labrat-0"><img src="https://raw.githubusercontent.com/labrat-0/omarchy-omadots/main/.github/ratlabs-footer.svg?v=202612051500" alt="Watch the stars, and see yourself running with them. Marcus Aurelius" width="100%"></a>

<sub>Built by <a href="https://github.com/labrat-0">Mick Donahue</a> at <a href="https://ratlabs.tech">RatLabs</a> · <a href="https://mickdonahue.io">write-ups</a></sub>

</div>
