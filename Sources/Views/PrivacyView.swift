import SwiftUI
import SafariServices

/// Privacy tab: see status, give/change consent, withdraw, open the portal.
struct PrivacyView: View {
    @EnvironmentObject private var consent: ConsentStore
    @State private var showPortal = false

    var body: some View {
        Form {
            Section {
                if consent.statuses.isEmpty {
                    Text("No purposes yet. Tap Give or change consent and enter the purpose code(s).")
                        .foregroundStyle(.secondary)
                }
                ForEach(consent.statuses) { status in
                    VStack(alignment: .leading, spacing: 6) {
                        StatusRow(status: status)
                        // Withdraw only for consent the person gave, never for legitimate use.
                        if status.state == .granted {
                            Button("Withdraw", role: .destructive) {
                                Task { await consent.withdraw(status.purpose, context: "privacy_tab") }
                            }
                            .buttonStyle(.borderless)
                            .font(.footnote)
                        }
                    }
                }
            } header: {
                Text("Your consent")
            } footer: {
                Text("Status comes from Consentera and is re-checked when you return to the app.")
            }
            .disabled(consent.isBusy)

            Section {
                Button("Give or change consent") {
                    consent.requestConsent(context: "privacy_tab")
                }
                Button("Refresh status") { Task { await consent.refresh() } }
            }
            .disabled(consent.isBusy)

            Section {
                Button("Open privacy portal") { showPortal = true }
            } footer: {
                Text("Opens the Consentera privacy portal (email + OTP login) for access, correction and grievance requests.")
            }

            Section("Test settings") {
                LabeledContent("Signed in as", value: consent.email ?? "-")
                LabeledContent("Organisation", value: AppConfig.organisationCode)
                LabeledContent("Environment", value: AppConfig.consenteraHost.replacingOccurrences(of: "https://", with: ""))
                LabeledContent("Backend", value: AppConfig.backendProxyBase.host ?? "-")
                LabeledContent("Return link", value: "\(AppConfig.callbackScheme)://consent/callback")
                Button("Sign out", role: .destructive) { consent.signOut() }
            }
        }
        .navigationTitle("Privacy")
        .sheet(isPresented: $showPortal) {
            SafariView(url: AppConfig.privacyPortalURL).ignoresSafeArea()
        }
    }
}

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}
