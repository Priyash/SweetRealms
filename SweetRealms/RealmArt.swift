import GameCore
import SpriteKit
import UIKit

/// Shared texture access and the shader that brings the painted realms to life.
@MainActor
enum RealmArt {
    private static var cache: [String: SKTexture] = [:]

    static func texture(_ name: String) -> SKTexture {
        if let texture = cache[name] { return texture }
        let texture = SKTexture(imageNamed: name)
        texture.filteringMode = .linear
        cache[name] = texture
        return texture
    }

    /// Every picture an effect, a lock, an obstacle or a special jewel can put on the board.
    static let boardArt: [String] = {
        var names: [String] = []
        for kind in GemKind.allCases { names += [kind.artName, "Chunk" + kind.artName + "1", "Chunk" + kind.artName + "2"] }
        for kind in BlockerKind.allCases { names.append(kind.artName) }
        for booster in Booster.allCases { names.append(booster.artName) }
        names += ["LockChain", "LockHoney", "LockIce", "LockVine"]
        names += ["ChunkHoney1", "ChunkIce1", "ChunkIce2", "ChunkOpal1", "ChunkOpal2", "ChunkStar1", "ChunkStone1", "ChunkStone2", "ChunkWood1"]
        names += LightFlow.art + CrystalPiece.heart.map(\.art) + CrystalPiece.prism.map(\.art)
        names += ["BloomCell", "BloomMote", "BloomBeam", "BloomSwirl", "BloomBurst", "BloomFall", "MagicFlare", "RocketRow", "RocketVertical", "ComboSurge", "ComboOverdrive", "ComboCrossBlast", "ComboColorStorm"] + (1...7).map { "FXJewel\($0)" }
        names += ["BoosterBomb", "HeartlightWrappedJewel", "OverdriveEmblem", "HeartlightOverdrive", "VFXHeartWave", "VFXRainbowRing", "VFXCandySplash1", "VFXCandySplash2", "FXSprinkle", "FXCandyDot", "FXCurl", "FXBubble", "MeteorRock", "ComboCrossBlast", "ComboColorStorm", "ChunkHeart1", "ChunkHeart2", "LightningRow", "LightningColumn", "RocketVertical", "StarCrystal", "SwirlOrb"]
        names += ["FXCrystalA", "FXCrystalB", "FXCrystalC", "FXArc", "FXBeam", "FXBolt", "FXGlow", "FXPetal", "FXRays", "FXSpark", "SurgeVortex"]
        names += ["SolidBeam", "SolidBolt1", "SolidBolt2", "SolidBolt3", "SolidRing", "SolidSpark"]
        names += ["VFXBloom", "VFXBurst", "VFXButterfly", "VFXPillar"]
        return names
    }()

    /// Reads and decodes them before the first move. Without this the first use of each booster
    /// loaded its pictures in the middle of its own animation, and the board stood still.
    static func warmUp() { SKTexture.preload(boardArt.map(texture)) {} }

    /// Only the outline in play stays in memory; each is 7 MB once decoded.
    static func releaseBoardPanels(except name: String) {
        cache = cache.filter { !$0.key.hasPrefix("BoardPanel") || $0.key == name }
    }

    /// Realm paintings are large; release them when neither the atlas nor a level needs them.
    static func releaseRealmTextures(except realms: Set<AtlasRealm> = []) {
        let kept = realms.map { "World" + $0.artName }
        cache = cache.filter { entry in
            !entry.key.hasPrefix("World") || entry.key.hasPrefix("WorldCloud") || kept.contains { entry.key.hasPrefix($0) }
        }
    }

    /// Mask channels: red = water, green = foliage (aurora on far planes), blue = light.
    /// `vitality` 0 renders a locked realm asleep in moonlight; 1 is fully restored.
    static func motionShader(mask: String, isFarPlane: Bool, vitality: Float, motion: Bool, isLava: Bool = false) -> SKShader {
        let shader = SKShader(source: motionSource)
        shader.uniforms = [
            SKUniform(name: "u_mask", texture: texture(mask)),
            SKUniform(name: "u_motion", float: motion ? 1 : 0),
            SKUniform(name: "u_far", float: isFarPlane ? 1 : 0),
            SKUniform(name: "u_vitality", float: vitality),
            SKUniform(name: "u_lava", float: isLava ? 1 : 0)
        ]
        return shader
    }

    static let motionSource = """
    float sr_hash(vec2 p) {
        return fract(sin(dot(p, vec2(41.31, 289.17))) * 43758.5453);
    }
    float sr_noise(vec2 p) {
        vec2 i = floor(p);
        vec2 f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        float a = mix(sr_hash(i), sr_hash(i + vec2(1.0, 0.0)), f.x);
        float b = mix(sr_hash(i + vec2(0.0, 1.0)), sr_hash(i + vec2(1.0, 1.0)), f.x);
        return mix(a, b, f.y);
    }
    void main() {
        vec2 uv = v_tex_coord;
        vec4 mask = texture2D(u_mask, uv);
        float t = u_time * u_motion;
        float falling = smoothstep(0.50, 0.85, mask.r);
        float lake = mask.r * (1.0 - falling);
        float sway = sin(t * 1.25 + uv.x * 17.0 + uv.y * 11.0) + 0.5 * sin(t * 2.3 + uv.x * 41.0);
        vec2 p = uv;
        p.x += mask.g * sway * mix(0.0021, 0.0065, u_far);
        p.y += mask.g * sin(t * 0.9 + uv.x * 13.0) * mix(0.0010, 0.0060, u_far);
        p.x += lake * 0.0042 * sin(uv.y * 210.0 + t * 2.4) + falling * 0.0011 * sin(uv.y * 60.0 + t * 9.0);
        vec4 color = texture2D(u_texture, p);
        // Atmospheric perspective: distance softens detail before anything else.
        vec2 soft = vec2(0.0015, 0.0014) * u_far;
        vec4 around = texture2D(u_texture, p + soft) + texture2D(u_texture, p - soft)
            + texture2D(u_texture, p + vec2(soft.x, -soft.y)) + texture2D(u_texture, p + vec2(-soft.x, soft.y));
        color = mix(color, color * 0.24 + around * 0.19, u_far);
        // Lava is thick: it runs at a third of the speed, in broader streams.
        float run = t * mix(1.0, 0.34, u_lava);
        float streak = sr_noise(vec2(uv.x * mix(150.0, 84.0, u_lava), uv.y * 9.0 + run * 1.9));
        float foam = sr_noise(vec2(uv.x * mix(64.0, 38.0, u_lava), uv.y * 24.0 + run * 3.1));
        float water = smoothstep(0.52, 0.95, streak) * 0.62 + smoothstep(0.62, 0.98, foam) * 0.38;
        color.rgb += falling * color.a * (water - 0.12) * mix(vec3(0.42, 0.66, 0.70), vec3(0.95, 0.62, 0.16), u_lava);
        float ripple = pow(max(0.0, sin(uv.y * 190.0 + 5.0 * sr_noise(uv * 26.0 + vec2(t * 0.5, 0.0)) + t * 1.7)), 14.0);
        color.rgb += lake * color.a * ripple * vec3(0.62, 0.90, 1.0);
        float flicker = 0.5 + 0.5 * sin(t * 1.8 + uv.x * 31.0 + uv.y * 17.0);
        float sweep = pow(max(0.0, sin((uv.x * 1.4 + uv.y) * 6.0 - t * 0.85)), 26.0);
        color.rgb += mask.b * color.rgb * (0.26 * flicker + 0.55 * sweep) * u_vitality;
        color.rgb += u_far * mask.g * color.a * (0.30 + 0.30 * sin(t * 0.7 + uv.x * 9.0)) * vec3(0.10, 0.62, 0.46);
        float grey = dot(color.rgb, vec3(0.30, 0.55, 0.15));
        vec3 asleep = mix(color.rgb, vec3(grey) * vec3(0.62, 0.66, 1.04), 0.55) * 0.74;
        color.rgb = mix(asleep, color.rgb, u_vitality);
        // ...then lowers contrast and saturation towards the colour of the air.
        float air = dot(color.rgb, vec3(0.30, 0.55, 0.15));
        vec3 hazy = mix(vec3(air), color.rgb, 0.88) * 0.91 + vec3(0.045, 0.060, 0.080) * color.a;
        color.rgb = mix(color.rgb, hazy, u_far);
        // Far planes are alpha-masked, so the moving sky and horizon show above and below them.
        float edge = mix(1.0, (1.0 - smoothstep(0.60, 0.80, uv.y)) * smoothstep(0.0, 0.10, uv.y), u_far);
        gl_FragColor = vec4(min(color.rgb, vec3(color.a)), color.a) * v_color_mix.a * edge;
    }
    """

    // MARK: Particles

    enum Ambience { case petals, glints, embers, fireflies, snow, bubbles }

    static func ambience(_ kind: Ambience, area: CGSize) -> SKEmitterNode {
        let emitter = SKEmitterNode()
        emitter.particlePositionRange = CGVector(dx: area.width, dy: area.height)
        emitter.particleBlendMode = kind == .petals || kind == .snow ? .alpha : .add
        emitter.particleAlphaSequence = SKKeyframeSequence(
            keyframeValues: [NSNumber(value: 0), NSNumber(value: 0.95), NSNumber(value: 0.8), NSNumber(value: 0)],
            times: [0, 0.18, 0.72, 1])
        switch kind {
        case .petals:
            emitter.particleTexture = texture("FXPetal")
            emitter.particleBirthRate = 3.2
            emitter.particleLifetime = 9
            emitter.particleLifetimeRange = 3
            emitter.particleSpeed = 26
            emitter.particleSpeedRange = 14
            emitter.emissionAngle = -.pi * 0.62
            emitter.emissionAngleRange = 0.7
            emitter.xAcceleration = -3
            emitter.particleRotationRange = .pi * 2
            emitter.particleRotationSpeed = 1.1
            emitter.particleScale = 0.15
            emitter.particleScaleRange = 0.08
        case .snow:
            let flake = texture("MagicFlake1")
            emitter.particleTexture = flake
            emitter.particleBirthRate = 9
            emitter.particleLifetime = 10
            emitter.particleLifetimeRange = 3
            emitter.particleSpeed = 30
            emitter.particleSpeedRange = 16
            emitter.emissionAngle = -.pi * 0.56
            emitter.emissionAngleRange = 0.5
            emitter.xAcceleration = 1.6
            emitter.particleRotationRange = .pi * 2
            emitter.particleRotationSpeed = 0.7
            emitter.particleScale = 6 / max(1, flake.size().height)
            emitter.particleScaleRange = 5 / max(1, flake.size().height)
        case .bubbles:
            let bubble = texture("FXBubble")
            emitter.particleTexture = bubble
            emitter.particleBlendMode = .alpha
            emitter.particleBirthRate = 5
            emitter.particleLifetime = 11
            emitter.particleLifetimeRange = 4
            emitter.particleSpeed = 34
            emitter.particleSpeedRange = 20
            emitter.emissionAngle = .pi / 2
            emitter.emissionAngleRange = 0.35
            emitter.particleScale = 11 / max(1, bubble.size().height)
            emitter.particleScaleRange = 10 / max(1, bubble.size().height)
        case .glints:
            emitter.particleTexture = texture("FXSpark")
            emitter.particleBirthRate = 7
            emitter.particleLifetime = 3.2
            emitter.particleLifetimeRange = 1.6
            emitter.particleSpeed = 9
            emitter.particleSpeedRange = 8
            emitter.emissionAngle = .pi / 2
            emitter.emissionAngleRange = 1.2
            emitter.particleScale = 0.17
            emitter.particleScaleRange = 0.12
            emitter.particleColor = UIColor(red: 0.62, green: 0.86, blue: 1, alpha: 1)
            emitter.particleColorBlendFactor = 1
        case .embers:
            emitter.particleTexture = texture("FXGlow")
            emitter.particleBirthRate = 6
            emitter.particleLifetime = 6
            emitter.particleLifetimeRange = 2
            emitter.particleSpeed = 20
            emitter.particleSpeedRange = 10
            emitter.emissionAngle = .pi / 2
            emitter.emissionAngleRange = 0.9
            emitter.particleScale = 0.045
            emitter.particleScaleRange = 0.03
            emitter.particleColor = UIColor(red: 1, green: 0.82, blue: 0.42, alpha: 1)
            emitter.particleColorBlendFactor = 1
        case .fireflies:
            emitter.particleTexture = texture("FXGlow")
            emitter.particleBirthRate = 4
            emitter.particleLifetime = 5
            emitter.particleLifetimeRange = 2
            emitter.particleSpeed = 14
            emitter.particleSpeedRange = 12
            emitter.emissionAngleRange = .pi * 2
            emitter.particleScale = 0.055
            emitter.particleScaleRange = 0.03
            emitter.particleColor = UIColor(red: 0.86, green: 1, blue: 0.42, alpha: 1)
            emitter.particleColorBlendFactor = 1
        }
        return emitter
    }

    static func ambiences(for realm: AtlasRealm) -> [Ambience] {
        switch realm {
        case .emerald: return [.petals, .fireflies]
        case .crystal: return [.snow, .glints]
        case .celestial: return [.embers, .glints]
        case .sapphire: return [.bubbles, .glints]
        case .ember: return [.embers]
        }
    }

    /// A flapping butterfly that wanders on a closed loop.
    static func butterfly(tint: UIColor, loop size: CGSize, duration: TimeInterval, motion: Bool) -> SKNode {
        let node = SKNode()
        for side in [CGFloat(1), -1] {
            let wing = SKSpriteNode(texture: texture("FXWing"))
            wing.size = CGSize(width: 11, height: 12)
            wing.anchorPoint = CGPoint(x: 0, y: 0.4)
            wing.xScale = side
            wing.color = tint
            wing.colorBlendFactor = 0.75
            node.addChild(wing)
            guard motion else { continue }
            wing.run(.repeatForever(.sequence([
                .scaleX(to: side * 0.25, duration: 0.11), .scaleX(to: side, duration: 0.13)
            ])))
        }
        guard motion else { return node }
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addCurve(to: CGPoint(x: size.width, y: size.height * 0.4),
                      control1: CGPoint(x: size.width * 0.2, y: size.height), control2: CGPoint(x: size.width * 0.8, y: size.height))
        path.addCurve(to: .zero, control1: CGPoint(x: size.width * 1.1, y: -size.height * 0.5),
                      control2: CGPoint(x: -size.width * 0.2, y: -size.height * 0.7))
        node.run(.repeatForever(.follow(path, asOffset: true, orientToPath: false, duration: duration)))
        return node
    }
}

/// Adds a far plane, a land plane and ambience for one realm to `parent`.
@MainActor
struct RealmPlanes {
    let far: SKSpriteNode
    let land: SKSpriteNode

    init(realm: AtlasRealm, vitality: Float, motion: Bool) {
        let name = "World" + realm.artName
        far = SKSpriteNode(texture: RealmArt.texture(name + "Far"))
        land = SKSpriteNode(texture: RealmArt.texture(name + "Land"))
        far.shader = RealmArt.motionShader(mask: name + "FarMotion", isFarPlane: true, vitality: vitality, motion: motion)
        land.shader = RealmArt.motionShader(mask: name + "LandMotion", isFarPlane: false, vitality: vitality, motion: motion, isLava: realm == .ember)
    }
}
