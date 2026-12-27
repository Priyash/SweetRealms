// Written by Tools/Assets/gem_render/heart.py. Do not edit by hand.

/// One piece of a cut stone: its picture and its place in the whole, as shares of the stone's side, from its middle.
struct CrystalPiece {
    let art: String, x: Double, y: Double, wide: Double, tall: Double

    static let heart: [CrystalPiece] = [
        .init(art: "HeartCrystalPiece1", x: -0.1455, y: 0.1045, wide: 0.2461, tall: 0.2461),
        .init(art: "HeartCrystalPiece2", x: 0.3540, y: 0.1792, wide: 0.2100, tall: 0.2979),
        .init(art: "HeartCrystalPiece3", x: 0.0059, y: -0.2939, wide: 0.2852, tall: 0.2812),
        .init(art: "HeartCrystalPiece4", x: -0.3071, y: -0.0215, wide: 0.2705, tall: 0.2402),
        .init(art: "HeartCrystalPiece5", x: 0.2227, y: 0.2842, wide: 0.2988, tall: 0.2070),
        .init(art: "HeartCrystalPiece6", x: -0.0132, y: -0.0327, wide: 0.2549, tall: 0.2646),
        .init(art: "HeartCrystalPiece7", x: 0.1792, y: -0.1396, wide: 0.2725, tall: 0.2598),
        .init(art: "HeartCrystalPiece8", x: -0.2163, y: 0.2930, wide: 0.3057, tall: 0.1895),
        .init(art: "HeartCrystalPiece9", x: 0.1401, y: 0.1016, wide: 0.2588, tall: 0.2480),
        .init(art: "HeartCrystalPiece10", x: 0.0054, y: 0.2246, wide: 0.2529, tall: 0.2676),
        .init(art: "HeartCrystalPiece11", x: -0.3447, y: 0.1880, wide: 0.2266, tall: 0.2861),
        .init(art: "HeartCrystalPiece12", x: 0.3052, y: 0.0054, wide: 0.2646, tall: 0.2627),
        .init(art: "HeartCrystalPiece13", x: -0.1650, y: -0.1465, wide: 0.2637, tall: 0.2676)
    ]
    static let prism: [CrystalPiece] = [
        .init(art: "RainbowCrystalPiece1", x: -0.0088, y: 0.1245, wide: 0.1758, tall: 0.2178),
        .init(art: "RainbowCrystalPiece2", x: -0.0713, y: -0.1792, wide: 0.1953, tall: 0.2295),
        .init(art: "RainbowCrystalPiece3", x: -0.0957, y: 0.2778, wide: 0.2148, tall: 0.1982),
        .init(art: "RainbowCrystalPiece4", x: 0.0791, y: -0.0405, wide: 0.2266, tall: 0.2021),
        .init(art: "RainbowCrystalPiece5", x: 0.0093, y: 0.3618, wide: 0.2373, tall: 0.2373),
        .init(art: "RainbowCrystalPiece6", x: -0.0078, y: -0.3667, wide: 0.2051, tall: 0.2100),
        .init(art: "RainbowCrystalPiece7", x: -0.1055, y: 0.0029, wide: 0.2012, tall: 0.1914),
        .init(art: "RainbowCrystalPiece8", x: 0.1172, y: 0.2505, wide: 0.2285, tall: 0.2158),
        .init(art: "RainbowCrystalPiece9", x: -0.1528, y: 0.1494, wide: 0.1553, tall: 0.2031),
        .init(art: "RainbowCrystalPiece10", x: 0.0596, y: -0.2383, wide: 0.1934, tall: 0.2090),
        .init(art: "RainbowCrystalPiece11", x: 0.1479, y: 0.0928, wide: 0.1650, tall: 0.2129)
    ]
}
