import SwiftUI
import JyotishCore

enum SahamaListScope: String, CaseIterable, Identifiable {
    case natal = "Natalne", annual = "Godišnje", monthly = "Mjesečne"
    var id: String { rawValue }
    var calculationKind: CalculationKind {
        switch self {
        case .natal: return .natal
        case .annual: return .annual
        case .monthly: return .masa
        }
    }
}

struct SahamaPageView: View {
    let output: CalculationOutput
    let zoneID: String
    let scope: SahamaListScope
    @Binding var selectedMonth: Int

    private var availableMonths: [Int] { output.monthlySahamas.keys.sorted() }
    private var monthNumber: Int {
        availableMonths.contains(selectedMonth) ? selectedMonth : (availableMonths.first ?? 1)
    }
    private var report: SahamaAnalysisReport? {
        switch scope {
        case .natal: return output.natalSahamas
        case .annual: return output.annualSahamas
        case .monthly: return output.monthlySahamas[monthNumber]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if scope == .monthly && !availableMonths.isEmpty {
                SahamaCard {
                    Picker("Mjesec", selection: Binding(
                        get: { monthNumber }, set: { selectedMonth = $0 }
                    )) {
                        ForEach(availableMonths, id: \.self) { number in
                            Text(monthLabel(number)).tag(number)
                        }
                    }
                    .pickerStyle(.menu)
                    .accessibilityIdentifier("sahama-month")
                }
            }
            if let report {
                SahamaReportView(report: report, title: "\(scope.rawValue) sahame")
            } else {
                SahamaCard {
                    Text("Podaci sahama nisu dostupni.")
                        .foregroundStyle(AppPalette.error)
                }
            }
        }
        .accessibilityIdentifier("sahama-page")
    }

    private func monthLabel(_ number: Int) -> String {
        guard let month = output.months.first(where: { $0.monthNumber == number }) else {
            return "Mjesec \(number)"
        }
        return "Mjesec \(number) · \(BirthMoment.display(month.returnDate, zoneID: zoneID))"
    }
}

private enum SahamaSort: String, CaseIterable, Identifiable {
    case name = "Naziv", lord = "Vladar", house = "Kuća", longitude = "Longituda"
    case strength = "Snaga", manifestation = "Manifestacija", activation = "Aktivacija"
    var id: String { rawValue }
}

/// A read-only list. The two-word meaning stays beside the Sanskrit name.
struct SahamaReportView: View {
    let report: SahamaAnalysisReport
    let title: String
    @Environment(\.monitorLayout) private var wide
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var sort: SahamaSort = .name
    @State private var sign = -1
    @State private var lord = ""
    @State private var manifestation = ""

    private var classifications: [String] {
        Array(Set(report.rows.compactMap { $0.manifestation?.classification.label })).sorted()
    }
    private var effectiveManifestation: String {
        classifications.contains(manifestation) ? manifestation : ""
    }
    private var rows: [SahamaAnalysisResult] {
        report.rows.filter { row in
            (sign < 0 || row.calculation.longitude.map { Int($0 / 30) } == sign)
                && (lord.isEmpty || row.lord == lord)
                && (effectiveManifestation.isEmpty || row.manifestation?.classification.label == effectiveManifestation)
        }.sorted { a, b in
            let fallback = a.calculation.definition.displayName.localizedStandardCompare(b.calculation.definition.displayName) == .orderedAscending
            switch sort {
            case .name: return fallback
            case .lord:
                if a.lord != b.lord { return (a.lord ?? "~") < (b.lord ?? "~") }; return fallback
            case .house:
                if a.house != b.house { return (a.house ?? Int.max) < (b.house ?? Int.max) }; return fallback
            case .longitude:
                if a.calculation.longitude != b.calculation.longitude { return (a.calculation.longitude ?? .infinity) < (b.calculation.longitude ?? .infinity) }; return fallback
            case .strength:
                let x = a.strength?.panchavargiya ?? -.infinity
                let y = b.strength?.panchavargiya ?? -.infinity
                return x == y ? fallback : x > y
            case .manifestation:
                let x = a.manifestation?.technicalIndex ?? -.infinity
                let y = b.manifestation?.technicalIndex ?? -.infinity
                return x == y ? fallback : x > y
            case .activation:
                let x = a.mainActivationDate ?? .distantFuture
                let y = b.mainActivationDate ?? .distantFuture
                return x == y ? fallback : x < y
            }
        }
    }

    var body: some View {
        SahamaCard {
            Text(title).font(.title3.bold()).accessibilityAddTraits(.isHeader)
            filters
            Text("\(rows.count) / \(report.rows.count)").font(.subheadline).monospacedDigit()
            if wide && !typeSize.isAccessibilitySize {
                desktopRows
            } else {
                compactRows
            }
        }
        .accessibilityIdentifier("sahama-report")
        .onChange(of: classifications) { _, available in
            if !available.contains(manifestation) { manifestation = "" }
        }
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Picker("Poredak", selection: $sort) {
                    ForEach(SahamaSort.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            HStack {
                Picker("Znak", selection: $sign) {
                    Text("Svi znakovi").tag(-1)
                    ForEach(0..<12, id: \.self) { Text(Astro.signs[$0]).tag($0) }
                }
                Picker("Vladar", selection: $lord) {
                    Text("Svi vladari").tag("")
                    ForEach(PlanetaryStrength.planets, id: \.self) { Text($0).tag($0) }
                }
            }
            Picker("Manifestacija", selection: Binding(
                get: { effectiveManifestation }, set: { manifestation = $0 }
            )) {
                Text("Sve klasifikacije").tag("")
                ForEach(classifications, id: \.self) {
                    Text($0).tag($0)
                }
            }
        }
        .pickerStyle(.menu)
    }

    private var compactRows: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 6) {
                    Text(row.calculation.definition.displayName).font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(position(row.calculation.longitude)).monospacedDigit()
                    Text("Kuća \(integer(row.house)) · \(row.lord ?? "—") · \(row.nakshatra ?? "—") \(integer(row.pada))")
                        .font(.subheadline)
                    Text(row.manifestation?.classification.label ?? "—")
                        .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                }
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("sahama-\(row.id)")
                Divider()
            }
            if rows.isEmpty { Text("Nema rezultata.") }
        }
    }

    private var desktopRows: some View {
        LazyVStack(alignment: .leading, spacing: 10) {
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        Text(row.calculation.definition.displayName)
                            .font(.headline)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(position(row.calculation.longitude))
                            .monospacedDigit()
                            .multilineTextAlignment(.trailing)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 16) {
                            desktopSummaryValues(row)
                        }
                        .fixedSize(horizontal: true, vertical: false)
                        VStack(alignment: .leading, spacing: 4) {
                            desktopSummaryValues(row)
                        }
                    }
                    .foregroundStyle(AppPalette.secondaryText)
                }
                .font(.body)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("sahama-\(row.id)")
                Divider()
            }
            if rows.isEmpty { Text("Nema rezultata.") }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func desktopSummaryValues(_ row: SahamaAnalysisResult) -> some View {
        Text("Kuća \(integer(row.house)) · \(row.lord ?? "—")")
        if let strength = row.strength?.panchavargiya {
            Text("Snaga \(strength, specifier: "%.2f")").monospacedDigit()
        }
        Text(row.manifestation?.classification.label ?? "—")
            .fixedSize(horizontal: false, vertical: true)
    }

    private func position(_ value: Double?) -> String { value.map(AstroMath.positionDMS) ?? "—" }
    private func integer(_ value: Int?) -> String { value.map(String.init) ?? "—" }
}

private struct SahamaCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: .infinity, alignment: .leading).padding(16)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}
