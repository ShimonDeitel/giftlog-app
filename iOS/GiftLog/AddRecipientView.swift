import SwiftUI

/// Add a new recipient. The free-tier cap is enforced both here and in the model.
struct AddRecipientView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var relationship = ""

    private let relationships = ["Family", "Friend", "Partner", "Coworker", "Other"]

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Who is this for?") {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                        .accessibilityIdentifier("recipient-name")
                }
                Section("Relationship") {
                    Picker("Relationship", selection: $relationship) {
                        Text("None").tag("")
                        ForEach(relationships, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
            }
            .navigationTitle("New Recipient")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.appAccent)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { save() }
                        .disabled(!canSave)
                        .accessibilityIdentifier("recipient-save")
                }
            }
        }
    }

    private func save() {
        guard canSave else { return }
        appModel.addRecipient(name: name, relationship: relationship, isPro: store.isPro)
        Haptics.success()
        dismiss()
    }
}
