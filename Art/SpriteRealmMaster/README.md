# Approved SpriteRealm Master — inventory and integration contract

This directory records the production extraction contract for the artwork supplied on 2026-12-23.

- 20 individual UI components extracted from the 724×543 transparent UI sheet.
- 6 individual gem sprites extracted from the 1536×1024 transparent gem sheet.
- Eight original reference boards retained unchanged in the delivered asset archive.
- Combined 4096×4096 RGBA atlas master, plus separate UI and Gem master atlases.
- TexturePacker-style JSON frame metadata, source crop coordinates, native output sizes and SHA-256 checksums are included in the archive.

## Fidelity rules

No redraw, recolour, restyling, filtering or resampling. Source crops retain the supplied art pixels and alpha. The 4096×4096 master is a packing canvas; it does not imply that the source sheets themselves are 4K. The 20 UI sprites and 6 gems remain independently addressable.

## Runtime installation

The Xcode package contains six gem imagesets with the existing asset names consumed by GameScene.swift and twenty new UI image sets. Use the included Install_Xcode_Assets.sh script to copy them into SweetRealms/Assets.xcassets. Review the app in the iPhone simulator before release.

The master PNGs, individual sprites, original source boards and Xcode imagesets are delivered in the downloadable asset archive. This README and the inventory below are the repository-side asset contract.
