import Foundation

@MainActor
final class ConsentStore: ObservableObject {
    @Published private(set) var email: String?
    @Published private(set) var purposes: [ConsentPurpose] = PurposeCodes.load().map(ConsentPurpose.init(code:))
    @Published private(set) var statuses: [PurposeStatus] = []
    @Published private(set) var hasLoaded = false
    @Published private(set) var isBusy = false
    @Published var showPurposePrompt = false
    @Published var errorMessage: String?
    @Published var notice: String?

    private let service: ConsentService
    private let emailKey = "signedIn.email"
    private var pendingContext = "app"

    init(service: ConsentService? = nil) {
        self.service = service ?? ConsentServiceFactory.make()
        resetStatuses()
    }

    var isSignedIn: Bool { email != nil }
    var hasResponded: Bool { statuses.contains { $0.state.isAnswered } }
    /// Order can go ahead only when every purpose that was asked is allowed.
    var checkoutAllowed: Bool { !statuses.isEmpty && statuses.allSatisfy { $0.state.isAllowed } }
    var purposeCodesText: String { purposes.map(\.id).joined(separator: ", ") }

    // MARK: Session

    func restore() async {
        guard email == nil, let saved = UserDefaults.standard.string(forKey: emailKey) else { return }
        await signIn(email: saved)
    }

    func signIn(email: String) async {
        let clean = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard clean.contains("@"), clean.contains(".") else {
            errorMessage = "Enter a valid email address."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let backendURL = try await AppConfig.backendURL(for: clean)
            EventLog.shared.log("backend.signin", "per-person address issued", ok: true)
            try await service.signIn(email: clean, backendURL: backendURL)
            self.email = clean
            UserDefaults.standard.set(clean, forKey: emailKey)
            EventLog.shared.log("session.created", "email=\(clean) scheme=\(AppConfig.callbackScheme)", ok: true)
            await refresh()
        } catch {
            fail("session.create", error)
        }
    }

    func signOut() {
        service.signOut()
        UserDefaults.standard.removeObject(forKey: emailKey)
        EventLog.shared.log("session.ended", "signed out", ok: true)
        email = nil
        hasLoaded = false
        resetStatuses()
    }

    // MARK: Purpose codes (asked when consent is requested)

    /// Entry point for every "ask for consent" button: ask for the purpose code(s) first.
    func requestConsent(context: String) {
        pendingContext = context
        showPurposePrompt = true
    }

    func confirmPurposeCodes(_ text: String) async {
        let codes = PurposeCodes.parse(text)
        guard !codes.isEmpty else { return }
        PurposeCodes.save(codes)
        purposes = codes.map(ConsentPurpose.init(code:))
        resetStatuses()
        // Keep the banner away while the prompt sheet closes, then give iOS a moment
        // before the consent page (a web-auth session) is presented.
        isBusy = true
        defer { isBusy = false }
        showPurposePrompt = false
        EventLog.shared.log("purposes.set", "codes=\(codes.joined(separator: ",")) context=\(pendingContext)", ok: true)
        try? await Task.sleep(nanoseconds: 800_000_000)
        await collect(context: pendingContext)
    }

    private func resetStatuses() {
        statuses = purposes.map { PurposeStatus(purpose: $0, state: .notRecorded, reasonCode: "") }
    }

    // MARK: Status

    /// Validate every purpose (step 8).
    func refresh() async {
        guard isSignedIn else { return }
        var updated: [PurposeStatus] = []
        do {
            for p in purposes {
                let r = try await service.validate(purposeCode: p.id)
                updated.append(PurposeStatus(purpose: p, state: PurposeState(r), reasonCode: r.reasonCode))
                EventLog.shared.log("consent.validate",
                                    "purpose=\(p.id) allowed=\(r.allowed) reason=\(r.reasonCode)", ok: true)
            }
            statuses = updated
        } catch {
            fail("consent.validate", error)
        }
        hasLoaded = true
    }

    /// Called when the app returns to the foreground; skipped while a consent sheet is open.
    func refreshIfIdle() async {
        guard isSignedIn, !isBusy else { return }
        await refresh()
    }

    // MARK: Collect / withdraw

    private func collect(context: String) async {
        guard isSignedIn else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            switch try await service.collectConsent() {
            case let .completed(status, artifactID):
                EventLog.shared.log("consent.collected",
                                    "context=\(context) callback_status=\(status) artifact=\(artifactID ?? "-") (hint only)", ok: true)
            case .guardianPending:
                EventLog.shared.log("consent.guardian_pending", "context=\(context) nothing recorded", ok: true)
                notice = "A guardian must verify first. Nothing has been recorded yet."
            case .cancelled:
                EventLog.shared.log("consent.cancelled", "context=\(context) sheet dismissed", ok: true)
                notice = "Consent screen was closed without an answer."
            }
            await refresh()
        } catch {
            fail("consent.collect", error)
        }
    }

    func withdraw(_ purpose: ConsentPurpose, context: String) async {
        isBusy = true
        defer { isBusy = false }
        do {
            try await service.withdraw(purposeCodes: [purpose.id])
            EventLog.shared.log("consent.withdrawn", "context=\(context) purpose=\(purpose.id)", ok: true)
            await refresh()
        } catch {
            fail("consent.withdraw", error)
        }
    }

    private func fail(_ action: String, _ error: Error) {
        let text = describeConsentError(error)
        errorMessage = text
        EventLog.shared.log(action, text, ok: false)
    }
}
