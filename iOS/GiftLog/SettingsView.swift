import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject var appModel: AppModel
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    @AppStorage("giftlog.theme") private var themeRaw = AppTheme.system.rawValue

    @State private var showPaywall = false
    @State private var showDeleteConfirm = false
    @State private var restoreMessage: String?
    @State private var exportURL: URL?

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return "GiftLog \(v)"
    }

    var body: some View {
        NavigationStack {
            Form {
                proSection
                appearanceSection
                dataSection
                aboutSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
            .tint(Color.appAccent)
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(item: exportItem) { item in ShareSheet(items: [item.url]) }
            .alert("Erase All Data?", isPresented: $showDeleteConfirm) {
                Button("Erase", role: .destructive) {
                    appModel.deleteAllData()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This permanently erases all your recipients and gifts on this device. This can't be undone.")
            }
        }
    }

    @ViewBuilder
    private var proSection: some View {
        Section {
            if store.isPro {
                HStack {
                    Label("GiftLog Pro", systemImage: "sparkles")
                    Spacer()
                    Text("Unlocked").foregroundStyle(.secondary)
                }
            } else {
                Button {
                    Haptics.tap(); showPaywall = true
                } label: {
                    HStack {
                        Label("Unlock GiftLog Pro", systemImage: "sparkles")
                        Spacer()
                        Text(store.displayPrice).foregroundStyle(.secondary)
                    }
                }
                Button("Restore Purchase") {
                    Task {
                        await store.restore()
                        restoreMessage = store.isPro ? "Restored." : "No previous purchase found."
                    }
                }
                if let restoreMessage {
                    Text(restoreMessage).font(.footnote).foregroundStyle(.secondary)
                }
            }
        } footer: {
            if !store.isPro {
                Text("One-time purchase. Unlimited recipients, occasion reminders, idea suggestions & export.")
            }
        }
    }

    private var appearanceSection: some View {
        Section("Appearance") {
            Picker("Theme", selection: $themeRaw) {
                ForEach(AppTheme.allCases) { Text($0.label).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
        }
    }

    private var dataSection: some View {
        Section {
            if store.isPro {
                Button {
                    Haptics.tap(); export()
                } label: {
                    Label("Export gift log (CSV)", systemImage: "square.and.arrow.up")
                }
            } else {
                Button {
                    Haptics.tap(); showPaywall = true
                } label: {
                    HStack {
                        Label("Export gift log", systemImage: "square.and.arrow.up")
                        Spacer()
                        Image(systemName: "lock.fill").foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Your data")
        } footer: {
            Text("Your recipients and gifts are stored privately on your device.")
        }
    }

    private var aboutSection: some View {
        Section {
            Button("Erase All Data", role: .destructive) { showDeleteConfirm = true }
            Link("Privacy Policy", destination: URL(string: "https://shimondeitel.github.io/giftlog-site/privacy.html")!)
        } footer: {
            Text(version).frame(maxWidth: .infinity, alignment: .center).padding(.top, 4)
        }
    }

    // MARK: Export

    private struct ExportItem: Identifiable { let id = UUID(); let url: URL }
    private var exportItem: Binding<ExportItem?> {
        Binding(
            get: { exportURL.map(ExportItem.init) },
            set: { if $0 == nil { exportURL = nil } }
        )
    }

    private func export() {
        let csv = appModel.exportCSV()
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("GiftLog-export.csv")
        do {
            try csv.data(using: .utf8)?.write(to: url, options: .atomic)
            exportURL = url
        } catch {
            exportURL = nil
        }
    }
}
