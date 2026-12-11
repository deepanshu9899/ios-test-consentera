import SwiftUI

struct RootView: View {
    @EnvironmentObject private var consent: ConsentStore
    @EnvironmentObject private var cart: CartStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var bannerDismissed = false

    var body: some View {
        Group {
            if consent.isSignedIn {
                TabView {
                    NavigationStack { ShopView() }
                        .tabItem { Label("Shop", systemImage: "bag") }

                    NavigationStack { CartView() }
                        .tabItem { Label("Cart", systemImage: "cart") }
                        .badge(cart.itemCount)

                    NavigationStack { PrivacyView() }
                        .tabItem { Label("Privacy", systemImage: "hand.raised") }

                    NavigationStack { LogView() }
                        .tabItem { Label("Logs", systemImage: "list.bullet.rectangle") }
                }
                .sheet(item: sheetBinding) { sheet in
                    switch sheet {
                    case .banner: ConsentBannerView(onNotNow: { bannerDismissed = true })
                    case .prompt: PurposeCodePromptView()
                    }
                }
            } else {
                SignInView()
            }
        }
        .onChange(of: scenePhase) { phase in
            if phase == .active { Task { await consent.refreshIfIdle() } }
        }
        .alert("Something went wrong", isPresented: errorBinding) {
            Button("OK") { consent.errorMessage = nil }
        } message: {
            Text(consent.errorMessage ?? "")
        }
        .alert("Consent", isPresented: noticeBinding) {
            Button("OK") { consent.notice = nil }
        } message: {
            Text(consent.notice ?? "")
        }
    }

    enum ActiveSheet: Int, Identifiable {
        case banner, prompt
        var id: Int { rawValue }
    }

    /// One sheet at a time: the purpose-code prompt wins; otherwise the banner until answered.
    private var sheetBinding: Binding<ActiveSheet?> {
        Binding(
            get: {
                if consent.showPurposePrompt { return .prompt }
                if consent.hasLoaded && !consent.hasResponded && !bannerDismissed && !consent.isBusy { return .banner }
                return nil
            },
            set: { newValue in
                guard newValue == nil else { return }
                if consent.showPurposePrompt { consent.showPurposePrompt = false } else { bannerDismissed = true }
            }
        )
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { consent.errorMessage != nil }, set: { if !$0 { consent.errorMessage = nil } })
    }
    private var noticeBinding: Binding<Bool> {
        Binding(get: { consent.notice != nil }, set: { if !$0 { consent.notice = nil } })
    }
}
