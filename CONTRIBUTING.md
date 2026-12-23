# Contributing

Thank you for helping. CleanSlate tries to do one thing well, so fixes, tests on other Macs and simpler code are especially welcome. Please
open an issue before starting on a new feature.

## Set up

You need Xcode 16 or later, or the Command Line Tools with Swift 6.

```sh
./scripts/test.sh
./scripts/build.sh
```

In Xcode, open `CleanSlate.xcodeproj` and press Run. That opens settings, so the screen doesn't turn black while you work.

Building gives the app a new signature. To try real cleaning, open **System Settings › Privacy & Security**, remove the old CleanSlate from
the permission list and add the new one.

## Rules

- No third-party code, networking, telemetry, private API or administrator access.
- Nothing may keep someone out of their Mac. Read "What CleanSlate does about security" in [SECURITY.md](SECURITY.md) first.
- Never store or log input, not even in debug builds.
- Tests use simulated input only.
- Say what you tested, on which Mac and which macOS. "Not tested" is a fine answer.

## Pull requests

1. Add a test that fails without your change, where the logic can be tested.
2. Run `./scripts/test.sh` and `./scripts/build.sh`.
3. For changes to input, displays or exiting, go through the related rows in [Testing](docs/TESTING.md) by hand.
4. Update the docs and [CHANGELOG.md](CHANGELOG.md) if behavior changes.

## Reporting how it works on your Mac

A *Hardware or macOS report* issue is a real contribution. See [Compatibility](docs/COMPATIBILITY.md) for what is missing.

Contributions are made under the [GNU General Public License, version 3](LICENSE).
