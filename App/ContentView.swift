import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: ItemStore
    @Environment(\.openURL) private var openURL
    @State private var showingAdd = false
    @State private var editing: WishItem?
    @State private var showingAbout = false
    @State private var showingResetConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    SavingsHeader(
                        total: store.totalSaved,
                        count: store.skippedCount,
                        lastResetDate: store.lastResetDate,
                        onReset: { showingResetConfirmation = true }
                    )
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                if store.items.isEmpty {
                    ContentUnavailableView(
                        "Nothing to sleep on yet",
                        systemImage: "moon.zzz",
                        description: Text("Tap + to paste a link, or share a product page to Sleep On It from Safari or any shopping app.")
                    )
                    .listRowBackground(Color.clear)
                }

                if !store.ready.isEmpty {
                    Section("Wait's over — your call") {
                        ForEach(store.ready) { row($0) }
                    }
                }

                if !store.waiting.isEmpty {
                    Section("Sleeping on it") {
                        ForEach(store.waiting) { row($0) }
                    }
                }

                if !store.decided.isEmpty {
                    Section("Decided") {
                        ForEach(store.decided) { row($0) }
                    }
                }
            }
            .navigationTitle("Sleep On It")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingAbout = true } label: { Image(systemName: "info.circle") }
                        .accessibilityLabel("About and feedback")
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                        .accessibilityLabel("Add item")
                }
            }
            .refreshable { store.reload() }
            .sheet(isPresented: $showingAdd) {
                AddItemForm(
                    urlText: "",
                    onSave: { item in
                        store.add(item)
                        showingAdd = false
                    },
                    onCancel: { showingAdd = false }
                )
            }
            .sheet(isPresented: $showingAbout) { AboutView() }
            .sheet(item: $editing) { item in
                EditItemView(item: item) { updated in
                    store.update(updated)
                    editing = nil
                } onCancel: {
                    editing = nil
                }
            }
            .confirmationDialog(
                "Reset saved total?",
                isPresented: $showingResetConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset saved total", role: .destructive) {
                    withAnimation { store.reset() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The displayed savings and skipped count will start over at zero.")
            }
        }
    }

    @ViewBuilder
    private func row(_ item: WishItem) -> some View {
        ItemRow(
            item: item,
            onOpen: { openURL(item.url) },
            onBought: { withAnimation { store.decide(item, .bought) } },
            onSkip: { withAnimation { store.decide(item, .skipped) } },
            onUndo: { withAnimation { store.decide(item, .waiting) } }
        )
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) { withAnimation { store.delete(item) } } label: {
                Label("Delete", systemImage: "trash")
            }
            Button { editing = item } label: {
                Label("Edit", systemImage: "pencil")
            }
            .tint(.orange)
            if item.status == .waiting {
                Button { withAnimation { store.decide(item, .skipped) } } label: {
                    Label("Skip", systemImage: "hand.thumbsdown")
                }
                .tint(.green)
            }
        }
        .swipeActions(edge: .leading) {
            if item.status == .waiting {
                Button { withAnimation { store.decide(item, .bought) } } label: {
                    Label("Bought", systemImage: "bag.fill")
                }
                .tint(.indigo)
            } else {
                Button { withAnimation { store.decide(item, .waiting) } } label: {
                    Label(item.status == .bought ? "Not bought" : "Undo skip", systemImage: "arrow.uturn.backward")
                }
                .tint(.gray)
            }
        }
        .contextMenu {
            Button { openURL(item.url) } label: { Label("Open link", systemImage: "safari") }
            Button { editing = item } label: { Label("Edit", systemImage: "pencil") }
            if item.status == .waiting {
                Button { store.decide(item, .bought) } label: { Label("Bought it", systemImage: "bag") }
                Button { store.decide(item, .skipped) } label: { Label("Skip it", systemImage: "hand.thumbsdown") }
            } else {
                Button { store.decide(item, .waiting) } label: { Label("Move back to waiting", systemImage: "arrow.uturn.backward") }
            }
            Button(role: .destructive) { store.delete(item) } label: { Label("Delete", systemImage: "trash") }
        }
    }
}

struct SavingsHeader: View {
    let total: Double
    let count: Int
    let lastResetDate: Date?
    let onReset: () -> Void

    private var resetDateText: String {
        let date = lastResetDate ?? Date()
        return date.formatted(.dateTime.month(.abbreviated).day().year())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Saved by sleeping on it")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.8))
            Text(total.asCurrency)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            HStack(alignment: .center, spacing: 8) {
                Text(count == 1 ? "1 thing skipped since \(resetDateText)" : "\(count) things skipped since \(resetDateText)")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.8))
                Spacer(minLength: 4)
                Button(action: onReset) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(.white.opacity(0.16), in: Circle())
                }
                .accessibilityLabel("Reset saved total")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
        )
        .padding(.vertical, 8)
    }
}
