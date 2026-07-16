import SwiftUI

/// A recipient's full gift history plus the brainstorm aids: category patterns (so you can avoid
/// over-giving one type) and fresh ideas that steer away from categories they already receive.
struct RecipientDetailView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    let recipient: Recipient

    @State private var showAddGift = false
    @State private var showEdit = false
    @State private var showPaywall = false

    private var facts: [GiftFact] { appModel.facts(for: recipient) }
    private var categoryCounts: [CategoryCount] { Insights.categoryCounts(facts) }
    private var gifts: [Gift] {
        recipient.giftList.sorted { $0.date > $1.date }
    }
    private var usedCategories: Set<String> { Set(facts.map { $0.categoryID }) }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(spacing: 18) {
                    header
                    if !categoryCounts.isEmpty { patternsCard }
                    if store.isPro && !gifts.isEmpty { ideasCard }
                    historySection
                }
                .padding()
                .padding(.bottom, 90)
            }
        }
        .navigationTitle(recipient.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { Haptics.tap(); showEdit = true } label: {
                    Image(systemName: "pencil")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button { Haptics.tap(); showAddGift = true } label: {
                Label("Log a gift", systemImage: "plus")
                    .frame(maxWidth: .infinity)
            }
            .prominentButton()
            .padding(.horizontal)
            .padding(.bottom, 8)
            .accessibilityIdentifier("detail-add-gift")
        }
        .sheet(isPresented: $showAddGift) { AddGiftView(recipient: recipient) }
        .sheet(isPresented: $showEdit) { EditRecipientView(recipient: recipient) }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .tint(Color.appAccent)
    }

    private var header: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle().fill(Color.appAccent.opacity(0.12)).frame(width: 72, height: 72)
                Image(systemName: "person.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
            }
            Text(recipient.name).font(.title2.weight(.bold))
            Text(summary).font(.subheadline).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var summary: String {
        let n = gifts.count
        let count = n == 1 ? "1 gift logged" : "\(n) gifts logged"
        if recipient.relationship.isEmpty { return count }
        return "\(recipient.relationship) · \(count)"
    }

    private var patternsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Category patterns", systemImage: "chart.bar.fill")
                    .font(.headline)
                Spacer()
            }
            if let top = categoryCounts.first, top.count >= 2 {
                Text("Most-given: \(top.category.name). Mix it up to keep gifts feeling fresh.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(categoryCounts) { item in
                CategoryBar(item: item, maxCount: categoryCounts.first?.count ?? 1)
            }
        }
        .appCard()
    }

    @ViewBuilder
    private var ideasCard: some View {
        let ideas = GiftIdeas.suggestions(avoiding: usedCategories, limit: 4)
        if !ideas.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Label("Fresh ideas", systemImage: "lightbulb.fill").font(.headline)
                Text("Suggestions in categories you haven't tried for \(recipient.name) yet.")
                    .font(.caption).foregroundStyle(.secondary)
                ForEach(ideas) { idea in
                    HStack(spacing: 12) {
                        CategoryBadge(category: GiftCategory.byID(idea.category), size: 30)
                        Text(idea.text).font(.subheadline)
                        Spacer(minLength: 0)
                    }
                }
            }
            .appCard()
        }
    }

    @ViewBuilder
    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Gift history").font(.headline)
            if gifts.isEmpty {
                EmptyState(icon: "gift",
                           title: "No gifts yet",
                           message: "Log the first gift you've given \(recipient.name).")
            } else {
                VStack(spacing: 0) {
                    ForEach(gifts) { gift in
                        VStack(spacing: 0) {
                            GiftRow(gift: gift)
                                .contextMenu {
                                    Button(role: .destructive) {
                                        appModel.deleteGift(gift)
                                    } label: { Label("Delete", systemImage: "trash") }
                                }
                            if gift.id != gifts.last?.id {
                                Divider().padding(.leading, 52)
                            }
                        }
                    }
                }
                .appCard()

                if !store.isPro {
                    Button {
                        Haptics.tap(); showPaywall = true
                    } label: {
                        HStack {
                            Image(systemName: "lightbulb.fill")
                            Text("Get fresh idea suggestions with Pro")
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption)
                        }
                        .font(.subheadline)
                    }
                    .softButton()
                    .padding(.top, 4)
                }
            }
        }
    }
}
