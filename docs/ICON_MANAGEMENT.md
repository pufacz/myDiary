# Icon Management Guide

This guide explains how to manage application icons for Flutter projects, ensuring consistent appearance across all platforms and avoiding common issues like white borders on Android.

## Configuration

The icon configuration is located in `pubspec.yaml` under the `flutter_launcher_icons` section.

### Key Settings

- **image_path**: The source image for the icon (e.g., `assets/icon.png`).
- **adaptive_icon_background**: The background color for Android adaptive icons. This should match your app's primary theme color to prevent white borders.
- **adaptive_icon_foreground**: The foreground image for Android adaptive icons. Usually the same as `image_path` unless you have a specific separated foreground asset.
- **remove_alpha_ios**: Set to `true` to strip the alpha channel for iOS icons, preventing App Store rejection.

### Example Configuration

```yaml
flutter_launcher_icons:
  android: "launcher_icon"
  ios: true
  image_path: "assets/icon.png"
  min_sdk_android: 21
  adaptive_icon_background: "#YOUR_COLOR_HEX" # e.g. #FF5722
  adaptive_icon_foreground: "assets/icon.png"
  remove_alpha_ios: true
  web:
    generate: true
    image_path: "assets/icon.png"
    background_color: "#YOUR_COLOR_HEX"
    theme_color: "#YOUR_COLOR_HEX"
```

## How to Update the Icon

1.  **Place the new icon**: Save your new icon image in the project (e.g., `assets/icon.png`).
2.  **Update `pubspec.yaml`**: Change `image_path` and `adaptive_icon_foreground` to point to your new file. Update any color values if your theme has changed.
3.  **Generate Icons**: Run the following command in the terminal:

    ```bash
    flutter pub run flutter_launcher_icons
    ```

4.  **Verify**: Check `android/app/src/main/res/mipmap-*` and `ios/Runner/Assets.xcassets/AppIcon.appiconset` to ensure files were updated.

## Troubleshooting

### White Borders on Android
If you see white borders around your icon on Android:
1.  Ensure `adaptive_icon_background` is set to a solid color (usually your primary brand color).
2.  Ensure `adaptive_icon_foreground` is set.
3.  Regenerate icons.

### iOS App Store Errors
If you receive errors about transparency in the App Store:
1.  Ensure `remove_alpha_ios: true` is present in the configuration.
2.  Regenerate icons.
