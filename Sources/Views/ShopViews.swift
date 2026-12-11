import SwiftUI

struct ShopView: View {
    @EnvironmentObject private var cart: CartStore
    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 16)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Product.catalog) { product in
                    VStack(spacing: 10) {
                        Image(systemName: product.symbol)
                            .font(.system(size: 40))
                            .frame(height: 70)
                        Text(product.name).font(.headline)
                        Text(rupees(product.price)).foregroundStyle(.secondary)
                        Button("Add to cart") { cart.add(product) }
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 14))
                }
            }
            .padding()
        }
        .navigationTitle(AppConfig.appName)
    }
}

struct CartView: View {
    @EnvironmentObject private var cart: CartStore

    var body: some View {
        Group {
            if cart.lines.isEmpty {
                ContentUnavailableLabel(text: "Your cart is empty")
            } else {
                List {
                    ForEach(cart.lines, id: \.product.id) { line in
                        HStack {
                            Image(systemName: line.product.symbol).frame(width: 32)
                            VStack(alignment: .leading) {
                                Text(line.product.name)
                                Text(rupees(line.product.price)).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Stepper("\(line.quantity)", onIncrement: { cart.add(line.product) },
                                    onDecrement: { cart.remove(line.product) })
                                .fixedSize()
                        }
                    }
                    Section {
                        HStack { Text("Total").bold(); Spacer(); Text(rupees(cart.total)).bold() }
                        NavigationLink("Checkout") { CheckoutView() }
                    }
                }
            }
        }
        .navigationTitle("Cart")
    }
}

struct ContentUnavailableLabel: View {
    let text: String
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "tray").font(.largeTitle).foregroundStyle(.secondary)
            Text(text).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
