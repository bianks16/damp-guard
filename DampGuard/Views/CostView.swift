import SwiftUI

struct CostView: View {
    @EnvironmentObject var store: AppStore
    @State private var editing: CostLine?
    @State private var showAdd = false

    private var book: CostBook { store.data.costBook }
    private var currency: String { book.currencySymbol }
    private let symbols = ["$", "€", "£", "₽", "¥", "zł"]

    private var materials: [CostLine] { book.lines.filter { $0.category == .material } }
    private var services: [CostLine] { book.lines.filter { $0.category == .service } }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: Theme.Space.m) {
                    totalCard
                    currencyCard
                    if !materials.isEmpty { group("Materials", materials, .material) }
                    if !services.isEmpty { group("Services", services, .service) }
                    ActionButton(title: "Add Line", systemImage: "plus", kind: .secondary) { showAdd = true }
                    DisclaimerBanner()
                }
                .padding(Theme.Space.m)
                .padding(.bottom, 24)
            }
        }
        .navigationBarTitle("Cost Estimate", displayMode: .large)
        .sheet(isPresented: $showAdd) { CostEditorSheet(existing: nil).environmentObject(store) }
        .sheet(item: $editing) { line in CostEditorSheet(existing: line).environmentObject(store) }
    }

    private var totalCard: some View {
        Card(tint: Theme.cyan.opacity(0.45)) {
            VStack(spacing: 6) {
                Text("ESTIMATED TOTAL").font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                Text("\(currency)\(Formatters.int(Int(book.grandTotal)))")
                    .font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundColor(Theme.cyan)
                HStack(spacing: 16) {
                    Text("Materials \(currency)\(Formatters.int(Int(materials.reduce(0){$0+$1.total})))")
                    Text("Services \(currency)\(Formatters.int(Int(services.reduce(0){$0+$1.total})))")
                }
                .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var currencyCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Currency", systemImage: "coloncurrencysign.circle")
                HStack(spacing: 8) {
                    ForEach(symbols, id: \.self) { s in
                        ChoiceChip(title: s, selected: currency == s, color: Theme.blue) { store.setCurrency(s) }
                    }
                }
            }
        }
    }

    private func group(_ title: String, _ lines: [CostLine], _ cat: CostCategory) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: title, systemImage: cat.icon)
            ForEach(lines) { line in
                Button(action: { editing = line }) {
                    HStack(spacing: 12) {
                        Button(action: { var l = line; l.include.toggle(); store.updateCostLine(l) }) {
                            Image(systemName: line.include ? "checkmark.square.fill" : "square")
                                .font(.system(size: 20)).foregroundColor(line.include ? cat.color : Theme.textMuted)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(line.title).font(Theme.semibold(14)).foregroundColor(line.include ? Theme.textPrimary : Theme.textMuted)
                            Text("\(Formatters.decimal(line.qty, digits: line.qty == line.qty.rounded() ? 0 : 1)) \(line.unit) × \(currency)\(Formatters.int(Int(line.unitPrice)))")
                                .font(Theme.caption(11)).foregroundColor(Theme.textMuted)
                        }
                        Spacer()
                        Text("\(currency)\(Formatters.int(Int(line.total)))")
                            .font(Theme.semibold(15)).foregroundColor(line.include ? Theme.textPrimary : Theme.textMuted)
                    }
                    .padding(Theme.Space.s + 2)
                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surface))
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}

// MARK: - Editor

private struct CostEditorSheet: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.presentationMode) private var presentationMode
    let existing: CostLine?

    @State private var title = ""
    @State private var category: CostCategory = .material
    @State private var unit = "unit"
    @State private var unitPrice: Double = 50
    @State private var qty: Double = 1
    @State private var didInit = false

    private var isEditing: Bool { existing != nil }
    private var currency: String { store.data.costBook.currencySymbol }

    var body: some View {
        NavigationView {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: Theme.Space.m) {
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Line item", systemImage: "tag.fill")
                                TextField("Title", text: $title)
                                    .font(Theme.body(16)).foregroundColor(Theme.textPrimary).padding(10)
                                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                                HStack(spacing: 8) {
                                    ForEach(CostCategory.allCases) { c in
                                        ChoiceChip(title: c.label, icon: c.icon, selected: category == c, color: c.color) { category = c }
                                    }
                                }
                                TextField("Unit (e.g. m², unit, day)", text: $unit)
                                    .font(Theme.body(15)).foregroundColor(Theme.textPrimary).padding(10)
                                    .background(RoundedRectangle(cornerRadius: Theme.Radius.s).fill(Theme.surfaceAlt))
                            }
                        }
                        Card {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeader(title: "Price & quantity", systemImage: "number")
                                HStack(spacing: 12) {
                                    NumberField(title: "Unit price (\(currency))", value: $unitPrice, range: 0...100000, step: 5, digits: 0, tint: Theme.blue)
                                    NumberField(title: "Quantity", value: $qty, range: 0...1000, step: 1, digits: 1, tint: Theme.cyan)
                                }
                                Text("Line total: \(currency)\(Formatters.int(Int(unitPrice * qty)))")
                                    .font(Theme.semibold(15)).foregroundColor(Theme.cyan)
                            }
                        }
                        ActionButton(title: isEditing ? "Save" : "Add", systemImage: "checkmark.circle.fill", kind: .cyan) { save() }
                            .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                        if isEditing {
                            ActionButton(title: "Delete", systemImage: "trash", kind: .danger) {
                                if let e = existing { store.deleteCostLine(e) }
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                    }
                    .padding(Theme.Space.m)
                }
            }
            .navigationBarTitle(isEditing ? "Edit Line" : "Add Line", displayMode: .inline)
            .navigationBarItems(leading: Button("Cancel") { presentationMode.wrappedValue.dismiss() }.foregroundColor(Theme.textSecondary))
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !didInit else { return }; didInit = true
            if let e = existing { title = e.title; category = e.category; unit = e.unit; unitPrice = e.unitPrice; qty = e.qty }
        }
    }

    private func save() {
        var line = existing ?? CostLine(title: "", category: category, unit: unit, unitPrice: unitPrice, qty: qty)
        line.title = title.trimmingCharacters(in: .whitespaces)
        line.category = category
        line.unit = unit.isEmpty ? "unit" : unit
        line.unitPrice = unitPrice
        line.qty = qty
        if isEditing { store.updateCostLine(line) } else { store.addCostLine(line) }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        presentationMode.wrappedValue.dismiss()
    }
}
