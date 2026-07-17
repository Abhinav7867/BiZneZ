import SwiftUI
import SwiftData
import AppKit
import UniformTypeIdentifiers

struct ImportView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selectedType: ImportType = .sales
    @State private var importStatus: String?
    @State private var isError = false
    @State private var isImporting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                SectionHeader("Import Data", subtitle: "Bring your existing business data into BiZneZ")

                Picker("Data Type", selection: $selectedType) {
                    ForEach(ImportType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 500)

                importInstructions

                HStack(spacing: 16) {
                    Button {
                        openFilePicker()
                    } label: {
                        Label("Choose File", systemImage: "doc.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isImporting)

                    Button("Load Sample Data") {
                        loadSampleData()
                    }
                    .buttonStyle(.bordered)
                }

                if let status = importStatus {
                    HStack {
                        Image(systemName: isError ? "xmark.circle.fill" : "checkmark.circle.fill")
                            .foregroundStyle(isError ? .red : .green)
                        Text(status)
                            .font(.subheadline)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background((isError ? Color.red : Color.green).opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                supportedFormats
            }
            .padding(24)
        }
    }

    private var importInstructions: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Expected Columns for \(selectedType.rawValue)")
                .font(.headline)

            Text(columnGuide(for: selectedType))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.background)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary.opacity(0.06), lineWidth: 1))
        }
    }

    private var supportedFormats: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Supported Formats")
                .font(.headline)
            Label("CSV (.csv) — export from Excel via File → Save As", systemImage: "doc.text")
            Label("Excel (.xlsx) — native Excel workbook support", systemImage: "tablecells")
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
    }

    private func columnGuide(for type: ImportType) -> String {
        switch type {
        case .sales:
            return "date, customer, product, quantity, unit_price, cost_price, amount_paid, payment_due_date, city, invoice_number"
        case .purchases:
            return "date, supplier, product, quantity, unit_cost"
        case .expenses:
            return "date, category, description, amount"
        case .customers:
            return "name, city, phone, email"
        case .inventory:
            return "product, current_stock, minimum_stock, unit_cost, selling_price"
        }
    }

    private func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.allowedContentTypes = [.commaSeparatedText, .spreadsheet, UTType(filenameExtension: "xlsx")!]
        panel.message = "Select a \(selectedType.rawValue) file to import"

        guard panel.runModal() == .OK, let url = panel.url else { return }
        importFile(at: url)
    }

    private func importFile(at url: URL) {
        isImporting = true
        defer { isImporting = false }

        do {
            let count: Int
            switch selectedType {
            case .sales:
                let records = try CSVImporter.importSales(from: url)
                records.forEach { modelContext.insert($0) }
                SampleDataLoader.syncCustomers(from: records, context: modelContext)
                count = records.count
            case .purchases:
                let records = try CSVImporter.importPurchases(from: url)
                records.forEach { modelContext.insert($0) }
                count = records.count
            case .expenses:
                let records = try CSVImporter.importExpenses(from: url)
                records.forEach { modelContext.insert($0) }
                count = records.count
            case .customers:
                let records = try CSVImporter.importCustomers(from: url)
                records.forEach { modelContext.insert($0) }
                count = records.count
            case .inventory:
                let records = try CSVImporter.importInventory(from: url)
                records.forEach { modelContext.insert($0) }
                count = records.count
            }
            try modelContext.save()
            SampleDataLoader.refreshAlerts(context: modelContext)
            importStatus = "Successfully imported \(count) \(selectedType.rawValue.lowercased()) records."
            isError = false
        } catch {
            importStatus = error.localizedDescription
            isError = true
        }
    }

    private func loadSampleData() {
        if let url = Bundle.module.url(forResource: resourceName(for: selectedType), withExtension: "csv", subdirectory: "Resources") {
            importFile(at: url)
        } else {
            importStatus = "Sample file not found for \(selectedType.rawValue)."
            isError = true
        }
    }

    private func resourceName(for type: ImportType) -> String {
        switch type {
        case .sales: return "sales"
        case .purchases: return "purchases"
        case .expenses: return "expenses"
        case .customers: return "customers"
        case .inventory: return "inventory"
        }
    }
}
