import SwiftUI
import SwiftData

/// Home — the list of people you give gifts to. Tap a recipient to see their history & patterns,
/// add a new recipient (free cap of 5), or jump to the year-end recap and settings.
struct HomeView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store

    @Query(sort: \Recipient.name, order: .forward) private var recipients: [Recipient]

    @State private var showAddRecipient = false
    @State private var showSettings = false
    @State private var showRecap = false
    @State private var showPaywall = false

    private var atFreeLimit: Bool {
        !store.isPro && recipients.count >= AppModel.freeRecipientLimit
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                content
            }
            .navigationTitle("GiftLog")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { Haptics.tap(); showRecap = true } label: {
                        Image(systemName: "sparkles.rectangle.stack")
                    }
                    .accessibilityIdentifier("home-recap")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { Haptics.tap(); showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityIdentifier("home-settings")
                }
            }
            .tint(Color.appAccent)
            .sheet(isPresented: $showAddRecipient) { AddRecipientView() }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showRecap) { RecapView() }
            .sheet(isPresented: $showPaywall) { PaywallView() }
        }
    }

    @ViewBuilder
    private var content: some View {
        if recipients.isEmpty {
            VStack {
                EmptyState(icon: "person.crop.circle.badge.plus",
                           title: "No recipients yet",
                           message: "Add the first person you give gifts to and start your gift memory.")
                Button { addTapped() } label: {
                    Label("Add recipient", systemImage: "plus")
                        .frame(maxWidth: 240)
                }
                .prominentButton()
                .accessibilityIdentifier("home-add-empty")
            }
            .padding()
        } else {
            List {
                Section {
                    ForEach(recipients) { recipient in
                        NavigationLink(value: recipient) {
                            RecipientRow(recipient: recipient)
                        }
                    }
                    .onDelete(perform: deleteRecipients)
                } footer: {
                    if !store.isPro {
                        Text("\(recipients.count) of \(AppModel.freeRecipientLimit) free recipients used.")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationDestination(for: Recipient.self) { RecipientDetailView(recipient: $0) }
            .safeAreaInset(edge: .bottom) {
                Button { addTapped() } label: {
                    Label(atFreeLimit ? "Unlock unlimited recipients" : "Add recipient",
                          systemImage: atFreeLimit ? "lock.fill" : "plus")
                        .frame(maxWidth: .infinity)
                }
                .prominentButton()
                .padding(.horizontal)
                .padding(.bottom, 8)
                .accessibilityIdentifier("home-add")
            }
        }
    }

    private func addTapped() {
        Haptics.tap()
        if atFreeLimit { showPaywall = true } else { showAddRecipient = true }
    }

    private func deleteRecipients(_ offsets: IndexSet) {
        for index in offsets { appModel.deleteRecipient(recipients[index]) }
    }
}

/// A recipient row: a person glyph, their name, relationship and gift count.
private struct RecipientRow: View {
    let recipient: Recipient

    private var giftCount: Int { recipient.giftList.count }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.appAccent.opacity(0.12)).frame(width: 40, height: 40)
                Image(systemName: "person.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(recipient.name).font(.body.weight(.semibold))
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 2)
    }

    private var subtitle: String {
        let gifts = giftCount == 1 ? "1 gift" : "\(giftCount) gifts"
        if recipient.relationship.isEmpty { return gifts }
        return "\(recipient.relationship) · \(gifts)"
    }
}
