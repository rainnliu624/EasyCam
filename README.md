# EasyCam

A configurable first-person camera for Roblox: smoothed mouse look, head bob,
breathing, strafe and turn tilt, camera shake and wall collision. Four presets,
every setting changeable at runtime. Typed Luau, no dependencies.

```lua
local EasyCam = require(game.ReplicatedStorage.EasyCam)

EasyCam:Enable()
EasyCam:SetPreset("Parkour")
EasyCam:Set("Camera.MouseSensitivity", 0.2)
EasyCam:Tween("Camera.FieldOfView", 80, 0.5)
EasyCam:Shake(0.5, 0.8)
```

**Status:** 0.1.0, early. Desktop with a mouse only. Without a mouse, or in VR,
EasyCam warns and leaves Roblox's camera active. Preset values are still being tuned.

## Install

### Option 1: Download the model (recommended)

1. Download [EasyCam.rbxm](https://github.com/rainnliu624/EasyCam/releases/latest/download/EasyCam.rbxm)
   from the [latest release](https://github.com/rainnliu624/EasyCam/releases/latest).
2. Drag the file into Studio and put `EasyCam` in `ReplicatedStorage`.
3. To start the camera when players join, add a LocalScript to
   `StarterPlayer.StarterPlayerScripts`:

   ```lua
   require(game.ReplicatedStorage:WaitForChild("EasyCam")):Enable()
   ```

### Option 2: Rojo

Clone this repository and point your project at `default.project.json`, or build
the model yourself:

```sh
rojo build default.project.json -o EasyCam.rbxm
```

`bootstrap/EasyCamBootstrap.client.luau` is a ready-made start script that also
respects the `Enabled` setting.

### Project settings

Add a ModuleScript named `EasyCamConfig` next to `EasyCam` and return only what
you want to change. Updating EasyCam never touches it.

```lua
return {
	Camera = { FieldOfView = 70 },
	Bobbing = { Enabled = false },
}
```

## Methods

EasyCam runs on the client, and every script that requires it shares one camera.
Invalid names, types and out-of-range values error with the reason.

| Method | |
|---|---|
| `Enable()` | Take over the camera. Returns false on unsupported devices. |
| `Disable()` | Give the camera, mouse and zoom back to Roblox. Settings are kept. |
| `Get(path?)` | Read a setting, a group such as `"Camera"`, or everything. Tables are copies. |
| `Set(path, value)` | Change one setting. |
| `Configure(patch)` | Change several at once. Nothing changes if any part is invalid. |
| `Tween(path, value, seconds)` | Ease a number. Replaces an earlier tween on the same path. |
| `SetPreset(name)` | `"Horror"`, `"Tactical"`, `"Parkour"` or `"Exploration"`. |
| `RegisterProfile(name, patch)` | Create or replace a movement profile. Missing fields use Walk's defaults. |
| `SetProfile(name)` | Use one profile until `SetAutoProfile(true)`. |
| `SetAutoProfile(enabled)` | Choose Walk or Sprint by speed. |
| `Shake(intensity, seconds)` | Intensity 0 to 2, up to 30 seconds. Ignored while disabled. |
| `Reset()` | Back to the project's settings. Clears tweens, shakes and profiles made at runtime. |
| `Destroy()` | Disable and reset. |

## Settings

Distances are studs, angles are degrees and responses are per second (higher is faster).

| Setting | Default | |
|---|---|---|
| `Enabled`, `Debug` | true, false | Debug prints when EasyCam starts, stops and attaches |
| `Camera.FieldOfView` | 62 | |
| `Camera.MouseSensitivity` | 0.14 | Degrees per pixel of mouse movement |
| `Camera.PitchLimit` | 82 | |
| `Camera.StandingEyeOffset` | 0.12 | Added to the character's head height |
| `Smoothing.LookResponse` | 70 | 0 is immediate raw aim |
| `Smoothing.MaxLookLag` | 3 | Most the view can trail the mouse |
| `Smoothing.HeightResponse`, `ProfileResponse` | 11, 8 | |
| `Effects.Scale` | 1 | 0 removes all cosmetic motion |
| `Effects.MaxPosition`, `MaxRotation` | 0.16, 2.2 | Limits on all effects combined |
| `Tilt.Enabled`, `StrafeRoll`, `TurnRoll` | true, 0.65, 0.35 | |
| `Tilt.TurnInertia`, `Response` | 2, 12 | |
| `Bobbing.Enabled`, `Breathing.Enabled` | true, true | Amounts are set per profile |
| `Shake.Enabled`, `MaxShakes` | true, 12 | |
| `Collision.Enabled`, `Radius`, `Skin` | true, 0.22, 0.035 | |
| `Collision.RecoveryResponse`, `TeleportDistance` | 14, 10 | |
| `Collision.CollisionGroup` | `"Default"` | Must be registered |
| `Movement.AutoProfile`, `SprintSpeedThreshold` | true, 18 | |
| `Profiles.<name>` | Walk, Sprint | `Stride`, `Side`, `Lift`, `Pitch`, `Roll`, `BreathRate`, `Breath` |

`runtime/Schema.luau` holds the ranges and descriptions.

### Reduced motion

`EasyCam:Set("Effects.Scale", 0)` turns off all cosmetic motion and keeps look and
collision working. Presets never change it, so a player's choice survives.

## Behaviour to know about

- The cursor is locked while EasyCam is enabled. Call `Disable()` before showing a
  menu the player has to click, and `Enable()` afterwards.
- Do the same around cutscenes or anything else that drives the camera.
- The character is hidden from its own player; held tools stay visible.
- EasyCam never changes character speed or adds sprinting. It only reads speed.

## Development

```sh
rojo build dev.project.json -o build/EasyCamDev.rbxlx
```

This makes a place with the library and its tests. Press Play and the results are
printed to the Output window.

## License

[MIT](LICENSE)
