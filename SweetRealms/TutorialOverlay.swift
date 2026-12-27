import SwiftUI

private struct TutorialStep: Identifiable {
    let id: Int
    let symbol: String
    let accent: Color
    let title: String
    let detail: String
}

struct TutorialOverlay: View {
    let onComplete: () -> Void
    @State private var stepIndex = 0

    private let steps = [
        TutorialStep(
            id: 0,
            symbol: "hand.point.up.left.fill",
            accent: Color(red: 1, green: 0.48, blue: 0.68),
            title: "Try the glowing swap",
            detail: "The two glowing jewels on the board show a legal move. Drag from one jewel to the next to make your first match."
        ),
        TutorialStep(
            id: 1,
            symbol: "sparkles",
            accent: Color(red: 0.50, green: 0.76, blue: 1),
            title: "Create powerful jewels",
            detail: "Four in a row creates a line blast, five creates a prism, and a T or L match creates a bomb. Special jewels can combine their powers."
        ),
        TutorialStep(
            id: 2,
            symbol: "crown.fill",
            accent: Color(red: 1, green: 0.78, blue: 0.32),
            title: "Restore each realm",
            detail: "Keep your goals and moves in view. Match beside obstacles to clear them; each kind has its own trick. Boosters are there to help, and every level can be won without them."
        )
    ]

    private var currentStep: TutorialStep { steps[stepIndex] }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                CastView(.wizard, act: .magic, moment: stepIndex, arrives: true, plenty: 14, room: 0.45).frame(width: 84, height: 78).padding(.leading, -8).padding(.vertical, -10)
                Image(systemName: currentStep.symbol)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(currentStep.accent)
                    .frame(width: 46, height: 46)
                    .background(currentStep.accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(currentStep.accent.opacity(0.4), lineWidth: 1)
                    )

                VStack(alignment: .leading, spacing: 3) {
                    Text("REALM GUIDE · STEP \(stepIndex + 1) OF \(steps.count)")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(.white.opacity(0.58))
                    Text(currentStep.title)
                        .font(.system(.headline, design: .rounded).bold())
                        .foregroundStyle(.white)
                        .accessibilityIdentifier("tutorial.step.title")
                }

                Spacer(minLength: 4)

                Button(action: onComplete) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(.white.opacity(0.72))
                        .frame(width: 34, height: 34)
                        .background(.white.opacity(0.09), in: Circle())
                }
                .accessibilityLabel("Close realm guide")
                .accessibilityIdentifier("tutorial.close")
            }

            Text(currentStep.detail)
                .font(.system(.subheadline, design: .rounded))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(.white.opacity(0.78))
                .accessibilityIdentifier("tutorial.step.detail")

            HStack(spacing: 6) {
                ForEach(steps.indices, id: \.self) { index in
                    Capsule()
                        .fill(index == stepIndex ? currentStep.accent : Color.white.opacity(0.20))
                        .frame(width: index == stepIndex ? 22 : 7, height: 6)
                }

                Spacer()

                Button {
                    if stepIndex == steps.count - 1 {
                        onComplete()
                    } else {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            stepIndex += 1
                        }
                    }
                } label: {
                    HStack(spacing: 7) {
                        Text(stepIndex == steps.count - 1 ? "LET'S PLAY" : "NEXT TIP")
                        Image(systemName: stepIndex == steps.count - 1 ? "arrow.right" : "chevron.right")
                    }
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(Color(red: 0.12, green: 0.10, blue: 0.27))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        LinearGradient(
                            colors: [currentStep.accent, Color(red: 0.78, green: 0.78, blue: 1)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: Capsule()
                    )
                }
                .accessibilityIdentifier("tutorial.continue")
            }

            Button("SKIP GUIDE", action: onComplete)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(.white.opacity(0.48))
                .accessibilityIdentifier("tutorial.skip")
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [Color(red: 0.22, green: 0.16, blue: 0.45),
                         Color(red: 0.10, green: 0.12, blue: 0.30)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(
                    LinearGradient(
                        colors: [currentStep.accent.opacity(0.65), .white.opacity(0.10)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: currentStep.accent.opacity(0.12), radius: 14, y: 5)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tutorial.card")
    }
}
