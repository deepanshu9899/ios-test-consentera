import Foundation

struct Product: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let price: Int // INR

    static let catalog: [Product] = [
        Product(id: "boots", name: "Trail Boots", symbol: "shoeprints.fill", price: 4999),
        Product(id: "jacket", name: "Field Jacket", symbol: "figure.hiking", price: 6499),
        Product(id: "pack", name: "Daypack 24L", symbol: "backpack.fill", price: 3299),
        Product(id: "lantern", name: "Camp Lantern", symbol: "flashlight.on.fill", price: 1299),
        Product(id: "bottle", name: "Steel Bottle", symbol: "drop.fill", price: 899),
        Product(id: "compass", name: "Brass Compass", symbol: "safari.fill", price: 1599)
    ]
}

@MainActor
final class CartStore: ObservableObject {
    @Published private(set) var quantities: [String: Int] = [:]

    var lines: [(product: Product, quantity: Int)] {
        Product.catalog.compactMap { p in
            guard let q = quantities[p.id], q > 0 else { return nil }
            return (p, q)
        }
    }
    var itemCount: Int { quantities.values.reduce(0, +) }
    var total: Int { lines.reduce(0) { $0 + $1.product.price * $1.quantity } }

    func add(_ product: Product) { quantities[product.id, default: 0] += 1 }
    func remove(_ product: Product) {
        guard let q = quantities[product.id] else { return }
        quantities[product.id] = q > 1 ? q - 1 : nil
    }
    func clear() { quantities = [:] }
}

func rupees(_ value: Int) -> String { "₹\(value)" }
