# IvarArcade

Arcade automation suite for Raspberry Pi / RetroPie systems.


## Project Structure

This repository contains both source code and deployment assets:

- **Source code** lives in the top-level directories (`dmarquees/`, `analyze_games/`, etc.) and is built in-place.
- **McAtariPi5/** mirrors the Pi 5 filesystem at exact target paths. These are the deployment assets — scripts, configs, shaders, and data files used at runtime.

To deploy everything to the Pi, clone this repo and follow the readme.txt under the McAtari5 folder.

## Overview

IvarArcade is a collection of tools designed to enhance your RetroPie arcade experience:

- **dmarquees** - Display daemon for arcade marquee images on a secondary monitor
- **analyze_games** - Automated MAME game analyzer and configuration generator

## Display and Pi3 Presence Configuration

The system now uses two booleans for display and network configuration:

- `PI5_DUAL_DISPLAY` (true/false): Enables dual display (marquee + main) when true, single display when false.
- `PI3_PRESENT` (true/false): Indicates if a networked Pi3 is present.

You can toggle these options interactively from the Advanced Menu in the main arcade menu. Changes are persisted to the autostart.sh file.

All legacy dual monitor and transport logic has been removed. Use these booleans for all related configuration.

## Components

### dmarquees
A lightweight DRM-based daemon that displays game-specific marquee images on a dedicated display. Responds to commands via FIFO to switch marquees dynamically based on the currently playing game.

On a dual-display Pi 5, MAME owns output 1 while running in panel-display mode. Punch-Out and Super Punch-Out use both outputs for gameplay; other single-screen games can use the second output for a control-panel image.

dmarquees applies game-specific label maps and converts SVG panels to PNGs at runtime. In panel-display mode, MAME's `screen1png` plugin consumes the live PNG directly and draws it on output 1 for single-screen games. The old per-game second-output layouts, their static panel PNGs, and Tempest's rotation workaround have been removed; MAME's general artwork support remains configured for other artwork.

MAME launch commands request a second output only in Pi5 dual-display mode with the Pi3 marquee present. Punch-Out and Super Punch-Out are excluded from the panel overlay so both gameplay screens remain available; their marquee continues to the Pi3.

The Atari/MicroCenter controller map also assigns the fight-stick/trackball panel to Centipede, Golden Tee Golf II, Joust, Marble Madness, Millipede, Missile Command, Robotron, Street Fighter, Street Fighter II, Mortal Kombat I–IV, and Track & Field.

### analyze_games
Analyzes your MAME game collection and automatically generates:
- RetroArch shader presets based on game orientation
- MAME joystick configuration files for 4-way games

## Quick Start

### Build Everything

**Linux (Make):**
```bash
make
```

**Cross-platform (CMake):**
```bash
mkdir build && cd build
cmake ..
cmake --build .

### Install Everything
```bash
make install  # Make build system
# or
cmake --install build  # CMake build system
```

This installs executables to `$HOME/marquees/bin/` and copies shared resources (images, plugins, scripts). All scripts are placed in `~/scripts` and made executable automatically (Linux only). By default, scripts like `dmarquees-netbridge.py` are run directly from `~/scripts` unless you use a systemd installer.

### Build Individual Components
```bash
make dmarquees      # Build only the marquee daemon
make analyze_games  # Build only the game analyzer
```

### Linux (RetroPie/Raspberry Pi)
```bash
sudo apt install libdrm-dev libpng-dev libtinyxml2-dev pkg-config cmake
```

## Dev Notes

Here's a list of stuff I keep forgetting about:

- vector games in lr-mame look like crap. Not using (using mame for ES) as of Q4 2026.
- much more stuff TBD

How to add a game to the "favorites"
1. Put the ROM ZIP in `~/RetroPie/roms/arcade/` first; the game does not need to be launched. If the script or its artwork config changed, deploy those changes with `make install` before running `~/scripts/romscrape.sh <newgame.zip>`. Skyscraper retrieves media from ScreenScraper and caches it locally; generated screenshots are raw gameplay images, not box-art composites. Existing screenshots, marquees, and videos are preserved. To intentionally replace screenshots for named ROMs with raw cached screenshots, use `~/scripts/romscrape.sh --replace-screenshots <game.zip> [...]`.
2. Copy the new `<game>...</game>` section from the generated `~/RetroPie/roms/arcade/gamelist_*.xml` into `~/IvarArcade/McAtariPi5/opt/retropie/configs/all/emulationstation/gamelists/arcade/gamelist.xml`.
3. Add `<favorite>true</favorite>` to the new `<game>` entry.
4. Optional update mame_ctrlr_map.txt and custom-XXX.cfg files
5. Run `make install` to sync the updated gamelist to the Pi.
6. Copy the new media from `~/RetroPie/roms/arcade/media/...` to `/media/danc/ExtremeSSD/McAtariPi5/home/danc/RetroPie/roms/arcade/media/...`.
7. run ~/IvarArcade/analyze_games/analyze_games to create shader file and optional Ultrastik joystick_map ini file
8. map controller buttons in the MAME in-game menu and (manually?) merge the new cfg button mappings to all controller maps (allctrlrs.cfg, dcpanel1.cfg, etc...)

How to use ultrastikcmd
- to reset the stick (temporarily) to analog:
~/scripts/set_ultrastik_analog.cmd
or:
> ultrastikcmd -v -u /home/danc/IvarArcade/tools/UltraStikMaps/Analog.um
Note: add -f to flash/save the map (runcommand start/end scripts overwrite the active map). Also note, the current default/flashed map seems to be 8-way digital

### Controller and panel choices

The picture frontend's Advanced controller menu and MAME's Marquee plugin
controller menu use the same fixed hardware choices (not a directory listing):

| Choice | Controller file | Panel |
|---|---|---|
| All Controllers | `allctrlrs.cfg` | Keep current |
| Atari Fightstick/Trackball | `atarifs.cfg` | `MC` |
| Dual Spinners/UltraStick | `dcpanel1.cfg` | `DC` |
| Mario Kart/Wheel | `mkwheel.cfg` | `MK` |
| Atari iCode USB/Console 8-bit | `atarifs.cfg` | `AC` |

`AC` uses the static [CX30 paddle / CX40 joystick image](images/atari8bit-panel.png);
photo sources and public-domain status are in
[the image attribution](images/atari8bit-panel-source.txt).
Selecting a controller saves `~/.ctrlr` and its associated `~/.panel` (All
Controllers keeps the panel). In MAME, restart the game to apply manual controller
changes; the panel artwork updates immediately.
While the picture frontend's menu is open on a three-display setup, the Pi 5
panel display shows the selected panel with its default labels. A blank panel or
the All Controllers profile shows the RetroPie marquee instead; the Pi 3
marquee is unchanged. Display topology changes take effect after restarting the
daemon.
Selecting a panel separately offers **Explicit Map**, **All Controllers**, or
**Ignore and Continue** if its expected controller differs. No Panel Image
does not change the controller. Merge targets are restricted to the four unique
controller files.

Deploy the updated frontend, Marquee and screen1png plugins, image, and rebuilt
`dmarquees` daemon together to enable the `AC` panel on both display paths.
Run headless frontend checks with `python tools/tests/pic_frontend_profiles_test.py`.
On Linux, test the daemon's menu panel selection with
`cc -o /tmp/dmarquees_menu_test tools/tests/dmarquees_menu_test.c dmarquees/helpers.c -lpng && /tmp/dmarquees_menu_test`.

### Per-game controller profiles in EmulationStation and MAME GUI

The arcade system's standalone `mame` emulator entry launches through
`~/scripts/run_mame.sh`. To select a MAME `ctrlr` profile for particular ROMs,
add `ROM shortname=profile name` entries to
`/opt/retropie/configs/all/mame_ctrlr_map.txt` (the deployment source is
`McAtariPi5/opt/retropie/configs/all/mame_ctrlr_map.txt`). For example:

```text
qbert=dcpanel1
sf2=atarifs
```

Profile names correspond to files under
`/opt/retropie/emulators/mame/ctrlr`, without the `.cfg` extension. Matching is
case-insensitive; blank lines and lines starting with `#` are ignored. A match
updates `~/.ctrlr` to the selected profile. `dcpanel1` also sets `~/.panel` to
`DC`, `atarifs` sets it to `MC`, and `mkwheel` sets it to `MK` (the panel tokens
are not the ctrlr names).
Other profiles leave `~/.panel` unchanged. A ROM not listed keeps the current
`~/.ctrlr` and `~/.panel` values.

The launcher applies the map for EmulationStation launches. The enabled `marquee`
plugin also reads it each time a game is selected in the standalone MAME GUI,
before MAME loads controller settings. This updates the active controller profile
as well as the saved selection and panel artwork; no MAME process restart is
needed. Soft resets do not reapply the map. Deploy both Marquee plugin files
(`init.lua` and `plugin.json`) to
`/opt/retropie/emulators/mame/plugins/marquee/` along with the map.

Run the mocked GUI profile regression tests with Lua 5.4:

```bash
lua tools/tests/marquee_test.lua
```
