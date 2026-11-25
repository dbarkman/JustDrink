# App Store screenshots

Six frames for the 6.9-inch iPhone slot (1320 x 2868, opaque PNG). The finished files are in `final/`.

## Updating them

1. **Capture.** Build the Debug app for an iPhone simulator. Then launch it with demo data, which replaces everything in the app with a sample week:

   ```bash
   xcrun simctl launch <udid> com.redmesastudios.JustDrink -ScreenshotSeed
   ```

   The seeder is `JustDrink/Managers/ScreenshotSeed.swift` and only exists in Debug builds. Set a clean status bar with `xcrun simctl status_bar <udid> override --time 9:41 --batteryState charged --batteryLevel 100`. Then capture each screen with `xcrun simctl io <udid> screenshot`. For `main-dark`, switch to dark appearance and relaunch without the argument.
2. **Resize.** Resize each capture to 980 x 2128 with `sips -z 2128 980`, and save it in `screens/` under its name: main-light, containers, goal, log, reminders or main-dark.
3. **Build.** Run `python3 build.py`. It writes `frame1.html` to `frame6.html`, and the captions and colors live in it.
4. **Render.** Run `./render.sh`. It renders each frame with headless Chrome at 2x, flattens it onto an opaque sRGB canvas, and prints each file's size and alpha.

The frames use the Mac's SF Pro Rounded font file directly, because headless Chrome ignores `ui-rounded`. `sheet.swift` makes a side-by-side contact sheet for review:

```bash
swift sheet.swift out.png <bg hex> final/*.png
```
