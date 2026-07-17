# BiZneZ — Business Command Center for macOS

A native macOS app that gives business owners a single dashboard to manage the important parts of their business. Import your existing Excel/CSV data and get instant financial analytics, business insights, and an AI assistant — all running locally on your Mac.

![Platform](https://img.shields.io/badge/platform-macOS%2014+-blue)
![Swift](https://img.shields.io/badge/Swift-5.9+-orange)
![License](https://img.shields.io/badge/license-MIT-green)

## The Problem

Business owners have information scattered across Excel files, WhatsApp, email, accounting software, CRM, inventory systems, and bank statements. **BiZneZ** brings everything into one decision-making dashboard.

## Features (MVP)

| Feature | Description |
|---------|-------------|
| **Sales Dashboard** | Revenue, gross/net profit, growth %, top products & customers |
| **Customer Management** | Customer database, purchases, outstanding payments, overdue tracking |
| **Expense Management** | Import or manually add expenses with category analytics |
| **Inventory** | Stock levels, low-stock alerts, purchase history |
| **Business Reports** | Daily, weekly, monthly, and annual financial reports |
| **AI Assistant** | Ask natural-language questions about your business data |
| **Business Insights** | Auto-generated insights from your imported data |
| **Data Import** | CSV and Excel (.xlsx) import for sales, purchases, expenses, customers, inventory |

## Killer Feature: Business Intelligence

Import your existing data and BiZneZ automatically generates insights like:

- 📈 Sales increased 18% this month
- ⚠️ 32% of receivables come from only 5 customers
- 🔴 Customer XYZ has not paid for 73 days
- 💡 Product A has high sales but low profit margin
- 📍 Mumbai is your fastest-growing market

## Tech Stack

- **SwiftUI** — Native macOS interface
- **SwiftData** — Local data persistence
- **Charts** — Revenue and profit visualizations
- **CoreXLSX** — Native Excel file import
- **Rule-based AI Assistant** — Query your data in plain English (no cloud required)

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15.0 or later
- Swift 5.9+

## Getting Started

### Option 1: Swift Package Manager (Quick)

```bash
# Clone the repository
git clone https://github.com/yourusername/BiZneZ.git
cd BiZneZ

# Resolve dependencies and build
swift build

# Run the app
swift run BiZneZ
```

### Option 2: Xcode

1. Open the project folder in Terminal and run `swift package generate-xcodeproj` (or open `Package.swift` directly in Xcode 15+)
2. Select the **BiZneZ** scheme
3. Press **⌘R** to build and run

On first launch, the app loads sample business data so you can explore all features immediately.

## Importing Your Data

Go to **Import Data** in the sidebar and choose your file type:

### Sales File Columns
```
date, customer, product, quantity, unit_price, cost_price, amount_paid, payment_due_date, city, invoice_number
```

### Purchases File Columns
```
date, supplier, product, quantity, unit_cost
```

### Expenses File Columns
```
date, category, description, amount
```

### Inventory File Columns
```
product, current_stock, minimum_stock, unit_cost, selling_price
```

**Supported formats:** `.csv` and `.xlsx`

> **Tip:** In Excel, use **File → Save As → CSV** if you prefer CSV format.

## AI Assistant Examples

Ask questions like:

- *"Which customers owe me the most money?"*
- *"Why did profit decrease this month?"*
- *"What are my top products?"*
- *"Show me expense breakdown"*
- *"Give me a business overview"*

## Project Structure

```
BiZneZ/
├── Package.swift
├── Sources/BiZneZ/
│   ├── BiZneZApp.swift          # App entry point
│   ├── Models/                   # SwiftData models
│   ├── Services/                 # Import, analytics, insights, AI
│   ├── Views/                    # SwiftUI views
│   ├── Utilities/                # Currency & date helpers
│   └── Resources/                # Sample CSV data
└── README.md
```

## Roadmap

- [ ] BizGraph — Visual business relationship map
- [ ] BizFlow — Business process automation
- [ ] Cloud sync with PostgreSQL
- [ ] WhatsApp payment reminders
- [ ] GST report integration
- [ ] LLM-powered AI assistant (OpenAI / local models)

## License

MIT License — feel free to use and modify for your business.

---

Built with ❤️ for growing Indian businesses.
