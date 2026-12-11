import Foundation

#if canImport(ConsenteraConsent)
import ConsenteraConsent

/// Real integration (ConsenteraConsent 2.0.0). The app holds no key: every call goes
/// through your backend, which forwards to Consentera with the X-API-Key.
@MainActor
final class ConsenteraSDKService: ConsentService {
    private var consent: ConsenteraSession?
    private var email: String?

    enum ServiceError: LocalizedError {
        case notSignedIn
        var errorDescription: String? { "Sign in first." }
    }

    /// Step 4: one session object per signed-in person.
    func signIn(email: String, backendURL: URL) async throws {
        consent = ConsenteraSession(config: SessionConfig(
            backendBaseURL: backendURL,
            callbackScheme: AppConfig.callbackScheme))
        self.email = email
    }

    func signOut() {
        consent = nil
        email = nil
    }

    /// Step 8: validate before using the data.
    func validate(purposeCode: String) async throws -> ValidationResult {
        let (c, who) = try ready()
        let decision = try await c.validate(who, purposeCode: purposeCode)
        return ValidationResult(allowed: decision.allowed,
                                reasonCode: String(describing: decision.reasonCode ?? ""))
    }

    /// Steps 5-7: create a session, show the consent page, take the return link.
    func collectConsent() async throws -> CollectOutcome {
        let (c, _) = try ready()
        guard let email else { throw ServiceError.notSignedIn }
        let session = try await c.createSession(
            noticeInternalName: AppConfig.noticeCode,
            dataPrincipal: [AppConfig.identifierField: email])

        if session.guardianVerification?.status == "pending" {
            return .guardianPending
        }
        do {
            let hint = try await c.presentConsent(session, from: nil)
            // The hint is NOT the decision; the store re-validates afterwards.
            return .completed(callbackStatus: String(describing: hint.callbackStatus),
                              artifactID: hint.artifactID)
        } catch ConsenteraError.userCancelled {
            return .cancelled
        }
    }

    /// Step 9.
    func withdraw(purposeCodes: [String]) async throws {
        let (c, who) = try ready()
        try await c.withdraw(who, purposes: purposeCodes)
    }

    private func ready() throws -> (ConsenteraSession, PrincipalRef) {
        guard let c = consent, let email else { throw ServiceError.notSignedIn }
        return (c, .identifiers([AppConfig.identifierField: email]))
    }
}

/// Readable text for ConsenteraError.http (platform code, message, X-Request-Id).
func describeConsentError(_ error: Error) -> String {
    if case let ConsenteraError.http(status, body, requestID, platformMessage) = error {
        return "HTTP \(status) \(body) - \(String(describing: platformMessage)) (request \(String(describing: requestID)))"
    }
    return error.localizedDescription
}

#else

func describeConsentError(_ error: Error) -> String { error.localizedDescription }

#endif
