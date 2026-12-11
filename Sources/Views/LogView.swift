import SwiftUI

/// Evidence screen: every consent call with timestamp and result.
struct LogView: View {
    @EnvironmentObject private var log: EventLog

    var body: some View {
        Group {
            if log.entries.isEmpty {
                ContentUnavailableLabel(text: "No events yet")
            } else {
                List(log.entries) { entry in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Image(systemName: entry.ok ? "checkmark.circle.fill" : "xmark.octagon.fill")
                                .foregroundStyle(entry.ok ? .green : .red)
                            Text(entry.action).font(.subheadline.bold())
                            Spacer()
                            Text(entry.time, style: .time).font(.caption).foregroundStyle(.secondary)
                        }
                        Text(entry.detail).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Event log")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Clear") { log.clear() }.disabled(log.entries.isEmpty)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                ShareLink(item: log.exportText) { Image(systemName: "square.and.arrow.up") }
                    .disabled(log.entries.isEmpty)
            }
        }
    }
}
