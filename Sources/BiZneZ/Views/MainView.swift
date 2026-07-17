import SwiftUI

enum NavigationSection: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case customers = "Customers"
    case expenses = "Expenses"
    case inventory = "Inventory"
    case reports = "Reports"
    case importData = "Import Data"
    case assistant = "AI Assistant"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: return "chart.bar.fill"
        case .customers: return "person.2.fill"
        case .expenses: return "indianrupeesign.circle.fill"
        case .inventory: return "shippingbox.fill"
        case .reports: return "doc.text.fill"
        case .importData: return "square.and.arrow.down.fill"
        case .assistant: return "sparkles"
        }
    }
}

struct MainView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var selection: NavigationSection = .dashboard

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
        } detail: {
            Group {
                switch selection {
                case .dashboard: DashboardView()
                case .customers: CustomersView()
                case .expenses: ExpensesView()
                case .inventory: InventoryView()
                case .reports: ReportsView()
                case .importData: ImportView()
                case .assistant: AssistantView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .navigationSplitViewStyle(.balanced)
        .onAppear {
            SampleDataLoader.loadIfEmpty(context: modelContext)
        }
    }
}

struct SidebarView: View {
    @Binding var selection: NavigationSection

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("BiZneZ")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                Text("Business Command Center")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 20)

            List(selection: $selection) {
                Section("Overview") {
                    ForEach(NavigationSection.allCases.prefix(5)) { section in
                        Label(section.rawValue, systemImage: section.icon)
                            .tag(section)
                    }
                }
                Section("Tools") {
                    ForEach(NavigationSection.allCases.suffix(2)) { section in
                        Label(section.rawValue, systemImage: section.icon)
                            .tag(section)
                    }
                }
            }
            .listStyle(.sidebar)

            Spacer()

            HStack {
                Image(systemName: "calendar")
                    .foregroundStyle(.secondary)
                Text(DateHelpers.displayFormatter.string(from: Date()))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(16)
        }
        .frame(minWidth: 220)
    }
}
