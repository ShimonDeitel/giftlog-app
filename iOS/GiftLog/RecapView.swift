import SwiftUI

/// Year-end recap — a clean card summarizing how many gifts you gave, to how many people, and your
/// standout category for the year. Shareable as an image.
struct RecapView: View {
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss

    @State private var selectedYear: Int
    @State private var shareImage: UIImage?

    private let years: [Int]

    init() {
        // `appModel` isn't available in init; we resolve years lazily in onAppear instead.
        let current = Calendar.current.component(.year, from: .now)
        _selectedYear = State(initialValue: current)
        self.years = []
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 20) {
                        yearPicker
                        recapCard
                        shareButton
                    }
                    .padding()
                }
            }
            .navigationTitle("Year Recap")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.appAccent)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
            .onAppear { fixSelectedYear() }
            .sheet(item: shareItem) { item in
                ShareSheet(items: [item.image])
            }
        }
    }

    private var availableYears: [Int] {
        let found = appModel.yearsWithGifts()
        return found.isEmpty ? [Calendar.current.component(.year, from: .now)] : found
    }

    private func fixSelectedYear() {
        let yrs = availableYears
        if !yrs.contains(selectedYear) { selectedYear = yrs.first ?? selectedYear }
    }

    private var yearPicker: some View {
        Picker("Year", selection: $selectedYear) {
            ForEach(availableYears, id: \.self) { Text(String($0)).tag($0) }
        }
        .pickerStyle(.segmented)
    }

    private var recap: Insights.Recap { appModel.recap(year: selectedYear) }

    private var recapCard: some View {
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Image(systemName: "gift.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(Color.appAccent)
                Text("\(selectedYear) in gifts")
                    .font(.title2.weight(.heavy))
            }
            .padding(.top, 6)

            if recap.giftCount == 0 {
                Text("No gifts logged for \(String(selectedYear)) yet.")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .padding(.vertical, 20)
            } else {
                HStack(spacing: 12) {
                    MetricTile(value: "\(recap.giftCount)", label: recap.giftCount == 1 ? "gift" : "gifts")
                    MetricTile(value: "\(recap.recipientCount)",
                               label: recap.recipientCount == 1 ? "person" : "people")
                }
                if let top = recap.topCategory {
                    HStack(spacing: 12) {
                        CategoryBadge(category: top, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Top category").font(.caption).foregroundStyle(.secondary)
                            Text(top.name).font(.headline)
                        }
                        Spacer()
                    }
                    .padding(14)
                    .background(Color.appCard2, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }

            Text("GiftLog")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 2)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color.appCard, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    @ViewBuilder
    private var shareButton: some View {
        if recap.giftCount > 0 {
            Button { renderAndShare() } label: {
                Label("Share recap", systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity)
            }
            .softButton()
        }
    }

    // Wrap the optional UIImage so it can drive an `.sheet(item:)`.
    private struct ShareImageItem: Identifiable { let id = UUID(); let image: UIImage }
    private var shareItem: Binding<ShareImageItem?> {
        Binding(
            get: { shareImage.map(ShareImageItem.init) },
            set: { if $0 == nil { shareImage = nil } }
        )
    }

    @MainActor
    private func renderAndShare() {
        let card = recapCard
            .frame(width: 340)
            .padding(24)
            .background(Color(uiColor: .systemBackground))
        let renderer = ImageRenderer(content: card)
        renderer.scale = UIScreen.main.scale
        if let image = renderer.uiImage {
            shareImage = image
            Haptics.tap()
        }
    }
}
