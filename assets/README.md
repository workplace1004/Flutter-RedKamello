# App icon (logo.png)

The **app launcher icon** is generated from `logo.png`.

## If the icon looks wrong (red square, dot, or placeholder)

1. **Replace** `logo.png` with your real logo:
   - Square image (e.g. **1024×1024 px**)
   - PNG with your brand/logo graphic
   - No transparency needed; white background is used for the adaptive icon.

2. **Regenerate** the launcher icon:
   ```bash
   cd "F:\workana project\Kamello project\red_kamello_admin"
   dart run flutter_launcher_icons
   ```

3. **Reinstall** the app on your device (or uninstall and install again) so Android shows the new icon. Sometimes you need to clear the launcher’s icon cache or restart the device.

The project includes a tiny placeholder `logo.png` so it builds; replacing it with your logo and running the command above will fix the home screen icon.
