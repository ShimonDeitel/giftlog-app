import SwiftUI

/// A round category badge — an Apple-blue tinted disc with the category's SF Symbol.
struct CategoryBadge: View {
    let category: GiftCategory
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(Color.appAccent.opacity(0.12))
            Image(systemName: category.iconName)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(Color.appAccent)
        }
        .frame(width: size, height: size)
    }
}

/// A single gift row used in a recipient's history.
struct GiftRow: View {
    let gift: Gift

    private var dateText: String {
        gift.date.formatted(.dateTime.month(.abbreviated).day().year())
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(category: gift.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(gift.name.isEmpty ? "Untitled gift" : gift.name)
                    .font(.body.weight(.semibold))
                HStack(spacing: 6) {
                    Text(gift.occasion.name)
                    Text("·")
                    Text(dateText)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }
}

/// A row in the category-pattern breakdown: badge, name, a proportional bar, and a count.
struct CategoryBar: View {
    let item: CategoryCount
    let maxCount: Int

    private var fraction: CGFloat {
        guard maxCount > 0 else { return 0 }
        return CGFloat(item.count) / CGFloat(maxCount)
    }

    var body: some View {
        HStack(spacing: 12) {
            CategoryBadge(category: item.category, size: 32)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(item.category.name).font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(item.count)").font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.appField)
                        Capsule().fill(Color.appAccent)
                            .frame(width: max(6, geo.size.width * fraction))
                    }
                }
                .frame(height: 6)
            }
        }
    }
}

/// A small labelled metric tile used on the recap card.
struct MetricTile: View {
    let value: String
    let label: String
    var body: some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(Color.appAccent)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .background(Color.appCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

/// A selectable category chip.
struct CategoryChip: View {
    let category: GiftCategory
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: category.iconName).font(.system(size: 12, weight: .semibold))
                Text(category.name).font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(selected ? Color.appAccent : Color.appCard, in: Capsule())
            .foregroundStyle(selected ? .white : .primary)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("cat-\(category.id)")
    }
}

/// A selectable occasion chip.
struct OccasionChip: View {
    let occasion: Occasion
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: occasion.iconName).font(.system(size: 12, weight: .semibold))
                Text(occasion.name).font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(selected ? Color.appAccent : Color.appCard, in: Capsule())
            .foregroundStyle(selected ? .white : .primary)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("occ-\(occasion.id)")
    }
}

/// An empty-state placeholder with an SF Symbol, title and subtitle.
struct EmptyState: View {
    let icon: String
    let title: String
    let message: String
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 40, weight: .regular))
                .foregroundStyle(Color.appAccent)
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

/// Wraps UIActivityViewController so we can share a rendered recap image or a CSV export.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}
