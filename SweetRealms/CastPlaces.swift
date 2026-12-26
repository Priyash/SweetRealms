import CoreGraphics

/// How large every pose is next to the idle pose of the same character (1 is its height), where its feet stand in the
/// picture, and where its painted magic hangs. Written by Tools/Assets/realm_kit/cast; do not edit by hand.
enum CastPlaces {
    struct Place { let size: CGSize, foot: CGPoint, aura: CGRect? }
    static let poses: [String: Place] = [
        "OakIdle": Place(size: CGSize(width: 1.0033, height: 1.0187), foot: CGPoint(x: 0.5102, y: 0.0092), aura: nil),
        "OakMagic": Place(size: CGSize(width: 1.1127, height: 0.9740), foot: CGPoint(x: 0.4999, y: 0.0096), aura: CGRect(x: 0.6769, y: 0.6966, width: 0.3339, height: 0.3267)),
        "OakCheer": Place(size: CGSize(width: 1.0700, height: 0.9940), foot: CGPoint(x: 0.4865, y: 0.0094), aura: nil),
        "FrostIdle": Place(size: CGSize(width: 0.7843, height: 1.0146), foot: CGPoint(x: 0.4862, y: 0.0092), aura: nil),
        "FrostMagic": Place(size: CGSize(width: 0.9555, height: 0.9934), foot: CGPoint(x: 0.4453, y: 0.0094), aura: CGRect(x: 0.6562, y: 0.7602, width: 0.3535, height: 0.2438)),
        "FrostCheer": Place(size: CGSize(width: 0.9343, height: 0.9847), foot: CGPoint(x: 0.5196, y: 0.0094), aura: nil),
        "SolIdle": Place(size: CGSize(width: 0.7423, height: 1.0146), foot: CGPoint(x: 0.5461, y: 0.0092), aura: nil),
        "SolMagic": Place(size: CGSize(width: 1.0200, height: 0.9694), foot: CGPoint(x: 0.5012, y: 0.0096), aura: CGRect(x: 0.6175, y: 0.6573, width: 0.4282, height: 0.3853)),
        "SolCheer": Place(size: CGSize(width: 1.0819, height: 1.0007), foot: CGPoint(x: 0.5092, y: 0.0093), aura: nil),
        "SparkIdle": Place(size: CGSize(width: 0.9900, height: 1.0200), foot: CGPoint(x: 0.4976, y: 0.0105), aura: nil),
        "SparkBlink": Place(size: CGSize(width: 0.9636, height: 0.9907), foot: CGPoint(x: 0.5005, y: 0.0108), aura: nil),
        "SparkCrouch": Place(size: CGSize(width: 1.1335, height: 1.0100), foot: CGPoint(x: 0.4986, y: 0.0106), aura: nil),
        "SparkCast": Place(size: CGSize(width: 1.1649, height: 1.0071), foot: CGPoint(x: 0.4134, y: 0.0106), aura: CGRect(x: 0.6669, y: 0.7111, width: 0.2661, height: 0.2979)),
        "SparkLeap": Place(size: CGSize(width: 1.1028, height: 0.9222), foot: CGPoint(x: 0.4952, y: 0.0116), aura: nil),
        "SparkLand": Place(size: CGSize(width: 1.1113, height: 0.9879), foot: CGPoint(x: 0.4696, y: 0.0260), aura: nil),
        "SparkCheer": Place(size: CGSize(width: 0.9964, height: 1.0821), foot: CGPoint(x: 0.4987, y: 0.0099), aura: nil),
        "SparkRoll": Place(size: CGSize(width: 1.2705, height: 0.8344), foot: CGPoint(x: 0.5004, y: 0.0128), aura: nil),
        "WizardIdle": Place(size: CGSize(width: 1.0169, height: 1.0205), foot: CGPoint(x: 0.5399, y: 0.0101), aura: nil),
        "WizardCast": Place(size: CGSize(width: 1.5579, height: 1.0682), foot: CGPoint(x: 0.4681, y: 0.0103), aura: CGRect(x: 0.6772, y: 0.3535, width: 0.4819, height: 0.7049)),
        "WizardCheer": Place(size: CGSize(width: 1.1122, height: 0.9326), foot: CGPoint(x: 0.5020, y: 0.0110), aura: nil),
        "PetalIdle": Place(size: CGSize(width: 1.0325, height: 1.0207), foot: CGPoint(x: 0.5220, y: 0.0116), aura: nil),
        "PetalCheer": Place(size: CGSize(width: 1.2062, height: 0.9305), foot: CGPoint(x: 0.5112, y: 0.0127), aura: nil),
        "PetalSleep": Place(size: CGSize(width: 1.2557, height: 0.9231), foot: CGPoint(x: 0.4938, y: 0.0000), aura: nil),
        "NovaIdle": Place(size: CGSize(width: 0.8836, height: 1.0196), foot: CGPoint(x: 0.5355, y: 0.0110), aura: nil),
        "NovaCast": Place(size: CGSize(width: 1.0407, height: 1.0238), foot: CGPoint(x: 0.5019, y: 0.0096), aura: nil),
        "NovaCheer": Place(size: CGSize(width: 1.1978, height: 0.9888), foot: CGPoint(x: 0.4682, y: 0.0106), aura: nil),
        "SkyeIdle": Place(size: CGSize(width: 0.9842, height: 1.0233), foot: CGPoint(x: 0.5479, y: 0.0130), aura: nil),
        "SkyeFly": Place(size: CGSize(width: 1.5827, height: 1.0898), foot: CGPoint(x: 0.4823, y: 0.0114), aura: nil),
        "SkyeCheer": Place(size: CGSize(width: 1.3175, height: 1.0632), foot: CGPoint(x: 0.4405, y: 0.0117), aura: nil),
        "PipIdle": Place(size: CGSize(width: 1.3839, height: 1.0231), foot: CGPoint(x: 0.5202, y: 0.0121), aura: nil),
        "PipFire": Place(size: CGSize(width: 1.9819, height: 1.0280), foot: CGPoint(x: 0.3835, y: 0.0120), aura: CGRect(x: 0.6779, y: 0.2853, width: 0.3533, height: 0.6747)),
        "PipFly": Place(size: CGSize(width: 1.6557, height: 1.0329), foot: CGPoint(x: 0.4815, y: 0.1268), aura: nil),
        "HootIdle": Place(size: CGSize(width: 1.0274, height: 1.0226), foot: CGPoint(x: 0.5316, y: 0.0110), aura: nil),
        "HootFly": Place(size: CGSize(width: 1.7768, height: 1.0604), foot: CGPoint(x: 0.5024, y: 0.0106), aura: nil),
        "HootCheer": Place(size: CGSize(width: 1.1604, height: 1.0556), foot: CGPoint(x: 0.4960, y: 0.0107), aura: nil),
    ]
}
