import SwiftUI

/// Lightweight, deterministic ambience for the living Realm Atlas.
/// The field is intentionally decorative: it never participates in hit testing
/// and uses a bounded particle count so the scrolling map remains responsive.
struct AtlasAmbientParticleField: View {
    let tint: Color
    let realmNumber: Int
    let reducedMotion: Bool

    private let particleCount = 24

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reducedMotion)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                guard size.width > 0, size.height > 0 else { return }

                for index in 0..<particleCount {
                    let seed = Double(index * 37 + realmNumber * 19)
                    let speed = 0.018 + Double(index % 5) * 0.006
                    let phase = (seed * 0.137).truncatingRemainder(dividingBy: 1)
                    let progress = reducedMotion ? phase : (phase + time * speed).truncatingRemainder(dividingBy: 1)
                    let drift = reducedMotion ? 0.0 : sin(time * 0.42 + seed) * 0.018
                    let xUnit = (0.08 + (seed * 0.61803398875).truncatingRemainder(dividingBy: 0.84) + drift)
                        .truncatingRemainder(dividingBy: 1)
                    let yUnit = progress
                    let x = CGFloat(xUnit) * size.width
                    let y = CGFloat(yUnit) * size.height
                    let twinkle = reducedMotion ? 0.42 : 0.22 + 0.58 * (0.5 + 0.5 * sin(time * 1.7 + seed))
                    let isPetal = index.isMultiple(of: 4)
                    let diameter = CGFloat(isPetal ? 4.2 : (index.isMultiple(of: 7) ? 3.2 : 1.8))
                    let rect = CGRect(x: x, y: y, width: diameter, height: diameter * (isPetal ? 1.55 : 1))
                    let colour: Color = isPetal
                        ? Color(red: 1, green: 0.56, blue: 0.78)
                        : (index.isMultiple(of: 3) ? Color.white : tint)
                    var particle = context
                    if isPetal && !reducedMotion {
                        particle.translateBy(x: x + diameter / 2, y: y + diameter / 2)
                        particle.rotate(by: Angle(radians: sin(time * 0.7 + seed) * 0.8))
                        let petal = Path(ellipseIn: CGRect(x: -diameter / 2, y: -diameter * 0.78,
                                                          width: diameter, height: diameter * 1.56))
                        particle.fill(petal, with: .color(colour.opacity(twinkle)))
                    } else {
                        particle.fill(Path(ellipseIn: rect), with: .color(colour.opacity(twinkle)))
                        if index.isMultiple(of: 7) {
                            particle.addFilter(.blur(radius: 3))
                            particle.fill(Path(ellipseIn: rect.insetBy(dx: -2, dy: -2)),
                                          with: .color(colour.opacity(twinkle * 0.32)))
                        }
                    }
                }

                // A few moving water glints travel downward through the waterfalls.
                for index in 0..<7 {
                    let seed = Double(index * 13 + realmNumber * 7)
                    let progress = reducedMotion
                        ? seed.truncatingRemainder(dividingBy: 1)
                        : (seed * 0.19 + time * 0.11).truncatingRemainder(dividingBy: 1)
                    let x = size.width * (0.18 + CGFloat(index) * 0.105)
                    let y = size.height * CGFloat(progress)
                    let glint = CGRect(x: x, y: y, width: 2, height: 13 + CGFloat(index % 3) * 4)
                    context.fill(Path(roundedRect: glint, cornerRadius: 1),
                                 with: .color(Color(red: 0.62, green: 0.96, blue: 1).opacity(0.16)))
                }
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
