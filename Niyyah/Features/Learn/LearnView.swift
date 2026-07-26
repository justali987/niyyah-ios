import SwiftUI

/// Pure reference content — no interpretation required. See `DivineNames` and `IslamBasics` (NiyyahKit)
/// for sourcing notes.
struct LearnView: View {
    var body: some View {
        List {
            Section {
                NavigationLink("The 99 Names of Allah") {
                    DivineNamesView()
                }
                NavigationLink("Foundations of Islam") {
                    IslamBasicsView()
                }
            }
        }
        .navigationTitle("Learn")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
    }
}

struct DivineNamesView: View {
    var body: some View {
        List {
            Section {
                ForEach(DivineNames.all) { name in
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
                        Text("\(name.id)")
                            .font(NiyyahFont.caption)
                            .foregroundStyle(NiyyahColor.textTertiary)
                            .frame(width: 22, alignment: .trailing)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(name.transliteration)
                                .font(NiyyahFont.cardTitle)
                                .foregroundStyle(NiyyahColor.textPrimary)
                            Text(name.meaning)
                                .font(NiyyahFont.caption)
                                .foregroundStyle(NiyyahColor.textSecondary)
                        }
                        Spacer(minLength: Spacing.xs)
                        Text(name.arabic)
                            .font(.system(size: 19, weight: .medium))
                            .foregroundStyle(NiyyahColor.textPrimary)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                    .listRowBackground(NiyyahColor.surface)
                }
            } footer: {
                Text("That Allah has 99 names is authentic and agreed upon (Ṣaḥīḥ al-Bukhārī 2736, Ṣaḥīḥ Muslim 2677). This specific list comes from a separate narration (Jamiʿ at-Tirmidhī 3507) graded ḍaʿīf (weak) for the naming portion — though it's the list traditionally recited across the Muslim world.")
            }
        }
        .navigationTitle("99 Names")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
    }
}

struct IslamBasicsView: View {
    var body: some View {
        List {
            Section("The Five Pillars") {
                ForEach(IslamBasics.fivePillars) { point in
                    FoundationRow(point: point)
                }
            }
            Section {
                ForEach(IslamBasics.sixArticles) { point in
                    FoundationRow(point: point)
                }
            } header: {
                Text("The Six Articles of Faith")
            } footer: {
                Text("The mainstream Sunni articulation, taught essentially identically across the overwhelming majority of the global Muslim community.")
            }
        }
        .navigationTitle("Foundations")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
    }
}

private struct FoundationRow: View {
    let point: FoundationPoint

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(point.title)
                    .font(NiyyahFont.cardTitle)
                    .foregroundStyle(NiyyahColor.textPrimary)
                Spacer(minLength: Spacing.xs)
                Text(point.arabic)
                    .font(.system(size: 16))
                    .foregroundStyle(NiyyahColor.textSecondary)
                    .environment(\.layoutDirection, .rightToLeft)
            }
            Text(point.summary)
                .font(NiyyahFont.caption)
                .foregroundStyle(NiyyahColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
        .listRowBackground(NiyyahColor.surface)
    }
}

#Preview("Learn") {
    NavigationStack { LearnView() }
}

#Preview("99 Names") {
    NavigationStack { DivineNamesView() }
}
