import SwiftUI
import StoreKit

/// Premium upgrade sheet — auto-renewing subscription with free trial
struct PremiumGateView: View {
    @EnvironmentObject private var env: AppEnvironment
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProduct: Product? = nil

    private var monthly: Product? { env.storeKitService.monthlyProduct }
    private var yearly:  Product? { env.storeKitService.yearlyProduct }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {

                // Header
                VStack(spacing: 6) {
                    Image("AppLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 52, height: 52)
                        .padding(.bottom, 8)
                    Text("Spark Pulse+")
                        .font(.system(size: 26, weight: .bold, design: .serif))
                        .foregroundStyle(Color.dsOnBackground)
                    Text("7 days free. Cancel anytime.")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                }
                .padding(.top, 36)
                .padding(.bottom, 28)

                // Features
                VStack(alignment: .leading, spacing: 12) {
                    featureRow(icon: "brain.head.profile", color: Color(hex: "7C3AED"),
                               text: "Brain state tracking — energy, stress, sleep")
                    featureRow(icon: "bolt.fill", color: Color.dsPrimary,
                               text: "Unlimited Spark sessions with full history")
                    featureRow(icon: "calendar", color: Color(hex: "4A9EFF"),
                               text: "Full calendar — routines, tasks & reminders")
                    featureRow(icon: "lightbulb.fill", color: Color(hex: "E8A838"),
                               text: "Idea capture with priority system")
                    featureRow(icon: "chart.bar.fill", color: Color(hex: "82C91E"),
                               text: "Deep stats — trends, patterns, insights")
                    featureRow(icon: "icloud.fill", color: Color(hex: "4A9EFF"),
                               text: "Cloud backup — restore everything after reinstall")
                    featureRow(icon: "rectangle.stack.fill", color: Color(hex: "9B9EC7"),
                               text: "Home screen widgets — session & morning check-in")
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 24)

                // Plan picker
                VStack(spacing: 10) {
                    if let yearly  { planRow(product: yearly,  badge: "BEST VALUE") }
                    if let monthly { planRow(product: monthly, badge: nil) }
                }
                .padding(.horizontal, 4)
                .padding(.bottom, 16)

                // Trial summary line
                if let selected = selectedProduct {
                    let trial = env.storeKitService.trialText(for: selected)
                    let line = trial != nil
                        ? "\(trial!), then \(selected.displayPrice) / \(periodLabel(selected)). Cancel anytime."
                        : "\(selected.displayPrice) / \(periodLabel(selected)). Cancel anytime."
                    Text(line)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)
                }

                Spacer(minLength: 0)

                // CTA + footer
                VStack(spacing: 14) {
                    Button {
                        guard let selected = selectedProduct else { return }
                        Task { await env.storeKitService.purchase(selected) }
                    } label: {
                        Group {
                            if env.storeKitService.isPurchasing {
                                ProgressView().tint(.white)
                            } else if let selected = selectedProduct,
                                      env.storeKitService.trialText(for: selected) != nil {
                                Text("Start Free Trial")
                            } else {
                                Text("Subscribe")
                            }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.dsPrimary)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(env.storeKitService.isPurchasing || selectedProduct == nil)

                    if let error = env.storeKitService.purchaseError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                    }

                    // Required Apple subscription disclosure (Guideline 3.1.2)
                    Text("Payment will be charged to your Apple ID at confirmation of purchase. Subscription automatically renews unless cancelled at least 24 hours before the end of the current period. Your account will be charged for renewal within 24 hours prior to the end of the current period. Manage or cancel in your Apple ID account settings.")
                        .font(.caption2)
                        .foregroundStyle(Color(uiColor: .tertiaryLabel))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 8)

                    HStack(spacing: 20) {
                        Button("Restore Purchase") {
                            Task { await env.storeKitService.restorePurchases() }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                        Link("Terms", destination: URL(string: "https://devbergs.github.io/sparkpulse-website/terms.html")!)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Link("Privacy", destination: URL(string: "https://devbergs.github.io/sparkpulse-website/privacy.html")!)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 32)
            }
            .padding(.horizontal, 24)
        }
        .onChange(of: env.storeKitService.isPremium) { _, isPremium in
            if isPremium { dismiss() }
        }
        .task {
            if selectedProduct == nil { selectedProduct = yearly ?? monthly }
        }
        .onChange(of: env.storeKitService.products) { _, _ in
            if selectedProduct == nil { selectedProduct = yearly ?? monthly }
        }
    }

    // MARK: — Plan row

    private func planRow(product: Product, badge: String?) -> some View {
        let isSelected = selectedProduct?.id == product.id
        let trial = env.storeKitService.trialText(for: product)

        return Button { selectedProduct = product } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? Color.dsPrimary : Color.dsOutlineVariant)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(periodTitle(product))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.dsOnBackground)
                        if let badge {
                            Text(badge)
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.5)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Color.dsPrimary.opacity(0.12), in: Capsule())
                                .foregroundStyle(Color.dsPrimary)
                        }
                    }
                    if let trial {
                        Text("\(trial), then \(product.displayPrice) / \(periodLabel(product))")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    } else {
                        Text("\(product.displayPrice) / \(periodLabel(product))")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                    }
                }

                Spacer()
            }
            .padding(14)
            .background(isSelected ? Color.dsPrimary.opacity(0.06) : Color.dsSurfaceLow,
                        in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isSelected ? Color.dsPrimary.opacity(0.4) : Color.dsOutlineVariant.opacity(0.5),
                              lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    // MARK: — Helpers

    private func periodTitle(_ product: Product) -> String {
        switch product.subscription?.subscriptionPeriod.unit {
        case .year:  return "Yearly"
        case .month: return "Monthly"
        case .week:  return "Weekly"
        default:     return product.displayName
        }
    }

    private func periodLabel(_ product: Product) -> String {
        switch product.subscription?.subscriptionPeriod.unit {
        case .year:  return "year"
        case .month: return "month"
        case .week:  return "week"
        case .day:   return "day"
        default:     return "period"
        }
    }

    private func featureRow(icon: String, color: Color, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 9))
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(Color.dsOnBackground.opacity(0.8))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
    }
}

typealias PremiumUpgradeView = PremiumGateView

#Preview {
    PremiumGateView()
        .environmentObject(AppEnvironment())
}
