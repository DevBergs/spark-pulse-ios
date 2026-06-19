import StoreKit
import SwiftUI

@Observable
final class StoreKitService {
    private var _isPremium: Bool = false
    #if DEBUG
    var devPremiumOverride: Bool = UserDefaults.standard.bool(forKey: "devPremiumOverride") {
        didSet { UserDefaults.standard.set(devPremiumOverride, forKey: "devPremiumOverride") }
    }
    #endif

    var isPremium: Bool {
        get {
            #if DEBUG
            return devPremiumOverride || _isPremium
            #else
            return _isPremium
            #endif
        }
        set { _isPremium = newValue }
    }

    var products: [Product] = []
    var isPurchasing: Bool = false
    var purchaseError: String? = nil

    /// Product ID of the currently active subscription, if any.
    var activeProductID: String? = nil
    /// Renewal / expiration date of the current subscription period.
    var expirationDate: Date? = nil
    /// True if the active subscription is currently within its free-trial period.
    var isInTrial: Bool = false

    static let monthlyProductID = "lv.devberg.sparkpulse.premium.monthly"
    static let yearlyProductID  = "lv.devberg.sparkpulse.premium.yearly"
    static let subscriptionProductIDs = [monthlyProductID, yearlyProductID]

    var monthlyProduct: Product? { products.first { $0.id == Self.monthlyProductID } }
    var yearlyProduct:  Product? { products.first { $0.id == Self.yearlyProductID } }

    init() {
        Task { await loadProducts() }
        Task { await listenForTransactions() }
        Task { await checkCurrentEntitlements() }
    }

    func loadProducts() async {
        products = (try? await Product.products(for: Self.subscriptionProductIDs)) ?? []
    }

    func purchase(_ product: Product) async {
        isPurchasing = true
        purchaseError = nil
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await applyStatus(from: transaction)
                    await transaction.finish()
                }
            case .userCancelled:
                break
            case .pending:
                break
            @unknown default:
                break
            }
        } catch {
            purchaseError = error.localizedDescription
        }
    }

    func restorePurchases() async {
        try? await AppStore.sync()
        await checkCurrentEntitlements()
    }

    /// True if the user has never used a trial/intro offer for this subscription group
    /// (i.e. starting a subscription now would include the free trial).
    func isEligibleForTrial(_ product: Product) async -> Bool {
        guard let subscription = product.subscription else { return false }
        return await subscription.isEligibleForIntroOffer
    }

    /// Human-readable trial length, e.g. "7-day free trial", if the product has one.
    func trialText(for product: Product) -> String? {
        guard let offer = product.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return nil }
        let value = offer.period.value
        let unit: String
        switch offer.period.unit {
        case .day:   unit = "day"
        case .week:  unit = "week"
        case .month: unit = "month"
        case .year:  unit = "year"
        @unknown default: unit = "period"
        }
        let plural = value == 1 ? unit : unit + "s"
        return "\(value)-\(plural) free trial"
    }

    // MARK: — Entitlement tracking

    private func checkCurrentEntitlements() async {
        var foundActive = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Self.subscriptionProductIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                await applyStatus(from: transaction)
                foundActive = true
            }
        }
        if !foundActive {
            _isPremium      = false
            activeProductID = nil
            expirationDate  = nil
            isInTrial       = false
        }
    }

    private func listenForTransactions() async {
        for await result in Transaction.updates {
            if case .verified(let transaction) = result,
               Self.subscriptionProductIDs.contains(transaction.productID) {
                await applyStatus(from: transaction)
                await transaction.finish()
            }
        }
    }

    @MainActor
    private func applyStatus(from transaction: StoreKit.Transaction) {
        if let revoked = transaction.revocationDate, revoked <= Date() {
            _isPremium      = false
            activeProductID = nil
            expirationDate  = nil
            isInTrial       = false
            return
        }
        _isPremium      = true
        activeProductID = transaction.productID
        expirationDate  = transaction.expirationDate
        isInTrial       = transaction.offerType == .introductory
    }

    // MARK: — Display helpers

    var monthlyPrice: String { monthlyProduct?.displayPrice ?? "$2.99" }
    var yearlyPrice:  String { yearlyProduct?.displayPrice ?? "$19.99" }
}
