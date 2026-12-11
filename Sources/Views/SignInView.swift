import SwiftUI

/// Consentera identifies people by email, so the app signs in with one.
struct SignInView: View {
    @EnvironmentObject private var consent: ConsentStore
    @State private var email = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Email address", text: $email)
                        .keyboardType(.emailAddress)
                        .textContentType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } footer: {
                    Text("Your email identifies you to the consent service. Use a test address.")
                }
                Section {
                    Button {
                        Task { await consent.signIn(email: email) }
                    } label: {
                        HStack {
                            Text("Continue")
                            if consent.isBusy { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(consent.isBusy || email.isEmpty)
                }
            }
            .navigationTitle(AppConfig.appName)
        }
    }
}

/// First-run prompt until the person has answered on the consent page.
struct ConsentBannerView: View {
    @EnvironmentObject private var consent: ConsentStore
    let onNotNow: () -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("\(AppConfig.appName) asks for your consent. You will enter the purpose code(s) and then see the full notice on the next screens and can change your answers later in the Privacy tab.")
                }
                Section {
                    Button {
                        consent.requestConsent(context: "banner")
                    } label: {
                        HStack {
                            Text("Review and give consent")
                            if consent.isBusy { Spacer(); ProgressView() }
                        }
                    }
                    Button("Not now", action: onNotNow)
                }
                .disabled(consent.isBusy)
            }
            .navigationTitle("Your privacy")
            .navigationBarTitleDisplayMode(.inline)
        }
        .interactiveDismissDisabled()
    }
}

/// Asked every time consent is requested; prefilled with the last codes used.
struct PurposeCodePromptView: View {
    @EnvironmentObject private var consent: ConsentStore
    @State private var text = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("e.g. order_processing, marketing", text: $text)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Purpose code(s)")
                } footer: {
                    Text("Enter the purpose code(s) consent is being asked for, separated by commas. These are the purposes the app will then check and let you withdraw.")
                }
                Section {
                    Button("Continue") { Task { await consent.confirmPurposeCodes(text) } }
                        .disabled(PurposeCodes.parse(text).isEmpty || consent.isBusy)
                }
            }
            .navigationTitle("Ask for consent")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { consent.showPurposePrompt = false }
                }
            }
            .onAppear { text = consent.purposeCodesText }
        }
        .interactiveDismissDisabled()
    }
}
