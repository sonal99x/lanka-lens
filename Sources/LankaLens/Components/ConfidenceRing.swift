import SwiftUI

/// Custom component: animated circular gauge showing classifier confidence (0...1).
struct ConfidenceRing: View {
    let value: Double
    var tint: Color = .brandGreen
    @State private var shown: Double = 0

    var body: some View {
        ZStack {
            Circle().stroke(tint.opacity(0.18), lineWidth: 10)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(tint, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((value * 100).rounded()))%")
                .font(.headline.monospacedDigit())
        }
        .frame(width: 72, height: 72)
        .onAppear {
            withAnimation(.easeOut(duration: 0.9)) { shown = value }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Confidence")
        .accessibilityValue("\(Int((value * 100).rounded())) percent")
    }
}

#Preview {
    ConfidenceRing(value: 0.87)
        .padding()
}
