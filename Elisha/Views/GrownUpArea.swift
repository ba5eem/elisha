import SwiftUI

/// Settings live behind a parental gate, as the App Store Kids category requires.
struct GrownUpArea: View {
    @State private var passed = false

    var body: some View {
        if passed {
            GrownUpSettings()
        } else {
            ParentGateView { passed = true }
        }
    }
}

/// A multiplication question a 4 or 5 year old can't answer by chance.
struct ParentGateView: View {
    let onPass: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var a = Int.random(in: 4...9)
    @State private var b = Int.random(in: 4...9)
    @State private var entry = ""
    @State private var shakes = 0

    var body: some View {
        VStack(spacing: 22) {
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                    .font(.headline)
            }
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 54))
                .foregroundStyle(Palette.berry)
            Text("Grown-ups only")
                .font(.kid(30))
            Text("What is \(a) × \(b)?")
                .font(.kid(26, weight: .bold))
                .foregroundStyle(.secondary)
            Text(entry.isEmpty ? "–" : entry)
                .font(.kid(44))
                .frame(minWidth: 140, minHeight: 64)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(.secondarySystemBackground)))
                .modifier(Shake(animatableData: CGFloat(shakes)))
                .animation(.linear(duration: 0.4), value: shakes)

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(84), spacing: 14), count: 3), spacing: 14) {
                ForEach(1...9, id: \.self) { n in key("\(n)") { append(n) } }
                key("⌫") { if !entry.isEmpty { entry.removeLast() } }
                key("0") { append(0) }
                key("OK") { submit() }
            }
            Spacer()
        }
        .padding(24)
        .presentationDetents([.large])
    }

    private func key(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.kid(28, weight: .bold))
                .frame(width: 84, height: 64)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color(.tertiarySystemFill)))
        }
        .buttonStyle(.plain)
    }

    private func append(_ n: Int) {
        if entry.count < 3 { entry += "\(n)" }
    }

    private func submit() {
        if Int(entry) == a * b {
            onPass()
        } else {
            shakes += 1
            entry = ""
            a = Int.random(in: 4...9)
            b = Int.random(in: 4...9)
        }
    }
}

struct GrownUpSettings: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Progress") {
                    LabeledContent("Stars earned", value: "\(progress.totalStars) of \(Journey.totalGames * 3)")
                    LabeledContent("Places finished", value: "\(progress.regionsComplete) of \(Journey.regions.count)")
                    Toggle("Unlock every place and game", isOn: $progress.saved.unlockAll)
                    Button("Reset all progress", role: .destructive) { confirmReset = true }
                }

                Section {
                    Toggle("Slower speaking voice", isOn: $progress.saved.slowSpeech)
                    Button("Test the voice") {
                        Speaker.shared.blend(WordBank.shortA[0])
                    }
                } header: {
                    Text("Voice")
                } footer: {
                    Text("For a more natural voice, download an Enhanced or Premium English (US) voice in Settings › Accessibility › Spoken Content › Voices. Elisha uses the best one installed.")
                }

                Section("How Elisha teaches") {
                    Text("Children travel through 10 places, each with 10 short games. Games build from single letter sounds (first, middle and last sounds), to blending sounds into words, to reading and spelling three-letter CVC words like cat, pig and sun. Mistakes never end a game; children simply try again, and stars reward careful work.")
                        .font(.callout)
                }

                Section("Privacy") {
                    Text("Elisha works fully offline. There are no ads, no in-app purchases, no accounts, no analytics and no third-party code. Progress is saved only on this device and is never sent anywhere.")
                        .font(.callout)
                }

                Section {
                    LabeledContent("Version", value: version)
                }
            }
            .navigationTitle("For Grown-ups")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Reset all progress?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Reset", role: .destructive) { progress.reset() }
            } message: {
                Text("Stars and treasures will be cleared. This can't be undone.")
            }
        }
    }
}
