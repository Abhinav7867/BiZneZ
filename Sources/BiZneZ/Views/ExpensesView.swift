import SwiftUI
import SwiftData

struct ExpensesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExpenseRecord.date, order: .reverse) private var expenses: [ExpenseRecord]
    @State private var showAddSheet = false

    private var totalExpenses: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    private var thisMonthTotal: Double {
        let start = DateHelpers.startOfMonth()
        return expenses.filter { $0.date >= start }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    SectionHeader("Expenses", subtitle: "Track and categorize business spending")
                    Spacer()
                    Button {
                        showAddSheet = true
                    } label: {
                        Label("Add Expense", systemImage: "plus")
                    }
                    .buttonStyle(.borderedProminent)
                }

                HStack(spacing: 16) {
                    MetricCard(title: "Total Expenses", value: CurrencyFormatter.formatCompact(totalExpenses), icon: "indianrupeesign.circle")
                    MetricCard(title: "This Month", value: CurrencyFormatter.formatCompact(thisMonthTotal), icon: "calendar")
                }
            }
            .padding(24)

            if expenses.isEmpty {
                EmptyStateView(
                    icon: "indianrupeesign.circle",
                    title: "No Expenses",
                    message: "Import an expenses file or add expenses manually.",
                    actionTitle: "Add Expense",
                    action: { showAddSheet = true }
                )
            } else {
                Table(expenses) {
                    TableColumn("Date") { expense in
                        Text(DateHelpers.displayFormatter.string(from: expense.date))
                    }
                    TableColumn("Category") { expense in
                        Text(expense.category)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    TableColumn("Description") { expense in
                        Text(expense.descriptionText.isEmpty ? "—" : expense.descriptionText)
                            .foregroundStyle(expense.descriptionText.isEmpty ? .secondary : .primary)
                    }
                    TableColumn("Amount") { expense in
                        Text(CurrencyFormatter.format(expense.amount))
                            .fontWeight(.medium)
                    }
                }
            }
        }
        .sheet(isPresented: $showAddSheet) {
            AddExpenseSheet()
        }
    }
}

struct AddExpenseSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var category = "General"
    @State private var descriptionText = ""
    @State private var amount = ""
    @State private var date = Date()

    private let categories = ["General", "Rent", "Salaries", "Utilities", "Transport", "Marketing", "Raw Materials", "Office", "Other"]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Add Expense")
                .font(.title2.weight(.bold))

            Form {
                DatePicker("Date", selection: $date, displayedComponents: .date)
                Picker("Category", selection: $category) {
                    ForEach(categories, id: \.self) { cat in
                        Text(cat).tag(cat)
                    }
                }
                TextField("Description", text: $descriptionText)
                TextField("Amount (₹)", text: $amount)
            }
            .formStyle(.grouped)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Save") { save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(Double(amount) == nil)
            }
        }
        .padding(24)
        .frame(width: 420)
    }

    private func save() {
        guard let value = Double(amount) else { return }
        modelContext.insert(ExpenseRecord(
            date: date,
            category: category,
            descriptionText: descriptionText,
            amount: value
        ))
        try? modelContext.save()
        dismiss()
    }
}
