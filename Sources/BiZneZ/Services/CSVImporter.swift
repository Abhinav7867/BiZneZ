import Foundation
import CoreXLSX

enum ImportType: String, CaseIterable {
    case sales = "Sales"
    case purchases = "Purchases"
    case expenses = "Expenses"
    case customers = "Customers"
    case inventory = "Inventory"
}

enum ImportError: LocalizedError {
    case unsupportedFormat
    case emptyFile
    case missingColumns([String])
    case parseFailed(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedFormat: return "Unsupported file format. Use CSV or XLSX."
        case .emptyFile: return "The file appears to be empty."
        case .missingColumns(let cols): return "Missing required columns: \(cols.joined(separator: ", "))"
        case .parseFailed(let msg): return "Failed to parse file: \(msg)"
        }
    }
}

struct CSVImporter {
    static func parseRows(from url: URL) throws -> [[String]] {
        let ext = url.pathExtension.lowercased()
        if ext == "xlsx" {
            return try parseXLSX(from: url)
        } else if ext == "csv" || ext == "txt" {
            return try parseCSV(from: url)
        }
        throw ImportError.unsupportedFormat
    }

    static func parseCSV(from url: URL) throws -> [[String]] {
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            throw ImportError.parseFailed("Could not read file as UTF-8 text")
        }
        if content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw ImportError.emptyFile
        }
        return parseCSVContent(content)
    }

    static func parseCSVContent(_ content: String) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false
        var i = content.startIndex

        while i < content.endIndex {
            let char = content[i]
            if char == "\"" {
                let next = content.index(after: i)
                if inQuotes && next < content.endIndex && content[next] == "\"" {
                    currentField.append("\"")
                    i = content.index(after: next)
                } else {
                    inQuotes.toggle()
                }
            } else if char == "," && !inQuotes {
                currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
                currentField = ""
            } else if (char == "\n" || char == "\r") && !inQuotes {
                currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
                if !currentRow.allSatisfy({ $0.isEmpty }) {
                    rows.append(currentRow)
                }
                currentRow = []
                currentField = ""
                if char == "\r" {
                    let next = content.index(after: i)
                    if next < content.endIndex && content[next] == "\n" {
                        i = next
                    }
                }
            } else {
                currentField.append(char)
            }
            i = content.index(after: i)
        }

        currentRow.append(currentField.trimmingCharacters(in: .whitespaces))
        if !currentRow.allSatisfy({ $0.isEmpty }) {
            rows.append(currentRow)
        }
        return rows
    }

    static func parseXLSX(from url: URL) throws -> [[String]] {
        guard let file = XLSXFile(filepath: url.path) else {
            throw ImportError.parseFailed("Invalid XLSX file")
        }
        let sharedStrings = try file.parseSharedStrings()
        guard let path = try file.parseWorksheetPaths().first else {
            throw ImportError.emptyFile
        }
        let worksheet = try file.parseWorksheet(at: path)
        var rows: [[String]] = []

        for row in worksheet.data?.rows ?? [] {
            var cells: [String] = []
            for cell in row.cells {
                let value = cell.stringValue(sharedStrings) ?? cell.value ?? ""
                cells.append(value)
            }
            if !cells.allSatisfy({ $0.isEmpty }) {
                rows.append(cells)
            }
        }
        if rows.isEmpty { throw ImportError.emptyFile }
        return rows
    }

    static func headerIndexMap(from headers: [String]) -> [String: Int] {
        var map: [String: Int] = [:]
        for (index, header) in headers.enumerated() {
            let normalized = header.lowercased()
                .replacingOccurrences(of: " ", with: "_")
                .replacingOccurrences(of: "-", with: "_")
            map[normalized] = index
            map[header.lowercased()] = index
        }
        return map
    }

    static func value(from row: [String], map: [String: Int], keys: [String]) -> String {
        for key in keys {
            if let index = map[key], index < row.count {
                return row[index].trimmingCharacters(in: .whitespaces)
            }
        }
        return ""
    }

    static func doubleValue(from row: [String], map: [String: Int], keys: [String]) -> Double {
        let raw = value(from: row, map: map, keys: keys)
            .replacingOccurrences(of: "₹", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
        return Double(raw) ?? 0
    }

    static func importSales(from url: URL) throws -> [SaleRecord] {
        let rows = try parseRows(from: url)
        guard rows.count > 1 else { throw ImportError.emptyFile }
        let headers = rows[0]
        let map = headerIndexMap(from: headers)

        let required = ["customer", "product", "quantity", "unit_price"]
        let missing = required.filter { map[$0] == nil && map[$0.replacingOccurrences(of: "_", with: " ")] == nil }
        if missing.count == required.count { throw ImportError.missingColumns(required) }

        var sales: [SaleRecord] = []
        for row in rows.dropFirst() {
            let customer = value(from: row, map: map, keys: ["customer", "customer_name", "client"])
            let product = value(from: row, map: map, keys: ["product", "product_name", "item"])
            if customer.isEmpty && product.isEmpty { continue }

            let dateStr = value(from: row, map: map, keys: ["date", "sale_date", "invoice_date"])
            let date = DateHelpers.parseDate(dateStr) ?? Date()
            let qty = doubleValue(from: row, map: map, keys: ["quantity", "qty", "units"])
            let price = doubleValue(from: row, map: map, keys: ["unit_price", "price", "selling_price", "rate"])
            let cost = doubleValue(from: row, map: map, keys: ["cost_price", "cost", "purchase_price"])
            let paid = doubleValue(from: row, map: map, keys: ["amount_paid", "paid", "payment"])
            let dueStr = value(from: row, map: map, keys: ["payment_due_date", "due_date", "due"])
            let city = value(from: row, map: map, keys: ["city", "location", "region"])
            let invoice = value(from: row, map: map, keys: ["invoice", "invoice_number", "invoice_no"])

            sales.append(SaleRecord(
                date: date,
                customerName: customer.isEmpty ? "Unknown" : customer,
                productName: product.isEmpty ? "Unknown" : product,
                quantity: qty > 0 ? qty : 1,
                unitPrice: price,
                costPrice: cost,
                amountPaid: paid,
                paymentDueDate: dueStr.isEmpty ? nil : DateHelpers.parseDate(dueStr),
                city: city,
                invoiceNumber: invoice
            ))
        }
        return sales
    }

    static func importPurchases(from url: URL) throws -> [PurchaseRecord] {
        let rows = try parseRows(from: url)
        guard rows.count > 1 else { throw ImportError.emptyFile }
        let map = headerIndexMap(from: rows[0])

        return rows.dropFirst().compactMap { row in
            let supplier = value(from: row, map: map, keys: ["supplier", "supplier_name", "vendor"])
            let product = value(from: row, map: map, keys: ["product", "product_name", "item"])
            guard !supplier.isEmpty || !product.isEmpty else { return nil }

            let dateStr = value(from: row, map: map, keys: ["date", "purchase_date"])
            return PurchaseRecord(
                date: DateHelpers.parseDate(dateStr) ?? Date(),
                supplierName: supplier.isEmpty ? "Unknown" : supplier,
                productName: product.isEmpty ? "Unknown" : product,
                quantity: doubleValue(from: row, map: map, keys: ["quantity", "qty"]),
                unitCost: doubleValue(from: row, map: map, keys: ["unit_cost", "cost", "price"])
            )
        }
    }

    static func importExpenses(from url: URL) throws -> [ExpenseRecord] {
        let rows = try parseRows(from: url)
        guard rows.count > 1 else { throw ImportError.emptyFile }
        let map = headerIndexMap(from: rows[0])

        return rows.dropFirst().compactMap { row in
            let category = value(from: row, map: map, keys: ["category", "type"])
            let amount = doubleValue(from: row, map: map, keys: ["amount", "expense", "cost"])
            guard amount > 0 else { return nil }

            let dateStr = value(from: row, map: map, keys: ["date", "expense_date"])
            let desc = value(from: row, map: map, keys: ["description", "details", "note"])
            return ExpenseRecord(
                date: DateHelpers.parseDate(dateStr) ?? Date(),
                category: category.isEmpty ? "General" : category,
                descriptionText: desc,
                amount: amount
            )
        }
    }

    static func importCustomers(from url: URL) throws -> [Customer] {
        let rows = try parseRows(from: url)
        guard rows.count > 1 else { throw ImportError.emptyFile }
        let map = headerIndexMap(from: rows[0])

        return rows.dropFirst().compactMap { row in
            let name = value(from: row, map: map, keys: ["name", "customer", "customer_name"])
            guard !name.isEmpty else { return nil }
            return Customer(
                name: name,
                city: value(from: row, map: map, keys: ["city", "location"]),
                phone: value(from: row, map: map, keys: ["phone", "mobile", "contact"]),
                email: value(from: row, map: map, keys: ["email", "email_address"])
            )
        }
    }

    static func importInventory(from url: URL) throws -> [Product] {
        let rows = try parseRows(from: url)
        guard rows.count > 1 else { throw ImportError.emptyFile }
        let map = headerIndexMap(from: rows[0])

        return rows.dropFirst().compactMap { row in
            let name = value(from: row, map: map, keys: ["product", "product_name", "item", "name"])
            guard !name.isEmpty else { return nil }
            return Product(
                name: name,
                currentStock: doubleValue(from: row, map: map, keys: ["current_stock", "stock", "quantity"]),
                minimumStock: doubleValue(from: row, map: map, keys: ["minimum_stock", "min_stock", "reorder_level"]),
                unitCost: doubleValue(from: row, map: map, keys: ["unit_cost", "cost"]),
                sellingPrice: doubleValue(from: row, map: map, keys: ["selling_price", "price", "unit_price"])
            )
        }
    }
}
