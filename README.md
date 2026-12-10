# Flying Razorback

A Flappy-Bird-style arcade game starring a winged razorback soaring over a
twilight Ozark football field. Press SPACE (or click / tap) to flap and thread
the gaps between stadium goalposts. Every pillar you clear scores a point and
the field speeds up as your score climbs. All graphics and sound are generated
procedurally at runtime — there are no external assets.

![Flying Razorback](assets/icon.svg)

## Controls

- **SPACE / left click / tap** — flap; also starts the game and restarts after
  a crash
- **R** — restart after a crash

Your best score is kept locally between sessions.

## Installing

Download the latest `FlyingRazorback-<version>-x86_64.AppImage` from the
[Releases](https://github.com/mattwolfgang/flying-razorback/releases) page,
make it executable, and run it:

```sh
chmod +x FlyingRazorback-1.0.0-x86_64.AppImage
./FlyingRazorback-1.0.0-x86_64.AppImage
```

If your system can't mount AppImages (missing or restricted FUSE support),
extract the payload and run it directly instead:

```sh
./FlyingRazorback-1.0.0-x86_64.AppImage --appimage-extract
./squashfs-root/AppRun
```

The AppImage runs on any mainstream 64-bit Linux distribution (X11 or XWayland,
no root or installation needed). Keep the file wherever you like, e.g.
`~/Applications`, and launch it from there.

## Building from source

You need [Godot](https://godotengine.org/) 4.3 or newer (tested with 4.7.2)
plus the Linux export templates:

```sh
mkdir -p build
godot --headless --export-release "Linux" build/flying-razorback.x86_64
./build/flying-razorback.x86_64
```

Or open the project in the Godot editor and export via **Project → Export…**.

## License

MIT — see [LICENSE](LICENSE).