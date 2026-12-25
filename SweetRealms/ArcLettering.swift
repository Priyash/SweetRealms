import SwiftUI

/// Letters set along the curve of a ribbon. They pop in from the middle, and hop on every beat.
struct ArcLettering: View {
    let text: String
    let size: CGFloat
    /// How far the middle stands above the ends.
    var rise: CGFloat = 0
    var beat = 0
    var isShown = true
    var isCalm = false
    var rim = Color(red: 0.24, green: 0.03, blue: 0.30)
    var font: Font?
    @State private var arrived = false
    @State private var jump = false

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { index, letter in glyph(String(letter), at: index) }
        }
        .fixedSize()
        .shadow(color: .black.opacity(0.45), radius: size * 0.05, y: size * 0.06)
        .accessibilityElement(children: .ignore)
        .onAppear { arrived = isShown }
        .onChange(of: isShown) { _, shown in arrived = shown }
        .onChange(of: beat) { _, _ in
            guard !isCalm else { return }
            jump = true
            Task { try? await Task.sleep(for: .milliseconds(110)); jump = false }
        }
    }

    private func glyph(_ letter: String, at index: Int) -> some View {
        let isHere = arrived || isCalm, last = CGFloat(max(1, text.count - 1)), across = CGFloat(index) / last * 2 - 1
        let scale: CGFloat = isHere ? (jump ? 1.14 : 1) : 0.1
        let curve = across * across * rise, lift: CGFloat = isHere ? (jump ? -size * 0.10 : 0) : size * 0.5
        let lean = Double(across) * Double(rise / max(1, size)) * 26
        let pop = Animation.spring(response: 0.40, dampingFraction: 0.48).delay(Double(abs(across)) * 0.20)
        let hop = Animation.spring(response: 0.24, dampingFraction: 0.42).delay(Double(abs(across)) * 0.10)
        let face: Font = font ?? StoryFont.title(size)
        return Text(letter)
            .font(face)
            .foregroundStyle(Color(red: 1, green: 0.99, blue: 0.97))
            .shadow(color: rim, radius: 0, x: size * 0.028, y: 0)
            .shadow(color: rim, radius: 0, x: -size * 0.028, y: 0)
            .shadow(color: rim, radius: 0, x: 0, y: size * 0.050)
            .scaleEffect(scale)
            .rotationEffect(.degrees(lean))
            .offset(y: curve + lift)
            .opacity(isHere ? 1 : 0)
            .animation(pop, value: arrived)
            .animation(hop, value: jump)
    }
}
