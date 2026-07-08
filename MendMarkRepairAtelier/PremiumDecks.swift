import Foundation
import StoreKit
import Combine

@MainActor
public final class PremiumDeckStore: ObservableObject {
    @Published public private(set) var products: [Product] = []
    @Published public private(set) var statusCopy = "Premium repair decks are optional. Camera, dictation, local saving, and starter repair cards stay free."
    @Published public private(set) var purchaseResultCopy = "No premium deck purchase has been started."
    public let productIDs = ["com.mendmark.repairatelier.premium.visiblemending"]

    public init() {}

    public func loadProducts() async {
        do {
            products = try await Product.products(for: productIDs)
            if products.isEmpty {
                statusCopy = "Premium decks are unavailable in this build. Free repair cards still work."
            } else {
                statusCopy = "Premium decks unlock extra repair templates and export themes only. Free repair cards still work."
            }
        } catch {
            products = []
            statusCopy = "Premium decks are unavailable right now. Free repair cards still work."
        }
    }

    public func purchasePremiumDeck() async {
        guard let product = products.first else {
            purchaseResultCopy = "Premium decks are unavailable in this build. Free repair cards still work."
            return
        }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(.verified):
                purchaseResultCopy = "Premium repair deck unlocked."
            case .success(.unverified):
                purchaseResultCopy = "Purchase could not be verified. Free repair cards still work."
            case .pending:
                purchaseResultCopy = "Purchase is pending. Free repair cards still work."
            case .userCancelled:
                purchaseResultCopy = "Purchase cancelled. Free repair cards still work."
            @unknown default:
                purchaseResultCopy = "StoreKit returned an unknown state. Free repair cards still work."
            }
        } catch {
            purchaseResultCopy = "Purchase failed. Free repair cards still work."
        }
    }
}
