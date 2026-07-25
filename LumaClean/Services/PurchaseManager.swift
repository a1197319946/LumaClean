import Foundation
import StoreKit

@MainActor
final class PurchaseManager: ObservableObject {
    static let monthlyID = "app.lumaclean.pro.monthly"
    static let annualID = "app.lumaclean.pro.annual"
    static let lifetimeID = "app.lumaclean.pro.lifetime"
    static let productIDs = [monthlyID, annualID, lifetimeID]

    @Published private(set) var products: [Product] = []
    @Published private(set) var purchasedProductIDs = Set<String>()
    @Published private(set) var isLoading = false
    @Published var lastError: String?

    private var updates: Task<Void, Never>?
    private var loadingTimeout: Task<Void, Never>?
    private var refreshID = UUID()

    init() {
        updates = observeTransactions()
        Task { await refresh() }
    }

    deinit {
        updates?.cancel()
        loadingTimeout?.cancel()
    }

    var isPro: Bool { !purchasedProductIDs.isDisjoint(with: Self.productIDs) }

    func refresh() async {
        guard !isLoading else { return }
        let currentRefreshID = UUID()
        refreshID = currentRefreshID
        isLoading = true
        lastError = nil
        loadingTimeout?.cancel()
        loadingTimeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(12))
            guard let self, self.refreshID == currentRefreshID, self.isLoading else { return }
            self.isLoading = false
            self.lastError = AppText.text(.theAppStoreTookTooLongToRespondTryAgain)
        }
        do {
            let loadedProducts = try await Product.products(for: Self.productIDs).sorted(by: productOrder)
            guard refreshID == currentRefreshID else { return }
            products = loadedProducts
            await refreshEntitlements()
        } catch {
            guard refreshID == currentRefreshID else { return }
            lastError = error.localizedDescription
        }
        guard refreshID == currentRefreshID else { return }
        loadingTimeout?.cancel()
        isLoading = false
    }

    func purchase(_ product: Product) async {
        isLoading = true
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try verified(verification)
                purchasedProductIDs.insert(transaction.productID)
                await transaction.finish()
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func restore() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func refreshEntitlements() async {
        var active = Set<String>()
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result, transaction.revocationDate == nil else { continue }
            active.insert(transaction.productID)
        }
        purchasedProductIDs = active
    }

    private func observeTransactions() -> Task<Void, Never> {
        Task { [weak self] in
            for await result in Transaction.updates {
                guard case .verified(let transaction) = result else { continue }
                await self?.refreshEntitlements()
                await transaction.finish()
            }
        }
    }

    private func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value): return value
        case .unverified: throw StoreError.failedVerification
        }
    }

    private func productOrder(_ lhs: Product, _ rhs: Product) -> Bool {
        let order = [Self.annualID: 0, Self.lifetimeID: 1, Self.monthlyID: 2]
        return order[lhs.id, default: 99] < order[rhs.id, default: 99]
    }

    enum StoreError: LocalizedError {
        case failedVerification
        var errorDescription: String? { AppText.text(.theAppStoreCouldNotVerifyThisPurchase) }
    }
}
