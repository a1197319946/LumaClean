import StoreKit
import SwiftUI

struct PaywallView: View {
    @EnvironmentObject private var purchases: PurchaseManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title2) }
                        .buttonStyle(.plain).foregroundStyle(.secondary)
                        .accessibilityLabel(AppText.text(.close))
                }
                Image(systemName: purchases.isPro ? "checkmark.seal.fill" : "crown.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(purchases.isPro ? LumaStyle.jade : LumaStyle.cobalt)
                Text(
                    purchases.isPro
                        ? AppText.text(.lumacleanProIsActive)
                        : AppText.text(.cleanWithoutLimits)
                )
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                Text(AppText.text(.unlimitedCleanupSmartDuplicateSelectionAppReviewProtectedItemsAndFutureCategoryUpdates))
                    .font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .frame(maxWidth: 590)

                if purchases.isPro {
                    Label(AppText.text(.allProFeaturesAreUnlockedOnThisMac), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(LumaStyle.jade)
                    Link(AppText.text(.manageSubscription), destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                } else if purchases.products.isEmpty && purchases.isLoading {
                    ProgressView(AppText.text(.loadingAppStorePrices))
                        .frame(height: 180)
                } else if purchases.products.isEmpty {
                    unavailableStore
                } else {
                    HStack(alignment: .top, spacing: 14) {
                        ForEach(purchases.products) { product in
                            productCard(product)
                        }
                    }
                }

                HStack(spacing: 22) {
                    Button(AppText.text(.restorePurchases)) { Task { await purchases.restore() } }.buttonStyle(.link)
                    Link(AppText.text(.privacyPolicy), destination: URL(string: "https://lumaclean.app/privacy")!)
                    Link(AppText.text(.termsOfUse), destination: URL(string: "https://lumaclean.app/terms")!)
                }
                .font(.caption)
                Text(AppText.text(.subscriptionsRenewAutomaticallyUnlessCancelledTheAppStoreShowsTheLocalizedPriceAndExactBillingTe))
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .frame(maxWidth: 600)
            }
            .padding(32)
        }
        .background(Color.lumaCanvas)
        .task { await purchases.refresh() }
        .accessibilityIdentifier("paywall")
    }

    private func productCard(_ product: Product) -> some View {
        let recommended = product.id == PurchaseManager.annualID
        return VStack(spacing: 12) {
            if recommended {
                Text(AppText.text(.bestValue)).font(.caption2.bold()).foregroundStyle(LumaStyle.cobalt)
            }
            Text(product.displayName).font(.headline)
            Text(product.displayPrice).font(.system(size: 28, weight: .bold, design: .rounded))
            Text(billingLine(for: product))
                .font(.caption.weight(.semibold))
                .foregroundStyle(recommended ? LumaStyle.cobalt : .secondary)
            Text(product.description).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .frame(minHeight: 48)
            if recommended {
                Button(AppText.text(.choose)) { Task { await purchases.purchase(product) } }
                    .buttonStyle(.borderedProminent)
                    .disabled(purchases.isLoading)
            } else {
                Button(AppText.text(.choose)) { Task { await purchases.purchase(product) } }
                    .buttonStyle(.bordered)
                    .disabled(purchases.isLoading)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .top)
        .background(recommended ? LumaStyle.cobalt.opacity(0.08) : Color.lumaSecondarySurface)
        .clipShape(RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: LumaStyle.cornerRadius, style: .continuous)
                .stroke(recommended ? LumaStyle.cobalt.opacity(0.5) : Color.lumaDivider, lineWidth: 1)
        }
    }

    private var unavailableStore: some View {
        VStack(spacing: 12) {
            Label(AppText.text(.appStorePricesAreUnavailable), systemImage: "exclamationmark.triangle")
                .font(.headline)
            Text(AppText.text(.checkYourInternetConnectionAndAppStoreAccountThenTryAgain))
                .foregroundStyle(.secondary)
            Button(AppText.text(.tryAgain)) { Task { await purchases.refresh() } }
        }
        .frame(height: 160)
    }

    private func billingLine(for product: Product) -> String {
        switch product.id {
        case PurchaseManager.monthlyID:
            return AppText.text(.billedMonthlyCancelAnytime)
        case PurchaseManager.annualID:
            return AppText.text(.text7DaysFreeThenBilledYearly)
        case PurchaseManager.lifetimeID:
            return AppText.text(.oneTimePurchaseNoRenewal)
        default:
            return ""
        }
    }
}
