//
//  Store.swift
//  TimeToBanana
//
//  The tip jar. Three optional tips that unlock nothing: every tool is free.
//  Apple handles the payment; StoreKit 2, as in Skate and the other Tuesday
//  Games apps.
//

import Foundation
import Observation
import StoreKit
import UIKit

@Observable
final class Store {
    static let shared = Store()

    /// Product identifiers. These must match the products set up in App Store Connect
    /// exactly, and can't be renamed once created. (Skate already uses
    /// com.tuesdaygames.*tip, and IDs can't repeat across an account's apps.)
    static let tipIDs = ["timetobanana.tip.small", "timetobanana.tip.medium", "timetobanana.tip.large"]

    /// The names on the tip buttons, cheapest first, as in Skate.
    static let tipNames = ["SMALL", "GENEROUS", "BIG"]

    enum Outcome: Equatable {
        case success
        /// Waiting on something outside the app, such as Ask to Buy approval.
        case pending
        case cancelled
        case failed
    }

    /// Tip products, cheapest first.
    private(set) var tips: [Product] = []
    /// True once the product list has been requested, whether or not anything came back.
    private(set) var hasLoaded = false
    /// Detail of the most recent failure.
    private(set) var lastProblem: String?

    @ObservationIgnored private var updates: Task<Void, Never>?

    /// Starts watching for purchases finished elsewhere, then loads the tips.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.handle(update)
            }
        }
        Task { await refresh() }
    }

    func refresh() async {
        if let products = try? await Product.products(for: Store.tipIDs) {
            tips = products.sorted { $0.price < $1.price }
        }
        hasLoaded = true
    }

    /// Buys a tip. Pass the window's scene so the App Store knows where to show its sheet.
    func buy(_ product: Product, in scene: UIScene? = nil) async -> Outcome {
        lastProblem = nil
        do {
            let result: Product.PurchaseResult
            if let scene {
                result = try await product.purchase(confirmIn: scene)
            } else {
                result = try await product.purchase()
            }
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    return .success
                case .unverified(_, let error):
                    lastProblem = "unverified: \(error)"
                    return .failed
                }
            case .pending:
                return .pending
            case .userCancelled:
                return .cancelled
            @unknown default:
                return .failed
            }
        } catch {
            lastProblem = "error: \(error)"
            return .failed
        }
    }

    private func handle(_ update: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = update else { return }
        await transaction.finish()
    }
}
