import SwiftUI

/// Edit a recipient's name and relationship.
struct EditRecipientView: View {
    @EnvironmentObject var appModel: AppModel
    @Environment(\.dismiss) private var dismiss
    let recipient: Recipient

    @State private var name: String
    @State private var relationship: String

    private let relationships = ["Family", "Friend", "Partner", "Coworker", "Other"]

    init(recipient: Recipient) {
        self.recipient = recipient
        _name = State(initialValue: recipient.name)
        _relationship = State(initialValue: recipient.relationship)
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                }
                Section("Relationship") {
                    Picker("Relationship", selection: $relationship) {
                        Text("None").tag("")
                        ForEach(relationships, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
            }
            .navigationTitle("Edit Recipient")
            .navigationBarTitleDisplayMode(.inline)
            .tint(Color.appAccent)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") {
                        appModel.updateRecipient(recipient, name: name, relationship: relationship)
                        Haptics.success()
                        dismiss()
                    }
                    .disabled(!canSave)
                }
            }
        }
    }
}
