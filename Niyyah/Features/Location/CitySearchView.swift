import SwiftUI

/// Reusable manual city search — the graceful fallback whenever location is denied, and the picker
/// for travel destinations. Selecting a result hands a `LocationSnapshot` (with the city's own time
/// zone) back to the caller.
struct CitySearchView: View {
    var title: LocalizedStringKey = "Search for a city"
    let onSelect: (LocationSnapshot) -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                if model.citySearch.isSearching {
                    HStack(spacing: Spacing.xs) {
                        ProgressView()
                        Text("Searching…").foregroundStyle(NiyyahColor.textSecondary)
                    }
                }

                ForEach(model.citySearch.results) { result in
                    Button {
                        onSelect(result.snapshot)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(result.title)
                                .font(NiyyahFont.prayerName)
                                .foregroundStyle(NiyyahColor.textPrimary)
                            if !result.subtitle.isEmpty {
                                Text(result.subtitle)
                                    .font(NiyyahFont.caption)
                                    .foregroundStyle(NiyyahColor.textSecondary)
                            }
                        }
                    }
                }

                if query.count >= 2, model.citySearch.results.isEmpty, !model.citySearch.isSearching {
                    Text("No matching places. Try a nearby larger city.")
                        .font(NiyyahFont.caption)
                        .foregroundStyle(NiyyahColor.textSecondary)
                }
            }
            .listStyle(.plain)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: Text("City or town"))
            .task(id: query) {
                await model.citySearch.search(query)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
