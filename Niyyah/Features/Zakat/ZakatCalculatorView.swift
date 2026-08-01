import SwiftUI

/// A Zakat calculator: standard method (2.5% of zakatable wealth above the nisab threshold), entirely
/// on-device. The nisab threshold is entered manually rather than fetched from a live gold/silver
/// price feed — consistent with the rest of the app staying local-first with no background network
/// calls, and it avoids the app silently asserting a specific, time-sensitive market price as fact.
struct ZakatCalculatorView: View {
    @State private var cash: Double?
    @State private var goldSilverValue: Double?
    @State private var businessAssets: Double?
    @State private var debtsOwed: Double?
    @State private var nisabThreshold: Double?

    // Broken into explicit steps — a single chained expression of four `?? 0` coalesces plus mixed
    // +/- here was slow enough to trip the type checker in CI ("unable to type-check in reasonable
    // time"), even though the underlying arithmetic is trivial.
    private var total: Double {
        let owned: Double = (cash ?? 0) + (goldSilverValue ?? 0) + (businessAssets ?? 0)
        let owed: Double = debtsOwed ?? 0
        return owned - owed
    }

    private var nisab: Double { nisabThreshold ?? 0 }
    private var meetsNisab: Bool { nisab > 0 && total >= nisab }
    private var zakatDue: Double { meetsNisab ? total * 0.025 : 0 }

    var body: some View {
        Form {
            Section {
                amountField("Cash & savings", value: $cash)
                amountField("Gold & silver (current value)", value: $goldSilverValue)
                amountField("Business assets", value: $businessAssets)
            } header: {
                Text("What you own")
            }

            Section {
                amountField("Debts you owe others", value: $debtsOwed)
            } header: {
                Text("Subtracted")
            }

            Section {
                amountField("Nisab threshold", value: $nisabThreshold)
            } header: {
                Text("Nisab")
            } footer: {
                Text("Zakat is only due once your zakatable wealth reaches the nisab — traditionally the value of 87.48g of gold or 612.36g of silver. Prices change daily, so enter today's value yourself from your local zakat authority or a current gold/silver price source; Rahmah doesn't fetch live market data.")
            }

            Section {
                resultRow("Zakatable wealth", total)
                HStack {
                    Text("Meets nisab?")
                    Spacer()
                    Text(meetsNisab ? "Yes" : "Not yet")
                        .foregroundStyle(meetsNisab ? NiyyahColor.emerald : NiyyahColor.textSecondary)
                }
                resultRow("Zakat due (2.5%)", zakatDue, emphasized: true)
            } header: {
                Text("Result")
            }
        }
        .navigationTitle("Zakat calculator")
        .navigationBarTitleDisplayMode(.inline)
        .scrollContentBackground(.hidden)
        .background(NiyyahColor.canvas.ignoresSafeArea())
    }

    private func amountField(_ label: LocalizedStringKey, value: Binding<Double?>) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(NiyyahColor.textSecondary)
        }
    }

    private func resultRow(_ label: LocalizedStringKey, _ value: Double, emphasized: Bool = false) -> some View {
        HStack {
            Text(label)
            Spacer()
            Text(value, format: .number.precision(.fractionLength(2)))
                .font(emphasized ? NiyyahFont.cardTitle : NiyyahFont.body)
                .foregroundStyle(emphasized ? NiyyahColor.accent : NiyyahColor.textPrimary)
                .monospacedDigit()
        }
    }
}

#Preview {
    NavigationStack { ZakatCalculatorView() }
}
