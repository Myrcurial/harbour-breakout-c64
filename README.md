# C64 Breakout for Sailfish OS

Breakout with an 8-bit home computer look, made for the Commodore Callback 8020. The game uses the accelerometer for paddle steering and ball serve, with keypad controls available at all times.

## Controls

| Input | Does |
| --- | --- |
| Roll left/right | Move the paddle |
| Hold D-pad left/right or 7/9 | Accelerate the paddle smoothly; release to coast to a stop |
| Tip forward or backward | Serve the ball |
| OK or 0 | Serve the ball |
| * | Add a quarter and one life to this game |
| 1 | Calibrate the current tilt as neutral |
| 2, then 2 again | Start a new game |
| 3 | Switch between C64 blue and green phosphor |
| # | Sound on or off |

The first sensor reading becomes the neutral pose. Press 1 while holding the
phone comfortably to recalibrate. Small movements are filtered, and keypad
controls work even if the sensor is unavailable.

Sailfish OS grants motion-sensor access through the Camera permission for
sandboxed apps. This game requests that permission to read the accelerometer;
it does not open or use the camera.

## Install on the phone

Build the `.noarch.rpm` with `./build.sh`, then install it on the Callback 8020
using the same sideloading steps as the other C64 games.

## Develop

- `./build.sh` builds the RPM into `dist/` (needs `rpmbuild`)
- `./tests/run.sh` checks Breakout logic, keys, tilt mapping, and QML rendering
- Qt 5.6 compatibility is required on the phone

## License

[MIT](LICENSE). The bundled Press Start 2P font is under the SIL Open Font
License; see `qml/fonts/OFL.txt`.
