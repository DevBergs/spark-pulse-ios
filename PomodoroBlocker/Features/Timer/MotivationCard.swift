import SwiftUI

// MARK: — MotivationCard
// Dienas motivācijas karte Spark cilnē — tumšs fons, liels teksts, mainās ar tap.

struct MotivationCard: View {

    @State private var current: String = MotivationQuotes.today
    @State private var isPressed: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            // Bolt icon
            Image(systemName: "bolt.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Color.dsPrimary)
                .frame(width: 30, height: 30)
                .background(Color.dsPrimary.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))

            // Quote
            Text(current)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Color.dsOnBackground)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 4)

            // Next arrow
            Image(systemName: "arrow.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color.dsPrimary.opacity(0.4))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(hex: "FFF7ED"), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14)
            .strokeBorder(Color.dsPrimary.opacity(0.1), lineWidth: 1))
        .scaleEffect(isPressed ? 0.975 : 1.0)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: isPressed)
        .onTapGesture {
            withAnimation(.spring(response: 0.25)) { isPressed = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                withAnimation(.spring(response: 0.35)) {
                    isPressed = false
                    current = MotivationQuotes.random(excluding: current)
                }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            }
        }
    }
}
