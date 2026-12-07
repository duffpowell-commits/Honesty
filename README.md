# Slop Wars engine comparison fixture

This newly authored synthetic scene tests a button activated by Enter, a one-bone rig carrying a procedural cyan cube, and a save written by Godot 4.7.2 and read by 4.8 RC2. Both versions run on the same hosted Linux runner using software OpenGL. The test samples the center pixel before and after the bone moves. The job fails if the image, bone attachment, button or save check fails.

The workflow verifies the official Godot Linux release archive against its pinned SHA-256 before executing it. The repository contains only the fixture and CI instructions. Results apply to these exercised engine APIs. The full game, production assets, Web export, mobile performance and human play are outside this test.
