# Timeworks (working title)

A 3D adventure sandbox for Android, built in Godot 4.7.2. You crash-land in the Stone Age as a time traveller, teach a tribe, and climb through the ages to rockets.

## Getting the latest build

Every push to `main` runs the tests and builds a debug APK. On your phone, open the **Releases** page of this repository, open **Latest build**, tap `timeworks.apk`, and install it. (The first time, Android asks you to allow installs from your browser.)

## What's in the game

- Nine ages, Stone to Space. Each needs a new time machine part, the research behind it and a bigger tribe. The last part takes you home.
- An endless world with nine biomes, ore sites, ruins, time rifts and the creatures that guard them.
- Gathering, crafting, cooking, farming and nine skills to level 50. Melee weapons, bows and guns.
- Grid building, homes the tribe builds for itself, and planned "ghost" buildings that builders fill in.
- A tribe of up to 500 with jobs, food, happiness and quests. Sixty walk about at once; the rest work indoors.
- Machines, steam and electric power, conveyor belts and Satisfactory-style factories, and a rocket.
- A map, a compass, and a power core that always knows what to do next.

## Running the tests

```
godot --headless --import
godot --headless --script res://tests/run_tests.gd
godot --headless --script res://tests/smoke_main.gd
```

## Layout

- `scripts/` game code (input, player, camera, ui, world, items, build, village, progress, combat, audio)
- `scripts/look/` shaders, packed models and pixel effects
- `tools/` what the models and effects are made with (Blender, sculta, pixelfx)
- `scenes/` scenes
- `tests/` headless tests and the smoke run
- `docs/superpowers/plans/` build plans per stage
