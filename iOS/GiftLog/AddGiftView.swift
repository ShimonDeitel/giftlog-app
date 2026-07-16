import SwiftUI

/// Log a gift for a recipient: name, date, category, occasion and an optional note. As you type the
/// name and pick a category, live duplicate hints warn you if you've given the same thing — or too
/// many of one category — before. This is the "never repeat a gift" core.
struct AddGiftView: View {
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss
    let recipient: Recipient

    @State private var name = ""
    @State private var date = Date()
    @State private var categoryID = GiftCategory.other.id
    @State private var occasionID = Occasion.justBecause.id
    @State private var note = ""

    private var existingFacts: [GiftFact] { appModel.facts(for: recipient) }

    private var hints: [DuplicateHint] {
        Insights.duplicateHints(existing: existingFacts,
                                draftName: name,
                                draftCategoryID: categoryID)
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Gift") {
                    TextField("What did you give?", text: $name)
                        .textInputAutocapitalization(.sentences)
                        .accessibilityIdentifier("gift-name")
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }

                if !hints.isEmpty {
                    Section {
                        ForEach(hints) { hint in
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(Color.appAccent)
                                Text(hint.message).font(.subheadline)
                            }
                        }
                    } header: {
                        Text("Heads up")
                    }
                }

                Section("Category") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(GiftCategory.all) { cat in
                                CategoryChip(category: cat, selected: cat.id == categoryID) {
                                    Haptics.tap(); categoryID = cat.id
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                }

                Section("Occasion") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Occasion.all) { occ in
                                OccasionChip(occasion: occ, selected: occ.id == occasionID) {
                                    Haptics.tap(); occasionID = occ.id
                                }
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                }

                Section("Note") {
                    TextField("Optional — reactions, sizes, ideas…", text: $note, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle("Log a Gift")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.appAccent)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                        .accessibilityIdentifier("gift-save")
                }
            }
        }
    }

    private func save() {
        guard canSave else { return }
        appModel.addGift(to: recipient, name: name, date: date,
                         categoryID: categoryID, occasionID: occasionID, note: note)
        Haptics.success()
        dismiss()
    }
}
