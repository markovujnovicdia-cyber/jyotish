import SwiftUI
import JyotishCore

enum TithiListScope: String, CaseIterable, Identifiable {
    case natal = "Natalni", annual = "Godišnji", monthly = "Mjesečni"
    var id: String { rawValue }
}

struct TithiPageView: View {
    let output: CalculationOutput
    let zoneID: String
    let scope: TithiListScope
    let onSelectDate: (Date) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let report = output.tithiPravesha {
                switch scope {
                case .natal:
                    TithiSummaryCard(title: "Natalni tithi", phase: report.natal) {
                        LabeledContent("Trenutak", value: display(Ephemeris.date(julianDay: output.natal.julianDay)))
                    }
                    ChartDataView(chart: output.natal)
                case .annual:
                    TithiSummaryCard(title: "Tithi Praveša · \(report.annualYear.formatted(.number.grouping(.never)))", phase: report.annual.phase) {
                        LabeledContent("Početak", value: display(report.annual.date))
                        LabeledContent("Sljedeći povratak", value: display(report.nextAnnualDate))
                    }
                    ChartDataView(chart: report.annual.chart)
                case .monthly:
                    monthlyReport(report)
                }
            } else {
                TithiCard {
                    Text("Podaci Tithi Praveše nisu dostupni.")
                        .foregroundStyle(AppPalette.error)
                }
            }
        }
        .accessibilityIdentifier("tithi-page")
    }

    @ViewBuilder private func monthlyReport(_ report: TithiPraveshaReport) -> some View {
        let months = report.months.sorted { $0.monthNumber < $1.monthNumber }
        if let month = months.first(where: { $0.monthNumber == report.activeMonthNumber }) {
            TithiCard {
                Picker("Mjesec Tithi Praveše", selection: Binding(
                    get: { report.activeMonthNumber },
                    set: { number in
                        if let selected = months.first(where: { $0.monthNumber == number }) {
                            onSelectDate(selected.date)
                        }
                    }
                )) {
                    ForEach(months) { item in
                        Text("Mjesec \(item.monthNumber) · \(BirthMoment.display(item.date, zoneID: zoneID))")
                            .tag(item.monthNumber)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("tithi-month")
            }
            TithiSummaryCard(title: "Mjesečni Tithi Praveša · \(month.monthNumber)", phase: month.phase) {
                LabeledContent("Početak", value: display(month.date))
                if let following = months.first(where: { $0.monthNumber > month.monthNumber }) {
                    LabeledContent("Sljedeći ulazak", value: display(following.date))
                } else {
                    LabeledContent("Sljedeći ulazak", value: display(report.nextAnnualDate))
                }
            }
            ChartDataView(chart: month.chart)
        } else {
            TithiCard {
                Text("Mjesečni povratak nije dostupan.")
                    .foregroundStyle(AppPalette.error)
            }
        }
    }

    private func display(_ date: Date) -> String {
        BirthMoment.display(date, zoneID: zoneID, seconds: true)
    }
}

private struct TithiSummaryCard<Dates: View>: View {
    let title: String
    let phase: TithiPhase
    let dates: Dates

    init(title: String, phase: TithiPhase, @ViewBuilder dates: () -> Dates) {
        self.title = title
        self.phase = phase
        self.dates = dates()
    }

    var body: some View {
        TithiCard {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Text("\(phase.name) – \(phase.shortMeaning)")
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("tithi-name-meaning")
            LabeledContent("Paksha", value: phase.paksha)
            LabeledContent("Tithi", value: "\(phase.numberInPaksha) / 15 · \(phase.number) / 30")
                .monospacedDigit()
            LabeledContent("Protekli dio", value: String(format: "%.2f %%", phase.fractionElapsed * 100))
                .monospacedDigit()
            dates
        }
        .accessibilityIdentifier("tithi-summary")
    }
}

private struct TithiCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .font(.body)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}
