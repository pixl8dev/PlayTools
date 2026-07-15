# Building patched PlayTools (Mac Catalyst)

PlayCover loads `~/Library/Frameworks/PlayTools.framework` as **Mac Catalyst**.
AKInterface is a **native macOS** AppKit bundle embedded under `PlugIns/`.

## Patch

- When **keymapping is off**, `prefersPointerLocked` is passed through to the app
  (fixes Minecraft native mouse lock).
- When **keymapping is on**, behavior is unchanged (always unlocked for touch mapping).
- `keymapping` is `@objc` so ObjC can read it.

## Build (two targets)

```bash
# 1) PlayTools (Mac Catalyst)
xcodebuild build \
  -project PlayTools.xcodeproj \
  -scheme PlayToolsOnly \
  -configuration Release \
  -destination 'platform=macOS,variant=Mac Catalyst,arch=arm64' \
  CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES ARCHS=arm64

# 2) AKInterface (macOS)
xcodebuild build \
  -project PlayTools.xcodeproj \
  -scheme AKInterfaceOnly \
  -configuration Release \
  -sdk macosx \
  CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES ARCHS=arm64
```

Copy the Catalyst `PlayTools.framework` to `~/Library/Frameworks/`, put
`AKInterface.bundle` into `Versions/A/PlugIns/`, then:

```bash
codesign --force --deep --sign - ~/Library/Frameworks/PlayTools.framework
# re-sign Minecraft IPA app after plugin copy
xattr -cr ~/Library/Containers/io.playcover.PlayCover/Applications/com.mojang.minecraftpe.app
codesign --force --deep --sign - ~/Library/Containers/io.playcover.PlayCover/Applications/com.mojang.minecraftpe.app
```

For native Minecraft mouse/keyboard: PlayCover app settings → **Keymapping off**,
**Disable built-in mouse off**.
