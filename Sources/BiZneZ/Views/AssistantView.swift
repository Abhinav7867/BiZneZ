import SwiftUI
import SwiftData

struct AssistantView: View {
    @Query private var sales: [SaleRecord]
    @Query private var expenses: [ExpenseRecord]
    @Query private var purchases: [PurchaseRecord]
    @Query private var products: [Product]

    @State private var messages: [AssistantMessage] = []
    @State private var inputText = ""
    @FocusState private var isInputFocused: Bool

    private let suggestions = [
        "Which customers owe me the most money?",
        "Why did profit decrease this month?",
        "What are my top products?",
        "Show me expense breakdown",
        "Give me a business overview"
    ]

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader("AI Business Assistant", subtitle: "Ask questions about your business data")
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        if messages.isEmpty {
                            welcomeView
                        }

                        ForEach(messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                    }
                    .padding(24)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }

            Divider()

            HStack(spacing: 12) {
                TextField("Ask about your business...", text: $inputText)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(.background)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.primary.opacity(0.1), lineWidth: 1))
                    .focused($isInputFocused)
                    .onSubmit { sendMessage() }

                Button {
                    sendMessage()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.blue)
                .disabled(inputText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(16)
        }
        .onAppear {
            isInputFocused = true
        }
    }

    private var welcomeView: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.largeTitle)
                    .foregroundStyle(.blue)
                VStack(alignment: .leading) {
                    Text("Hi! I'm your business assistant.")
                        .font(.headline)
                    Text("I analyze your imported data to answer questions and provide insights.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Text("Try asking:")
                .font(.subheadline.weight(.medium))

            FlowLayout(spacing: 8) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button(suggestion) {
                        inputText = suggestion
                        sendMessage()
                    }
                    .buttonStyle(.bordered)
                    .font(.caption)
                }
            }
        }
        .padding(16)
        .background(Color.blue.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func sendMessage() {
        let query = inputText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return }

        messages.append(AssistantMessage(isUser: true, text: query))
        inputText = ""

        let response = AIAssistant.respond(
            to: query,
            sales: sales,
            expenses: expenses,
            purchases: purchases,
            products: products
        )

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            messages.append(AssistantMessage(isUser: false, text: response))
        }
    }
}

struct MessageBubble: View {
    let message: AssistantMessage

    var body: some View {
        HStack(alignment: .top) {
            if message.isUser { Spacer(minLength: 80) }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(AttributedString(parseMarkdown(message.text)))
                    .font(.subheadline)
                    .textSelection(.enabled)
                    .padding(12)
                    .background(message.isUser ? Color.blue.opacity(0.12) : Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Text(message.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            if !message.isUser { Spacer(minLength: 80) }
        }
    }

    private func parseMarkdown(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text)) ?? AttributedString(text)
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = arrange(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            positions.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }

        return (CGSize(width: maxWidth, height: y + rowHeight), positions)
    }
}
