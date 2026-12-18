import SwiftUI

private struct TutorialStep: Identifiable {
    let id: Int
    let symbol: String
    let title: String
    let detail: String
}

struct TutorialOverlay: View {
    let onComplete: () -> Void
    @State private var stepIndex = 0

    private let steps = [
        TutorialStep(
            id: 0,
            symbol: "hand.tap.fill",
            title: "Make your first match",
            detail: "Swap two neighbouring jewels to line up three or more of the same kind. A swap that makes no match returns to its place."
        ),
        TutorialStep(
            id: 1,
            symbol: "sparkles",
            title: "Create powerful jewels",
            detail: "Four in a row creates a line blast, five creates a prism, and a T or L match creates a bomb. Swapping special jewels combines their powers."
        ),
        TutorialStep(
            id: 2,
            symbol: "shield.lefthalf.filled",
            title: "Restore each realm",
            detail: "Watch your score, collection goals, crystal locks and moves. Clear beside a lock to damage it. Hammer, Prism and Shuffle are optional tools when a level needs a different approach."
        )
    ]

    private var currentStep: TutorialStep { steps[stepIndex] }

    var body: some View {
        ZStack {
            Color.black.opacity(0.76).ignoresSafeArea()

            VStack(spacing: 18) {
                Image(systemName: "crown.fill")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Color(red: 1, green: 0.78, blue: 0.32))

                Text("YOUR ADVENTURE BEGINS")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(2.2)
                    .foregroundStyle(.white.opacity(0.64))

                Image(systemName: currentStep.symbol)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color(red: 0.75, green: 0.78, blue: 1))
                    .frame(width: 76, height: 76)
                    .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 22))

                Text(currentStep.title)
                    .font(.system(.title2, design: .rounded).bold())
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier("tutorial.step.title")

                Text(currentStep.detail)
                    .font(.system(.body, design: .rounded))
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .foregroundStyle(.white.opacity(0.78))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("tutorial.step.detail")

                HStack(spacing: 8) {
                    ForEach(steps.indices, id: \.self) { index in
                        Capsule()
                            .fill(index == stepIndex ? Color.white : Color.white.opacity(0.24))
                            .frame(width: index == stepIndex ? 24 : 8, height: 7)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel("Step \(stepIndex + 1) of \(steps.count)")

                Button {
                    if stepIndex == steps.count - 1 {
                        onComplete()
                    } else {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            stepIndex += 1
                        }
                    }
                } label: {
                    Text(stepIndex == steps.count - 1 ? "START PLAYING" : "CONTINUE")
                        .font(.system(.headline, design: .rounded).bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.96, green: 0.42, blue: 0.68),
                                         Color(red: 0.52, green: 0.36, blue: 0.91)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: Capsule()
                        )
                        .foregroundStyle(.white)
                }
                .accessibilityIdentifier("tutorial.continue")

                Button("SKIP GUIDE", action: onComplete)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(.white.opacity(0.6))
                    .accessibilityIdentifier("tutorial.skip")
            }
            .padding(26)
            .frame(maxWidth: 420)
            .background(
                LinearGradient(
                    colors: [Color(red: 0.20, green: 0.15, blue: 0.42),
                             Color(red: 0.09, green: 0.11, blue: 0.29)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 30)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 30)
                    .stroke(.white.opacity(0.2), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.45), radius: 28, y: 14)
            .padding(24)
            .accessibilityIdentifier("tutorial.overlay")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityAddTraits(.isModal)
    }
}
