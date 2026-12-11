import Foundation

struct ConsentPurpose: Identifiable, Hashable {
    let id: String            // Consentera purpose code
    let title: String
    let detail: String
}

extension ConsentPurpose {
    /// Purposes are entered at consent time, so the code is also the title.
    init(code: String) { self.init(id: code, title: code, detail: "") }
}

/// Purpose codes the tester enters when consent is requested; remembered between launches.
enum PurposeCodes {
    private static let key = "purpose.codes"
    static func load() -> [String] { UserDefaults.standard.stringArray(forKey: key) ?? [] }
    static func save(_ codes: [String]) { UserDefaults.standard.set(codes, forKey: key) }

    /// "a, b  c" -> ["a","b","c"] (no duplicates, order kept)
    static func parse(_ text: String) -> [String] {
        var seen = Set<String>()
        return text.components(separatedBy: CharacterSet(charactersIn: ", \n\t;"))
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}

enum PurposeState: Equatable {
    case granted, legitimateUse, denied, withdrawn, notRecorded

    var label: String {
        switch self {
        case .granted: return "Granted"
        case .legitimateUse: return "Legitimate use"
        case .denied: return "Denied"
        case .withdrawn: return "Withdrawn"
        case .notRecorded: return "Not asked"
        }
    }
    var isAllowed: Bool { self == .granted || self == .legitimateUse }
    /// The person has given an answer of their own (legitimate use is not their answer).
    var isAnswered: Bool { self == .granted || self == .denied || self == .withdrawn }

    init(_ result: ValidationResult) {
        if result.allowed {
            self = result.reasonCode == "LEGITIMATE_USE" ? .legitimateUse : .granted
        } else {
            switch result.reasonCode {
            case "CONSENT_WITHDRAWN": self = .withdrawn
            case "CONSENT_DENIED": self = .denied
            default: self = .notRecorded
            }
        }
    }
}

struct ValidationResult {
    let allowed: Bool
    let reasonCode: String
}

struct PurposeStatus: Identifiable {
    let purpose: ConsentPurpose
    var state: PurposeState
    var reasonCode: String
    var id: String { purpose.id }
}

enum CollectOutcome {
    case completed(callbackStatus: String, artifactID: String?)
    case guardianPending
    case cancelled
}

/// The only seam between the UI and Consentera.
@MainActor
protocol ConsentService {
    func signIn(email: String, backendURL: URL) async throws
    func signOut()
    /// Asks Consentera (through your backend) for the decision on one purpose.
    func validate(purposeCode: String) async throws -> ValidationResult
    /// Creates a session and shows the Consentera consent page.
    func collectConsent() async throws -> CollectOutcome
    func withdraw(purposeCodes: [String]) async throws
}

@MainActor
enum ConsentServiceFactory {
    static func make() -> ConsentService {
        if AppConfig.useMockService { return MockConsentService() }
        #if canImport(ConsenteraConsent)
        return ConsenteraSDKService()
        #else
        return MockConsentService()
        #endif
    }
}

/// Local stand-in: "collect" grants everything. Nothing leaves the device.
@MainActor
final class MockConsentService: ConsentService {
    private let key = "mock.consent.states"

    func signIn(email: String, backendURL: URL) async throws {}
    func signOut() {}

    func validate(purposeCode: String) async throws -> ValidationResult {
        switch states()[purposeCode] {
        case "granted": return ValidationResult(allowed: true, reasonCode: "CONSENT_GRANTED")
        case "withdrawn": return ValidationResult(allowed: false, reasonCode: "CONSENT_WITHDRAWN")
        case "denied": return ValidationResult(allowed: false, reasonCode: "CONSENT_DENIED")
        default: return ValidationResult(allowed: false, reasonCode: "CONSENT_NOT_FOUND")
        }
    }

    func collectConsent() async throws -> CollectOutcome {
        try? await Task.sleep(nanoseconds: 400_000_000)
        var s = states()
        for code in PurposeCodes.load() { s[code] = "granted" }
        UserDefaults.standard.set(s, forKey: key)
        return .completed(callbackStatus: "granted", artifactID: UUID().uuidString)
    }

    func withdraw(purposeCodes: [String]) async throws {
        var s = states()
        for c in purposeCodes { s[c] = "withdrawn" }
        UserDefaults.standard.set(s, forKey: key)
    }

    private func states() -> [String: String] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
    }
}
