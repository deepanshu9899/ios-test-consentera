import SwiftUI

@main
struct FieldworkApp: App {
    @StateObject private var consent = ConsentStore()
    @StateObject private var cart = CartStore()
    @StateObject private var log = EventLog.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(consent)
                .environmentObject(cart)
                .environmentObject(log)
                .task { await consent.restore() }
        }
    }
}
