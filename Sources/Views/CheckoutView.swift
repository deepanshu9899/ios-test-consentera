import SwiftUI

/// Checkout: the order needs consent for the purposes that gate it.
/// Flow: validate -> if not allowed, show the consent page -> validate again -> place order.
struct CheckoutView: View {
    @EnvironmentObject private var consent: ConsentStore
    @EnvironmentObject private var cart: CartStore
    @Environment(\.dismiss) private var dismiss

    @State private var placed = false

    var body: some View {
        Form {
            Section("Order summary") {
                ForEach(cart.lines, id: \.product.id) { line in
                    HStack {
                        Text("\(line.product.name) × \(line.quantity)")
                        Spacer()
                        Text(rupees(line.product.price * line.quantity))
                    }
                }
                HStack { Text("Total").bold(); Spacer(); Text(rupees(cart.total)).bold() }
            }

            Section {
                if consent.statuses.isEmpty {
                    Text("No consent asked yet. Tap Place order to be asked.").foregroundStyle(.secondary)
                }
                ForEach(consent.statuses) { StatusRow(status: $0) }
            } header: {
                Text("Consent notice")
            } footer: {
                Text("\(AppConfig.appName) needs your consent to process your order. If it is not on record you will be asked, then tap Place order again. You can withdraw any time in the Privacy tab.")
            }

            Section {
                Button {
                    Task { await placeOrder() }
                } label: {
                    HStack {
                        Text("Place order")
                        if consent.isBusy { Spacer(); ProgressView() }
                    }
                }
                .disabled(consent.isBusy || cart.lines.isEmpty)
            }
        }
        .navigationTitle("Checkout")
        .task { await consent.refresh() }
        .alert("Order placed", isPresented: $placed) {
            Button("OK") { dismiss() }
        } message: {
            Text("Consent was verified for this order.")
        }
    }

    private func placeOrder() async {
        await consent.refresh()                          // check before using the data
        if consent.checkoutAllowed {
            cart.clear()
            placed = true
        } else {
            consent.requestConsent(context: "checkout")  // asks purpose code(s), then the consent page
        }
    }
}

struct StatusRow: View {
    let status: PurposeStatus

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(status.purpose.title)
                if !status.purpose.detail.isEmpty { Text(status.purpose.detail).font(.caption).foregroundStyle(.secondary) }
            }
            Spacer()
            Text(status.state.label)
                .font(.caption.bold())
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(color.opacity(0.18), in: Capsule())
                .foregroundStyle(color)
        }
    }

    private var color: Color {
        switch status.state {
        case .granted: return .green
        case .legitimateUse: return .blue
        case .denied, .withdrawn: return .red
        case .notRecorded: return .gray
        }
    }
}
