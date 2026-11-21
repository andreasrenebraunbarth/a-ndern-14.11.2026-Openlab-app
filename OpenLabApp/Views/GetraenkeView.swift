import SwiftUI

private struct Drink: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let price: Double
}

struct GetraenkeView: View {
    @State private var drinks: [Drink] = [
        Drink(name: "Mate", price: 1.50),
        Drink(name: "Club-Mate", price: 2.00),
        Drink(name: "Wasser", price: 1.00),
        Drink(name: "Eistee", price: 1.00),
    ]
    
    @State private var showAddSheet = false
    @State private var newName: String = ""
    @State private var newPrice: String = ""
    
    var body: some View {
        NavigationStack {
            List(drinks) { drink in
                HStack {
                    Text(drink.name)
                    Spacer()
                    Text(drink.price, format: .currency(code: "EUR"))
                }
            }
            .navigationTitle("Getränke")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Label("Hinzufügen", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                NavigationStack {
                    Form {
                        Section("Getränk") {
                            TextField("Name", text: $newName)
                            TextField("Preis in Euro", text: $newPrice)
                                .keyboardType(.decimalPad)
                        }
                    }
                    .navigationTitle("Neues Getränk")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Abbrechen") {
                                showAddSheet = false
                                newName = ""
                                newPrice = ""
                            }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Speichern") {
                                let normalized = newPrice.replacingOccurrences(of: ",", with: ".")
                                if let price = Double(normalized), !newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    drinks.append(Drink(name: newName, price: price))
                                    showAddSheet = false
                                    newName = ""
                                    newPrice = ""
                                }
                            }
                            .disabled(newName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || Double(newPrice.replacingOccurrences(of: ",", with: ".")) == nil)
                        }
                    }
                }
            }
        }
    }
}

#Preview {
    GetraenkeView()
}
