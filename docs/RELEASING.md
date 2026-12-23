# Releasing

## Before the first release

1. Set `CleanSlateRepositoryURL` in [Info.plist](../CleanSlate/Resources/Info.plist) to the repository's address. It adds a GitHub
   link to settings; empty hides it.
2. Turn on **Private vulnerability reporting** in the repository's security settings.
3. Finish the manual checks in [Testing](TESTING.md), at least "Blocks input" and "Leaves on ⌘W", and update "Status and limits" in the
   README.

## Make a release

1. Set `MARKETING_VERSION` and raise `CURRENT_PROJECT_VERSION` in the Xcode project. They appear nowhere else.
2. Move the notes in [CHANGELOG.md](../CHANGELOG.md) under the new version.
3. Test and package:

   ```sh
   ./scripts/test.sh
   ./scripts/package.sh
   ```

   Run this on a Mac with someone logged in: Finder lays out the installer window. Without that, use `--no-layout`.

4. Open the disk image, install from it and run the manual checks on that copy.
5. Tag the commit `v<version>` and create a GitHub release with the three files from `dist/`:

   | File | For |
   | --- | --- |
   | `CleanSlate-<version>.dmg` | Most people |
   | `CleanSlate-<version>.zip` | The app alone |
   | `CleanSlate-<version>.sha256` | Checking either one |

`package.sh` opens both finished files and checks the signature and contents. It refuses to package an app that contains the path of
a home folder.

Nothing is published automatically, by the scripts or by CI.

## Signing

Without a certificate the app is **ad hoc signed**: macOS asks people to approve it once, and they must turn the permission on again
after every update. The disk image explains the approval.

A **Developer ID Application** certificate, which needs a paid Apple Developer account, fixes both:

```sh
xcrun notarytool store-credentials cleanslate   # once; asks for your Apple ID, team ID and an app-specific password
SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" NOTARY_PROFILE=cleanslate ./scripts/package.sh
```

This signs, notarizes and staples the app and the disk image, and leaves the approval steps out of the installer. Also remove them
from the README and [INSTALL.md](INSTALL.md). `notarytool` comes with Xcode.

Never change the bundle identifier, `io.github.heartu2.CleanSlate`, after the first release. macOS ties permissions and settings to it.

**The signed path has never been run**, because no certificate was available. Expect to check it the first time.

## CI

[ci.yml](../.github/workflows/ci.yml) tests, builds and packages every pull request, push to `main` and version tag, and keeps the result
as an artifact for download. It needs no secrets.

To sign there too, add these repository secrets, then run the workflow by hand with **Sign and notarize** on:

| Secret | Contents |
| --- | --- |
| `DEVELOPER_ID_P12_BASE64` | The certificate and its key, exported as `.p12` and encoded with `base64 -i certificate.p12` |
| `DEVELOPER_ID_P12_PASSWORD` | The password of that file |
| `NOTARY_APPLE_ID` | The Apple ID used to notarize |
| `NOTARY_TEAM_ID` | The team ID |
| `NOTARY_APP_PASSWORD` | An app-specific password |

Disk images made by CI have no window layout. For a release, package on your own Mac.
