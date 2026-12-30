import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: Settings
    var use: (UUID) -> Void = { _ in }
    @State private var login = LoginItem.isOn
    @State private var loginError: String?
    @State private var tablet = Tablet.all[0]

    var body: some View {
        Form {
            Section {
                ForEach($settings.presets) { $p in row($p) }
                Button(L("Auflösung hinzufügen", "Add resolution")) {
                    settings.presets.append(Preset(name: L("Eigene", "Custom"), width: 1280, height: 890, retina: false))
                }
            } header: {
                Text(L("Auflösungen", "Resolutions"))
            } footer: {
                Text(L("Weniger Pixel heißt weniger Daten. Retina ist schärfer, hat aber viermal so viele Pixel.",
                       "Fewer pixels mean less data. Retina is sharper but has four times the pixels."))
                    .foregroundStyle(.secondary)
            }
            Section(L("Passend zu deinem iPad", "Match your iPad")) {
                Picker(L("Modell", "Model"), selection: $tablet) {
                    ForEach(Tablet.all) { Text($0.name).tag($0) }
                }
                Button(L("Liste durch Vorschläge ersetzen", "Replace list with suggestions")) {
                    settings.presets = tablet.presets
                }
            }
            Section(L("Verhalten", "Behaviour")) {
                Toggle(L("Beim Anmelden starten", "Start at login"), isOn: Binding(get: { login }, set: setLogin))
                if let loginError { Text(loginError).foregroundStyle(.red) }
                Toggle(L("Beim Start letzte Auflösung einschalten", "Turn on the last resolution at launch"),
                       isOn: $settings.resume)
                Toggle(L("Tastenkürzel ⌃⌥⌘0 bis 9", "Shortcuts ⌃⌥⌘0 to 9"), isOn: $settings.hotKeys)
                Stepper(L("Ohne Antwort zurück nach \(settings.revertSeconds) s",
                          "Go back without an answer after \(settings.revertSeconds) s"),
                        value: $settings.revertSeconds, in: 10...60, step: 5)
            }
        }
        .formStyle(.grouped)
        .frame(width: 560, height: 620)
    }

    private func row(_ p: Binding<Preset>) -> some View {
        HStack(spacing: 8) {
            TextField("", text: p.name).labelsHidden().textFieldStyle(.roundedBorder)
                .accessibilityLabel(L("Name", "Name"))
            number(p.width, Preset.widths).accessibilityLabel(L("Breite", "Width"))
            Text("×").foregroundStyle(.secondary)
            number(p.height, Preset.heights).accessibilityLabel(L("Höhe", "Height"))
            Toggle("Retina", isOn: p.retina).toggleStyle(.checkbox)
            Button(L("Nutzen", "Use")) { use(p.wrappedValue.id) }
            Button { settings.presets.removeAll { $0.id == p.wrappedValue.id } } label: { Image(systemName: "trash") }
                .buttonStyle(.borderless)
                .disabled(settings.presets.count == 1)
                .accessibilityLabel(L("Löschen", "Delete"))
        }
    }

    private func number(_ v: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        let even = Binding(get: { v.wrappedValue },
                           set: { v.wrappedValue = min(max($0, range.lowerBound), range.upperBound) / 2 * 2 })
        return TextField("", value: even, format: .number.grouping(.never))
            .labelsHidden().textFieldStyle(.roundedBorder).multilineTextAlignment(.trailing).frame(width: 62)
    }

    private func setLogin(_ on: Bool) {
        do { try LoginItem.set(on); loginError = nil } catch { loginError = error.localizedDescription }
        login = LoginItem.isOn
    }
}
