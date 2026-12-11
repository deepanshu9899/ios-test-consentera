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

    /// Your backend proxy (4 routes: /consent/sessions, /validate, /withdraw, /portal-sessions).
    static let backendProxyBase = URL(string: "https://consent-backend.devdeepanshu.info")!

    /// CONSENT_BACKEND_URL is per person: the address your backend returns at sign-in.
    /// TODO: if your backend hands out a per-user address, fetch it here instead.
    static func backendURL(for email: String) -> URL { backendProxyBase }

    /// Privacy portal opened from the Privacy tab (email + OTP login).
    /// TODO: replace with the exact portal URL for your organisation.
    static let privacyPortalURL = URL(string: consenteraHost)!

    // Purpose codes are NOT configured here: the app asks for them each time consent is requested.
}
