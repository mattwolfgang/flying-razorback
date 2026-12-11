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

### Linux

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

### Windows

Download `flying-razorback.exe` from the
[Releases](https://github.com/mattwolfgang/flying-razorback/releases) page.
The build is unsigned, so Windows SmartScreen may intervene. Verify the
download first — the release notes carry a SHA-256 checksum; compare it with
`certutil -hashfile flying-razorback.exe SHA256` — and when it matches,
click **More info** → **Run anyway**.

### Android

Download `flying-razorback.apk` from the
[Releases](https://github.com/mattwolfgang/flying-razorback/releases) page and
sideload it — if Android asks, allow installs from the app you open the file
with. The APK is signed with the maintainer's release key; it needs a
64-bit ARM (ARM64) device with OpenGL ES 3.0 running Android 7.0+ (API 24),
and is portrait-only.

### macOS

Download `flying-razorback-macos.zip` from the
[Releases](https://github.com/mattwolfgang/flying-razorback/releases) page,
unzip it, and move `Flying Razorback.app` wherever you keep apps (e.g.
`~/Applications`). The build is a universal binary (Apple Silicon and Intel)
and ad-hoc signed, but **not** notarized. Verify the SHA-256 from the release
notes first (`shasum -a 256 flying-razorback-macos.zip`), then try to launch:
macOS will block it, so open **System Settings → Privacy & Security** and
click **Open Anyway**.

## Building from source

You need [Godot](https://godotengine.org/) 4.3 or newer (tested with 4.7.2)
plus the export templates for the targets you build. Windows exports were
tested with 4.7.2; on 4.3, embedding the exe icon and metadata on a
non-Windows host additionally requires `rcedit` or Wine.

```sh
mkdir -p build
godot --headless --export-release "Linux" build/flying-razorback.x86_64
./build/flying-razorback.x86_64
```

Or open the project in the Godot editor and export via **Project → Export…**.

The `Windows` preset builds a self-contained `flying-razorback.exe` the same
way (`--export-release "Windows"`).

The `macOS` preset builds a universal `.app` zip (`--export-release "macOS"`),
signed with Godot's built-in ad-hoc signer (`codesign/codesign=1`). Developer
ID signing and notarization need an Apple Developer certificate; Godot can
drive `rcodesign` for that from any host.

The `Android` preset builds an unsigned APK (`--export-release "Android"`);
sign it with `zipalign` + `apksigner` from the Android build-tools and a
keystore of your own. Godot reads the Android SDK and JDK paths from its
editor settings, not from the project.

## License

MIT — see [LICENSE](LICENSE).