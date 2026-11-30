# Mac / iPhone checkpoint — November 29, 2026

This checkpoint is for the next full iPhone build and tomorrow's device review.
It includes the PW sharing/import changes, launcher icons, menu/Power Hub and
calculator layout fixes, neutral guidance, work lists and private website source.
It is a testing checkpoint, not a public-release certification.

## Update the Mac safely

In the existing project, check git status and branch first. Preserve any Mac
changes or divergent commits; do not reset, clean or force-pull. The intended
upstream remains origin/master at jeremystevens33-ship-it/pipe_and_wire_clean.
When the Mac is clean and can fast-forward:

```bash
git pull --ff-only origin master
flutter pub get
flutter devices
```

Keep the Mac's working CocoaPods installation, Podfile and Podfile.lock. Use
that installation if pod resolution is needed; no blanket toolchain upgrade.
BUILD_COMPATIBILITY.md records the sensors_plus 7.1.1 / iOS 15 baseline.

Perform a full build/run on the connected iPhone using Xcode, Android Studio,
or flutter run with its actual device ID. Hot reload cannot apply AppDelegate,
Info.plist, document-icon or launcher-icon changes. Windows cannot compile or
verify the native iPhone code, signing or system document association.

## Tomorrow's short device check

1. Check the PW launcher icon (neutral black iPhone tile with a faint silver
   outer border), main-menu logo/Home return and bottom safe-area clearance.
2. Save/name a Rack project, close/reopen it, share its .pw file from the iPhone
   to Android, and compare geometry/measurements. Saved names should be reused;
   Rack and Box Layout export names no longer carry random ID suffixes.
3. Try a Box Layout .pw file from Files/email with the app closed and already
   running. Native iOS tap-to-open routing and a PW document badge are prepared
   in this checkpoint. Verify import confirmation/cancel; in-app PW Open remains
   available. Android external tap-to-open is still separate unfinished work.
4. Review Power Hub, Feet–Inch–Fraction's accepted display-first layout, Box
   Layout's original arrow/measurement legend and Pipe/Box Fill's visual spacing
   and revised neutral guidance. Triangle and Load Calculator keep their layouts.
5. Check iPhone PDF preview/share/printing and remaining microphone/sensor
   permissions when practical. These are separate from editable PW exchange.

Android → iPhone Box Layout transfer through Gmail/Yahoo and in-app import was
already phone-confirmed on the older iPhone build. The reverse sharing failures
in Yahoo/Gmail still need this rebuilt iPhone test; the native cache-lifetime
changes are hardening, not a previously confirmed fix.

## Windows verification

- 99 focused Flutter tests passed for menu/navigation, Power Hub/math, Box Layout,
  Rack naming/save/share, incoming-file routing, neutrals, keyboards and tips.
- 51 standalone motor calculation/rejection checks passed.
- 20 private-site authorization checks passed.
- App-source analysis: zero errors, 102 existing warnings, 417 style notices.
- Android native resources and full debug APK built successfully; the update was
  installed over the existing Moto app. Launcher PNG dimensions, adaptive safe
  areas and all 15 opaque iOS AppIcon sizes were validated.
- The earlier November 28 whole-suite run had 816 passed and 36 failed. That
  full suite has not been rerun or declared resolved by these focused checks;
  individual triage remains in RELEASE_WORK.md before public release.

The website is already privately deployed at https://pipeandwireapp.com.
Username is pipeandwire; use the password Jeremy set directly in Cloudflare.
The password is not in this repository. Source is website/site; store links,
email signup and media intake remain planned work in Website / YouTube.

Source, native resources, icon-generation scripts, tests and website source are
included. Generated build/website ZIP files, output/ and recording/ stay local.
Current lists: CURRENT_FINISH_LIST.md, COMPLETED_WORK.md and RELEASE_WORK.md.
