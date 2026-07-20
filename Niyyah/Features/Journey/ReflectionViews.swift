import SwiftUI
import SwiftData

/// Write or edit this week's private reflection. A gentle optional "presence" self-check (never
/// aggregated or scored) and a free-text note. Local-only, one per week.
struct WeeklyReflectionView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var note = ""
    @State private var presence: Int?

    private var prompt: LocalizedStringResource {
        SampleContent.reflectionPrompt(for: Date())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(prompt)
                        .font(NiyyahFont.callout)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }

                Section("How present did you feel? (optional)") {
                    PresenceSelector(value: $presence)
                }

                Section("Your words") {
                    TextEditor(text: $note)
                        .frame(minHeight: 140)
                        .font(NiyyahFont.body)
                }

                Section {
                    Label("Only you can see this. It never leaves your device.", systemImage: "lock")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textTertiary)
                }
            }
            .navigationTitle("This week")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() } }
            }
            .onAppear(perform: load)
        }
    }

    private func load() {
        guard let existing = model.journal?.reflection(forWeekOf: Date()) else { return }
        note = existing.note
        presence = existing.presence
    }

    private func save() {
        model.journal?.saveReflection(
            forWeekOf: Date(),
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            presence: presence
        )
        Haptics.light()
        dismiss()
    }
}

/// Five soft dots — a light, optional self-check. Tapping the selected value again clears it.
private struct PresenceSelector: View {
    @Binding var value: Int?

    var body: some View {
        HStack(spacing: Spacing.sm) {
            ForEach(1...5, id: \.self) { level in
                Button {
                    value = (value == level) ? nil : level
                } label: {
                    Circle()
                        .fill((value ?? 0) >= level ? NiyyahColor.emerald : NiyyahColor.surfaceElevated)
                        .frame(width: 30, height: 30)
                        .overlay(Circle().strokeBorder(NiyyahColor.hairline, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Presence \(level) of 5")
                .accessibilityAddTraits((value ?? 0) >= level ? [.isSelected] : [])
            }
            Spacer()
        }
    }
}

/// A simple list of past weekly reflections.
struct ReflectionHistoryView: View {
    @Query(sort: \ReflectionEntry.createdAt, order: .reverse) private var reflections: [ReflectionEntry]

    var body: some View {
        Group {
            if reflections.isEmpty {
                StatePlaceholder(
                    systemImage: "book.closed",
                    title: "No reflections yet",
                    message: "Your weekly reflections will gather here, just for you."
                )
            } else {
                List(reflections) { entry in
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(entry.weekKey)
                            .font(NiyyahFont.captionStrong)
                            .foregroundStyle(NiyyahColor.textSecondary)
                        Text(entry.note.isEmpty ? "—" : entry.note)
                            .font(NiyyahFont.body)
                            .foregroundStyle(NiyyahColor.textPrimary)
                    }
                    .padding(.vertical, 2)
                    .listRowBackground(NiyyahColor.surface)
                }
                .listStyle(.plain)
            }
        }
        .background(NiyyahColor.canvas.ignoresSafeArea())
        .navigationTitle("Reflections")
        .navigationBarTitleDisplayMode(.inline)
    }
}
