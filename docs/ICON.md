# Icon

CleanSlate has two icons, because macOS 26 changed how icons work. Both are made from the layers in
[design/AppIcon.icon](../design/AppIcon.icon): a gradient, the gleams and the cloth.

| macOS | In the app | Looks |
| --- | --- | --- |
| 13 to 15 | `AppIconClassic.icns`, named by `CFBundleIconFile` | One picture, with the rim, reflection and shadow that icons had then |
| 26 and later | `Assets.car`, named by `CFBundleIconName` | Layers that macOS draws as Default, Dark, Clear or Tinted, following **System Settings › Appearance** |

![The icon in the six macOS 26 styles: Default, Dark, Clear light, Clear dark, Tinted light and Tinted dark](screenshots/icon-styles.png)

Both results are checked in under `CleanSlate/Resources`, so building CleanSlate needs neither Xcode nor these steps.

## Pictures of every icon

[design/icons](../design/icons) has each one as a PNG of 1024 × 1024 pixels, for websites and articles. The app doesn't use these files.

| Picture | What it is |
| --- | --- |
| [CleanSlate.png](../design/icons/CleanSlate.png) | **The default. Use this one** unless you need another. It is the macOS 13 to 15 icon, and its rim keeps it visible on light and dark pages. |
| [macOS-26-Default.png](../design/icons/macOS-26-Default.png), [Dark](../design/icons/macOS-26-Dark.png) | The macOS 26 icon |
| [Clear-Light](../design/icons/macOS-26-Clear-Light.png), [Clear-Dark](../design/icons/macOS-26-Clear-Dark.png) | Its clear styles |
| [Tinted-Light](../design/icons/macOS-26-Tinted-Light.png), [Tinted-Dark](../design/icons/macOS-26-Tinted-Dark.png) | Its tinted styles, with violet as an example |
| [Classic.png](../design/icons/Classic.png) | An earlier design that no version of the app shows |

The macOS 26 pictures are the designer's previews. The picture above shows what macOS really draws, which differs a little.

[design/social-preview.png](../design/social-preview.png) is the picture for links to the repository. Add it on GitHub under
**Settings › General › Social preview**.

## Compile the icons

```sh
./scripts/make-icon.sh
```

This writes the classic icon, and with **Xcode 26.0** the modern one too. Without it, run the **Icon** workflow on GitHub and copy `Assets.car`
from its result into `CleanSlate/Resources`. The result also has a picture of each style, as macOS 26 draws it.

It has to be Xcode 26.0. Later versions (tested: 26.6) always add flat copies of the modern icon, and macOS 15 then shows those instead of the
classic icon. The script refuses to use such a catalog.

To see how an app's icon looks on your Mac:

```sh
swift scripts/render-icon.swift build/CleanSlate.app icon.png
```

## Change the icon

Open `design/AppIcon.icon` in Apple's Icon Composer, or replace the files in its `Assets` folder, then run the script. Don't draw the clear and
tinted looks yourself: macOS makes them from the layers.

`scripts/make-icon.swift` draws the classic icon. It has its own gradient, a little darker than the modern one, so change both if you change the
background.

## Why the two are kept apart

An asset catalog that holds both icons shows the modern one on older systems too
([background](https://mjtsai.com/blog/2025/08/08/separate-icons-for-macos-tahoe-vs-earlier/)). So the classic icon stays outside the catalog,
and the modern one is compiled for macOS 26 only. For the same reason, `AppIcon.icon` must stay out of the `CleanSlate` folder, where Xcode would
compile it by itself.

## Inside the app

Setup, alerts and the About panel show the same icon as the Dock, and change with it while they are open. AppKit does this for its own
`NSImageView`, alerts and About panel. SwiftUI's `Image` keeps the first style it drew, so use `AppIconImage` to show the icon.

Never set `NSApp.applicationIconImage`. That replaces the layers with a flat picture.

## What was tested

- **macOS 15.8:** the classic icon shows in the Dock, Finder and the app, whether or not the modern catalog is there.
- **macOS 26.7, on a GitHub runner:** an empty app with these icons. Its image view, alert and About panel were open while the style was changed in
  System Settings to Dark, Clear, Clear with Auto in light and dark mode, Tinted, and Tinted with a purple accent color. They matched the Dock each time.
- **Not tested:** CleanSlate itself on macOS 26, and any icon on macOS 13, 14 or 27.
