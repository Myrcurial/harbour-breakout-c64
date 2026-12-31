# C64 Breakout for Sailfish OS

Breakout with an 8-bit home computer look, made for the Commodore Callback 8020. Press * to switch between tilt and keypad control.

| C64 blue | Green phosphor |
| --- | --- |
| ![C64 blue gameplay](docs/c64-blue.png) | ![Green phosphor gameplay](docs/green-phosphor.png) |

## Controls

| Input | Does |
| --- | --- |
| In tilt mode: roll left/right | Move the paddle |
| In tilt mode: tip forward or backward | Serve the ball |
| In keypad mode: hold D-pad left/right or 7/9 | Accelerate the paddle smoothly; release to coast to a stop |
| In keypad mode: OK or 0 | Serve the ball |
| * | Switch between tilt and keypad control |
| 6 | Insert an arcade credit; serve to start a game |
| 4 | Open or close the top-ten table without losing an active game |
| 5 | Add a quarter and three lives to the current game |
| 1 | Calibrate the current tilt as neutral |
| 2, then 2 again | Start a new game |
| 3 | Switch between C64 blue and green phosphor |
| # | Sound on or off |

Tilt mode is the default. The selected control mode is saved and preserved
across new games. The modes are exclusive: tilt controls are ignored in keypad
mode, and keypad movement and serving are ignored in tilt mode. The first
accelerometer reading sets the neutral pose. Press 1 while holding the phone
comfortably to recalibrate. Small movements are filtered. If the sensor is
unavailable, press * to switch to keypad mode.

While idle, the title, brick preview and high-score table cycle. A qualifying
game-over score asks for three initials: use 7/9 to change the selected letter
and 5 to accept it. High scores are stored locally on this device.

Sailfish OS grants motion-sensor access through the Camera permission for
sandboxed apps. This game requests that permission to read the accelerometer;
it does not open or use the camera.

## Install on the phone

Download the `.noarch.rpm` from [Releases](https://github.com/Myrcurial/harbour-breakout-c64/releases).

1. In Settings, allow untrusted software.
2. Copy the RPM to the phone and open it.

## Develop

- `./build.sh` builds the RPM into `dist/` (needs `rpmbuild`)
- `./tests/run.sh` checks Breakout logic, keys, tilt mapping, and QML rendering
- Qt 5.6 compatibility is required on the phone

## License

[MIT](LICENSE). The bundled Press Start 2P font is under the SIL Open Font
License; see `qml/fonts/OFL.txt`.
