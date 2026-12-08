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
                    TithiSummaryCard(title: "Natalni tithi",
                        instant: display(Ephemeris.date(julianDay: output.natal.julianDay)),
                        phase: report.natal, chart: output.natal,
                        horaLord: report.natalHoraLord, horaError: report.natalHoraError)
                    ChartDataView(chart: output.natal, includesLagnaInList: true)
                        .accessibilityIdentifier("tithi-natal-chart")
                case .annual:
                    TithiSummaryCard(title: "Tithi Praveša · \(report.annualYear.formatted(.number.grouping(.never)))",
                        instant: display(report.annual.date), phase: report.annual.phase,
                        chart: report.annual.chart, horaLord: report.annual.horaLord,
                        horaError: report.annual.horaError)
                    ChartDataView(chart: report.annual.chart, includesLagnaInList: true)
                        .accessibilityIdentifier("tithi-annual-chart")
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
            TithiSummaryCard(title: "Mjesečni Tithi Praveša · \(month.monthNumber)",
                instant: display(month.date), phase: month.phase, chart: month.chart,
                horaLord: month.horaLord, horaError: month.horaError)
            ChartDataView(chart: month.chart, includesLagnaInList: true)
                .accessibilityIdentifier("tithi-monthly-chart")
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

private struct TithiSummaryCard: View {
    let title: String
    let instant: String
    let phase: TithiPhase
    let chart: Chart
    let horaLord: String?
    let horaError: String?
    private var lagnaNakshatra: String? {
        (try? Nakshatra.at(longitude: chart.ascendantLongitude))?.name
    }

    var body: some View {
        TithiCard {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Text(instant)
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            Text("\(phase.paksha) \(phase.name) – \(phase.shortMeaning)")
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("tithi-name-meaning")
            LabeledContent("Vladar tithija", value: phase.lord)
                .accessibilityIdentifier("tithi-lord")
            LabeledContent("Vladar hore") {
                Text(horaLord ?? horaError ?? "Hora nije dostupna.")
                    .foregroundStyle(horaLord == nil ? AppPalette.error : Color.primary)
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityIdentifier("tithi-hora-lord")
            LabeledContent("Lagna", value: AstroMath.positionDMS(chart.ascendantLongitude))
                .monospacedDigit()
                .accessibilityIdentifier("tithi-lagna")
            LabeledContent("Nakshatra lagne", value: lagnaNakshatra ?? "Nakshatra nije dostupna.")
                .accessibilityIdentifier("tithi-lagna-nakshatra")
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
