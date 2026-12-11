import Foundation

/// Everything environment-specific. No secrets here: the API key lives on your backend.
enum AppConfig {
    static let appName = "FIELDWORK"

    /// Set true to run the whole app against a local mock (no network, no SDK calls).
    static let useMockService = false

    // MARK: Consentera (from the integration steps for client "mobile-app")
    static let organisationCode = "deepanshufin"
    static let consenteraHost = "https://uat.consentera.in"      // shown for info; your backend calls it
    static let noticeCode = "guided-notice-1789649943834"
    static let identifierField = "email"                          // org identifies people by email
    static let callbackScheme = "fieldwork"                       // must match Info.plist + Callback Allowlist (fieldwork://consent)

    /// Backend for the iOS SDK. SDK 2.1.0 drops the path of the address it is given, so this
    /// must be a host whose ROOT serves /consent/sessions, /validate, /withdraw, /portal-sessions.
    /// TODO: set to the new subdomain you create for backend/index.php.
    static let backendProxyBase = URL(string: "https://consent-ios.devdeepanshu.info")!

    /// true = call POST /signin and use the per-person address it returns (needs the SDK to keep the path).
    static let perPersonBackend = false

    enum BackendError: LocalizedError {
        case signIn(status: Int, body: String)
        case badResponse
        var errorDescription: String? {
            switch self {
            case let .signIn(status, body): return "Backend sign-in failed: HTTP \(status) \(body)"
            case .badResponse: return "Backend sign-in returned an unexpected response."
            }
        }
    }

    /// CONSENT_BACKEND_URL is per person: POST /signin hands out the address for this email.
    static func backendURL(for email: String) async throws -> URL {
        if !perPersonBackend { return backendProxyBase }
        var request = URLRequest(url: backendProxyBase.appendingPathComponent("signin"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: ["email": email])

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw BackendError.badResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw BackendError.signIn(status: http.statusCode, body: String(data: data, encoding: .utf8) ?? "")
        }
        struct Reply: Decodable {
            let consentBackendUrl: String?
            let consent_backend_url: String?
        }
        guard let reply = try? JSONDecoder().decode(Reply.self, from: data),
              let text = reply.consentBackendUrl ?? reply.consent_backend_url,
              let url = URL(string: text) else {
            throw BackendError.signIn(status: http.statusCode, body: "unexpected reply: " + (String(data: data, encoding: .utf8) ?? ""))
        }
        return url
    }

    /// Privacy portal opened from the Privacy tab (email + OTP login).
    /// TODO: replace with the exact portal URL for your organisation.
    static let privacyPortalURL = URL(string: consenteraHost)!

    // Purpose codes are NOT configured here: the app asks for them each time consent is requested.
}
