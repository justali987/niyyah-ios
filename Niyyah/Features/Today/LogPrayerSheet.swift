import SwiftUI

/// The optional-detail sheet for a single prayer: mark on-time vs late and add context (in
/// congregation, at the mosque, travelling), or edit/undo an existing log. Deliberately warm and
/// private — the footer reminds the user this stays on their device, and there is no "missed" action.
struct LogPrayerSheet: View {
    let prayer: Prayer
    let prayerDate: Date

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var status: PrayerStatus = .onTime
    @State private var congregation = false
    @State private var atMosque = false
    @State private var travelling = false
    @State private var isExisting = false

    private var timeString: String {
        PrayerTimeFormatter.time(prayerDate, timeZone: model.settings.effectiveLocation.timeZone, locale: model.settings.locale)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    header

                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("How did it go?").font(NiyyahFont.sectionTitle)
                        Picker("Status", selection: $status) {
                            Text("On time").tag(PrayerStatus.onTime)
                            Text("Late").tag(PrayerStatus.late)
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("Anything to note? (optional)").font(NiyyahFont.sectionTitle)
                        WrapChips() {
                            ChoiceChip(title: "In congregation", systemImage: "person.3", isOn: congregation) {
                                congregation.toggle()
                            }
                            ChoiceChip(title: "At the mosque", systemImage: "building.columns", isOn: atMosque) {
                                atMosque.toggle()
                                if atMosque { congregation = true }
                            }
                            ChoiceChip(title: "Travelling", systemImage: "airplane", isOn: travelling) {
                                travelling.toggle()
                            }
                        }
                    }

                    Button(isExisting ? "Update" : "I prayed") { save() }
                        .buttonStyle(PrimaryButtonStyle(tint: NiyyahColor.emerald))

                    if isExisting {
                        Button(role: .destructive) { remove() } label: {
                            Text("Remove this log").frame(maxWidth: .infinity)
                        }
                        .foregroundStyle(NiyyahColor.attention)
                    }

                    Label("Only you can see this. It stays on your device.", systemImage: "lock")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(Spacing.screenMargin)
            }
            .background(NiyyahColor.canvas)
            .navigationTitle(Text(prayer.displayNameKey(on: prayerDate)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear(perform: load)
    }

    private var header: some View {
        HStack(spacing: Spacing.sm) {
            ZStack {
                Circle().fill(NiyyahColor.emeraldSoft).frame(width: 46, height: 46)
                Image(systemName: prayer.symbolName).foregroundStyle(NiyyahColor.emerald)
            }
            VStack(alignment: .leading) {
                Text(prayer.displayNameKey(on: prayerDate)).font(NiyyahFont.heroTitle)
                Text(timeString).font(NiyyahFont.callout).foregroundStyle(NiyyahColor.textSecondary)
            }
        }
    }

    private func load() {
        travelling = model.settings.isTravelling
        guard let journal = model.journal else { return }
        let dayKey = DayKey.string(for: prayerDate, timeZone: model.settings.effectiveLocation.timeZone)
        if let existing = journal.existingLog(prayer: prayer, dayKey: dayKey) {
            isExisting = true
            status = existing.status
            congregation = existing.congregation
            atMosque = existing.atMosque
            travelling = existing.travelling
        }
    }

    private func save() {
        model.journal?.log(
            prayer,
            prayerDate: prayerDate,
            status: status,
            congregation: congregation,
            atMosque: atMosque,
            travelling: travelling
        )
        Haptics.success()
        dismiss()
    }

    private func remove() {
        let dayKey = DayKey.string(for: prayerDate, timeZone: model.settings.effectiveLocation.timeZone)
        model.journal?.removeLog(prayer, dayKey: dayKey)
        Haptics.light()
        dismiss()
    }
}

/// A minimal wrapping layout for the choice chips so they flow onto multiple lines on small screens
/// and in Arabic. Uses SwiftUI's native `Layout` — RTL-safe because it positions by the proposed
/// width, not by absolute left/right.
struct WrapChips: Layout {
    var spacing: CGFloat = Spacing.xs

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var rowWidth: CGFloat = 0
        var rowHeight: CGFloat = 0
        var totalHeight: CGFloat = 0
        var totalWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if rowWidth + size.width > maxWidth, rowWidth > 0 {
                totalHeight += rowHeight + spacing
                totalWidth = max(totalWidth, rowWidth - spacing)
                rowWidth = 0
                rowHeight = 0
            }
            rowWidth += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        totalHeight += rowHeight
        totalWidth = max(totalWidth, rowWidth - spacing)
        return CGSize(width: min(totalWidth, maxWidth), height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: bounds.minX + x, y: bounds.minY + y),
                proposal: ProposedViewSize(size)
            )
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
