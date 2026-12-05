# Timeworks (working title)

A 3D adventure sandbox for Android, built in Godot 4.7.2. You crash-land in the Stone Age as a time traveller, teach a tribe, and climb through the ages to rockets.

## Getting the latest build

Every push to `main` runs the tests and builds a debug APK. On your phone, open the **Releases** page of this repository, open **Latest build**, tap `timeworks.apk`, and install it. (The first time, Android asks you to allow installs from your browser.)

## Running the tests

```
godot --headless --import
godot --headless --script res://tests/run_tests.gd
godot --headless --script res://tests/smoke_main.gd
```

## Layout

- `scripts/` game code (input, player, camera, ui, world)
- `scenes/` scenes
- `tests/` headless tests and the smoke run
- `docs/superpowers/plans/` build plans per stage
