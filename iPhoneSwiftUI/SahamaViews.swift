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
    @State private var query = ""
    @State private var favoritesOnly = false
    @AppStorage("sahama.favorites") private var saved = ""
    private var favorites: Set<String> { Set(saved.split(separator: "|").map(String.init)) }
    private var rows: [SahamaCalculation] {
        output.sahamas.filter { row in
            let d = row.definition
            let text = ([d.sanskritName, d.croatianMeaning, row.id] + d.aliases).joined(separator: " ")
            return (!favoritesOnly || favorites.contains(row.id)) && (query.isEmpty || text.localizedStandardContains(query))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if scope == .monthly {
                Picker("Solarni mjesec", selection: $selectedMonth) {
                    ForEach(output.months) { month in
                        Text("\(month.monthNumber) · \(BirthMoment.display(month.returnDate, zoneID: zoneID))").tag(month.monthNumber)
                    }
                }
            }
            TextField("Traži po nazivu ili temi", text: $query).textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("sahama-search")
            Toggle("Samo favoriti", isOn: $favoritesOnly)
            if rows.isEmpty { Text("Nema rezultata.") }
            ForEach(rows) { row in
                HStack(alignment: .top) {
                    Button {
                        var ids = favorites
                        if !ids.insert(row.id).inserted { ids.remove(row.id) }
                        saved = ids.sorted().joined(separator: "|")
                    } label: {
                        Image(systemName: favorites.contains(row.id) ? "star.fill" : "star")
                    }.accessibilityLabel("Favorit · " + row.id)
                    DisclosureGroup {
                        if let formula = row.formula {
                            Text(output.sahamaDay ? formula.dayFormula : formula.nightFormula)
                            Text(row.inputs.map { String(format: "%.6f°", $0) }.joined(separator: " · "))
                            Text("Korekcija \(row.appliedCorrection, specifier: "%.0f")°")
                            ForEach(row.sourceReferences) { source in Text(source.citation) }
                        }
                    } label: {
                        VStack(alignment: .leading) {
                            Text(row.definition.displayName).bold()
                            if let error = row.error { Text(error) }
                            else if !row.verification.permitsStrictAssessment { Text("Pravilo nije provjereno.") }
                            else if let value = row.longitude { Text(AstroMath.positionDMS(value)).monospacedDigit() }
                            else { Text(row.error ?? "Nedostaju podaci.") }
                        }
                    }
                }
                Divider()
            }
        }
    }
}
