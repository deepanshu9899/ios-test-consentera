import Foundation

struct LogEntry: Identifiable {
    let id = UUID()
    let time: Date
    let action: String
    let detail: String
    let ok: Bool
}

/// In-app log of every consent call, so test evidence can be screenshotted/exported.
@MainActor
final class EventLog: ObservableObject {
    static let shared = EventLog()
    @Published private(set) var entries: [LogEntry] = []

    func log(_ action: String, _ detail: String, ok: Bool) {
        entries.insert(LogEntry(time: Date(), action: action, detail: detail, ok: ok), at: 0)
    }

    func clear() { entries.removeAll() }

    var exportText: String {
        let f = ISO8601DateFormatter()
        return entries.reversed().map {
            "\(f.string(from: $0.time)) [\($0.ok ? "OK" : "FAIL")] \($0.action) \($0.detail)"
        }.joined(separator: "\n")
    }
}
