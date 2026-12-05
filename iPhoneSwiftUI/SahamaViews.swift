import SwiftUI
import JyotishCore

private enum SahamaSort: String, CaseIterable, Identifiable {
    case name = "Naziv", lord = "Vladar", house = "Kuća", longitude = "Longituda"
    case strength = "Snaga", manifestation = "Manifestacija", activation = "Aktivacija"
    var id: String { rawValue }
}

/// The meaning is part of the name cell throughout, never a separate column.
struct SahamaReportView: View {
    let report: SahamaAnalysisReport
    let zoneID: String
    let title: String
    @Environment(\.monitorLayout) private var wide
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var sort: SahamaSort = .name
    @State private var sign = -1
    @State private var lord = ""
    @State private var category = SahamaCategory.classical.rawValue
    @State private var manifestation = ""
    @State private var selected: SahamaAnalysisResult?

    private var rows: [SahamaAnalysisResult] {
        report.rows.filter { row in
            (sign < 0 || row.calculation.longitude.map { Int($0 / 30) } == sign)
                && (lord.isEmpty || row.lord == lord)
                && (category.isEmpty || row.calculation.definition.category.rawValue == category)
                && (manifestation.isEmpty || row.manifestation?.classification.label == manifestation)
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
                horizontalTable
            } else {
                compactRows
            }
        }
        .accessibilityIdentifier("sahama-report")
        .sheet(item: $selected) { row in
            SahamaDetailView(row: row, report: report, zoneID: zoneID)
                .desktopSheetSize()
        }
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Picker("Poredak", selection: $sort) {
                    ForEach(SahamaSort.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("Kategorija", selection: $category) {
                    Text("Sve kategorije").tag("")
                    Text(SahamaCategory.classical.label).tag(SahamaCategory.classical.rawValue)
                    Text(SahamaCategory.derived.label).tag(SahamaCategory.derived.rawValue)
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
            Picker("Manifestacija", selection: $manifestation) {
                Text("Sve klasifikacije").tag("")
                ForEach(Array(Set(report.rows.compactMap { $0.manifestation?.classification.label })).sorted(), id: \.self) {
                    Text($0).tag($0)
                }
            }
        }
        .pickerStyle(.menu)
    }

    private var compactRows: some View {
        LazyVStack(alignment: .leading, spacing: 12) {
            ForEach(rows) { row in
                Button { selected = row } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(row.calculation.definition.displayName).font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "chevron.right").font(.subheadline)
                        }
                        Text(position(row.calculation.longitude)).monospacedDigit()
                        Text("Kuća \(integer(row.house)) · \(row.lord ?? "—") · \(row.nakshatra ?? "—") \(integer(row.pada))")
                            .font(.subheadline)
                        Text(row.manifestation?.classification.label ?? "—")
                            .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                    }
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sahama-\(row.id)")
                Divider()
            }
            if rows.isEmpty { Text("Nema rezultata.") }
        }
    }

    private var horizontalTable: some View {
        ScrollView(.horizontal) {
            VStack(alignment: .leading, spacing: 0) {
                tableHeader
                Divider()
                ForEach(rows) { row in
                    Button { selected = row } label: { tableRow(row) }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("sahama-\(row.id)")
                    Divider()
                }
            }
        }
    }

    private var tableHeader: some View {
        HStack(alignment: .top, spacing: 14) {
            Group {
                cell("Sahama", width: 270)
                cell("Longituda", width: 190)
                cell("Kuća", width: 48)
                cell("Nakshatra", width: 120)
                cell("Pada", width: 45)
                cell("Vladar", width: 90)
                cell("Kuća vladara", width: 90)
            }
            Group {
                cell("Natalni potencijal", width: 160)
                cell("Snaga", width: 140)
                cell("Manifestacija", width: 190)
                cell("Kvaliteta", width: 140)
                cell("Aktivacija", width: 150)
                cell("Podrška", width: 60)
                cell("Ograničenja", width: 95)
            }
        }.font(.subheadline.bold()).padding(.vertical, 10)
    }

    private func tableRow(_ row: SahamaAnalysisResult) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Group {
                cell(row.calculation.definition.displayName, width: 270)
                cell(position(row.calculation.longitude), width: 190)
                cell(integer(row.house), width: 48)
                cell(row.nakshatra ?? "—", width: 120)
                cell(integer(row.pada), width: 45)
                cell(row.lord ?? "—", width: 90)
                cell(integer(row.lordHouse), width: 90)
            }
            Group {
                cell(row.natalStrength?.conclusion.label ?? "—", width: 160)
                cell(row.strength?.conclusion.label ?? "—", width: 140)
                cell(row.manifestation?.classification.label ?? "—", width: 190)
                cell(row.manifestation?.quality.label ?? "—", width: 140)
                cell(row.mainActivationDate.map { BirthMoment.display($0, zoneID: zoneID) } ?? "—", width: 150)
                cell(ruleCount(row, supporting: true), width: 60)
                cell(ruleCount(row, supporting: false), width: 95)
            }
        }
        .foregroundStyle(.primary).font(.body).monospacedDigit().padding(.vertical, 12)
    }

    private func ruleCount(_ row: SahamaAnalysisResult, supporting: Bool) -> String {
        guard let assessment = row.manifestation else { return "—" }
        return String(supporting ? assessment.supportingRuleCount : assessment.limitingRuleCount)
    }
    private func cell(_ text: String, width: CGFloat) -> some View {
        Text(text).fixedSize(horizontal: false, vertical: true).frame(width: width, alignment: .leading)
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

private struct SahamaDetailView: View {
    let row: SahamaAnalysisResult
    let report: SahamaAnalysisReport
    let zoneID: String
    @Environment(\.dismiss) private var dismiss
    @State private var includeNodes = false
    @State private var transitMonth = 1
    @State private var transitEvents: [SahamaTransitEvent] = []
    @State private var transitsLoading = false
    @State private var transitError: String?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Group {
                        formulaSection
                        if report.frame != .natal {
                            strengthSection(title: "Natalna analiza", strength: row.natalStrength)
                        }
                        strengthSection(title: currentAnalysisTitle, strength: row.strength)
                        lordSection
                        aspectsSection
                        motionSection
                        yogasSection
                    }
                    Group {
                        ruleSection(title: "Podržavajuća pravila", supporting: true)
                        ruleSection(title: "Ograničavajuća pravila", supporting: false)
                        conflictsSection
                        classificationSection
                        if !row.timing.isEmpty {
                            timingSection(title: "Kisima", solar: false)
                            timingSection(title: "Yadavina solarna metoda", solar: true)
                        }
                        if !row.periods.isEmpty { periodsSection }
                    }
                    Group {
                        transitsSection
                        if report.frame != .natal { monthlySection }
                        sourcesSection
                    }
                }.padding().frame(maxWidth: 1180).frame(maxWidth: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(row.calculation.definition.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotovo") { dismiss() } } }
            .task(id: "\(includeNodes)-\(transitMonth)") { await loadTransits() }
        }
    }
    private var formulaSection: some View {
        SahamaCard {
            Text("Matematička formula").font(.headline)
            if let formula = row.calculation.formula {
                LabeledContent("Dnevna", value: formula.dayFormula)
                LabeledContent("Noćna", value: formula.nightFormula)
                LabeledContent("Korekcija", value: String(format: "%.0f°", row.calculation.appliedCorrection))
                LabeledContent("Metoda", value: report.method.label)
            }
            LabeledContent("Longituda", value: row.calculation.longitude.map(AstroMath.positionDMS) ?? "—")
            LabeledContent("Kuća", value: row.house.map(String.init) ?? "—")
            LabeledContent("Nakshatra", value: row.nakshatra ?? "—")
            LabeledContent("Pada", value: row.pada.map(String.init) ?? "—")
        }
    }
    private var currentAnalysisTitle: String {
        switch report.frame {
        case .natal: return "Natalna analiza"
        case .annual: return "Godišnja analiza"
        case .monthly: return "Mjesečna analiza"
        case .annualInMonthly: return "Godišnja sahama u mjesečnoj karti"
        }
    }
    private func strengthSection(title: String, strength: SahamaStrengthAssessment?) -> some View {
        SahamaCard {
            Text(title).font(.headline)
            if let strength {
                LabeledContent("Stanje", value: strength.conclusion.label)
                LabeledContent("Znak", value: Astro.signs[strength.sign])
                LabeledContent("Kuća", value: String(strength.house))
                LabeledContent("Vladar", value: strength.lord)
                LabeledContent("Znak vladara", value: Astro.signs[strength.lordSign])
                LabeledContent("Kuća vladara", value: String(strength.lordHouse))
                LabeledContent("Dostojanstva", value: strength.dignities.joined(separator: ", "))
                LabeledContent("Aspekt lagne", value: strength.aspectsAscendant ? "Da" : "Ne")
            } else { Text("—") }
        }
    }
    private var lordSection: some View {
        SahamaCard {
            Text("Snaga vladara").font(.headline)
            if let strength = row.strength {
                LabeledContent("Vladar", value: strength.lord)
                LabeledContent("Panchavargiya", value: strength.panchavargiya.map { String(format: "%.4f", $0) } ?? "—")
                LabeledContent("Harsha", value: strength.harsha.map(String.init) ?? "—")
                LabeledContent("Retrogradan", value: strength.isRetrograde ? "Da" : "Ne")
                LabeledContent("Udaljenost od Sunca", value: String(format: "%.4f°", strength.solarSeparation))
                if let risen = strength.heliacallyRisen {
                    LabeledContent("Vidljivost", value: risen ? "Da" : "Ne")
                }
            } else { Text("—") }
        }
    }
    private var aspectsSection: some View { SahamaCard { Text("Tajika aspekti").font(.headline); aspectRows } }
    private var aspectRows: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(row.aspects) { aspect in
                VStack(alignment: .leading, spacing: 6) {
                    Group {
                        Text(aspect.planet).fontWeight(.semibold)
                        LabeledContent("Aspekt znaka", value: aspect.signAspectKind?.label ?? "Bez aspekta znaka")
                        LabeledContent("Geometrija", value: "\(aspect.kind.label) · \(String(format: "%.0f°", aspect.angle))")
                        LabeledContent("Odstupanje", value: String(format: "%.6f°", aspect.offset))
                        LabeledContent("Snaga", value: String(format: "%.4f / 60", aspect.strength))
                        LabeledContent("Orbis planeta", value: String(format: "%.0f°", aspect.ownOrb))
                        LabeledContent("Unutar orbisa", value: aspect.withinSignOrb ? "Da" : "Ne")
                    }
                    Group {
                        LabeledContent("Smjer aspekta", value: hand(aspect.hand))
                        LabeledContent("Priroda planeta", value: nature(aspect.planetNature))
                        LabeledContent("Priroda aspekta", value: aspectNature(aspect.aspectNature))
                        LabeledContent("Odnos s vladarom", value: relationship(aspect.relationshipToLord))
                        if let fraction = aspect.effectFraction {
                            LabeledContent("Djelovanje", value: String(format: "%.2f×", fraction))
                        }
                    }
                }
                Divider()
            }
        }.font(.subheadline)
    }
    private var motionSection: some View {
        SahamaCard {
            Text("Apliciranje i separiranje").font(.headline)
            ForEach(row.aspects) { aspect in
                VStack(alignment: .leading, spacing: 4) {
                    LabeledContent(aspect.planet, value: motion(aspect.motion))
                    LabeledContent("Brzina", value: String(format: "%+.6f° / dan", aspect.speed))
                    LabeledContent("Odstupanje", value: String(format: "%.6f°", aspect.offset))
                }.font(.subheadline)
                Divider()
            }
        }
    }
    private var yogasSection: some View {
        SahamaCard {
            Text("Relevantne Tajika yoge").font(.headline)
            let active = row.yogas.filter { $0.found == true }
            ForEach(active) { yoga in
                VStack(alignment: .leading, spacing: 4) {
                    Text(yoga.name).fontWeight(.semibold)
                    Text(yoga.participants.joined(separator: " – "))
                    if !yoga.helpers.isEmpty { Text(yoga.helpers.joined(separator: ", ")).font(.subheadline) }
                    if !yoga.roles.isEmpty { Text(yoga.roles.joined(separator: " · ")).font(.subheadline) }
                    ForEach(yoga.sourceReferences) { Text($0.citation).font(.subheadline).foregroundStyle(AppPalette.secondaryText) }
                }
                Divider()
            }
            if active.isEmpty { Text("Nema aktivnih yoga.") }
        }
    }
    private func ruleSection(title: String, supporting: Bool) -> some View {
        SahamaCard {
            Text(title).font(.headline)
            if let assessment = row.manifestation {
                ForEach(Array(assessment.rules.filter { $0.status != .insufficientData && $0.status != .notApplicable && (supporting ? [.supports, .favorable, .cancelsLimitation].contains($0.effect) : [.limits, .unfavorable, .mixed].contains($0.effect)) }.enumerated()), id: \.offset) { _, result in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.rule.title).fontWeight(.semibold)
                        Text(result.status.label).font(.subheadline)
                        ForEach(result.facts.keys.sorted(), id: \.self) { key in
                            LabeledContent(key, value: result.facts[key] ?? "—").font(.subheadline)
                        }
                        Text(result.rule.source.citation).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                    }
                    Divider()
                }
            } else { Text("—") }
        }
    }
    private var conflictsSection: some View {
        SahamaCard {
            Text("Konflikti i iznimke").font(.headline)
            if let assessment = row.manifestation {
                ForEach(assessment.conflicts, id: \.self) { Text($0) }
                if assessment.conflicts.isEmpty { Text("Nema konflikata.") }
            } else { Text("—") }
        }
    }
    private var classificationSection: some View {
        SahamaCard {
            Text("Procjena kriterija").font(.headline)
            if let assessment = row.manifestation {
                LabeledContent("Manifestacija", value: assessment.classification.label)
                LabeledContent("Kvaliteta", value: assessment.quality.label)
                LabeledContent("Tehnički indeks kriterija", value: assessment.technicalIndex.map { String(format: "%.1f / 100", $0) } ?? "—")
                DisclosureGroup("Doprinosi indeksu") {
                    ForEach(assessment.indexContributions) { contribution in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(contribution.criterion).fontWeight(.semibold)
                            LabeledContent("Ispunjenost", value: contribution.supporting ? "1" : "0")
                            LabeledContent("Težina", value: String(format: "%.3f", contribution.weight))
                            Text(contribution.ruleIDs.joined(separator: ", ")).font(.subheadline)
                        }
                    }
                }
                if let first = assessment.firstHalfQuality { LabeledContent("Prva polovica", value: first.label) }
                if let second = assessment.secondHalfQuality { LabeledContent("Druga polovica", value: second.label) }
            } else { Text("—") }
        }
    }
    private func timingSection(title: String, solar: Bool) -> some View {
        SahamaCard {
            Text(title).font(.headline)
            let results = row.timing.filter { solar ? $0.method == .yadavaSignIngress : $0.method == .kisimaSolarDays }
            ForEach(results) { result in
                VStack(alignment: .leading, spacing: 6) {
                    Text(result.method.label).fontWeight(.semibold)
                    LabeledContent("Datum", value: result.date.map { BirthMoment.display($0, zoneID: zoneID, seconds: true) } ?? "—")
                    if let arc = result.directedArc { LabeledContent("Usmjereni luk", value: String(format: "%.6f°", arc)) }
                    if let arc = result.obliqueArc { LabeledContent("Kosa ascenzija", value: String(format: "%.6f°", arc)) }
                    if let sign = result.targetSign { LabeledContent("Znak", value: Astro.signs[sign]) }
                    Text(result.source.citation).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                }
            }
            if results.isEmpty { Text("—") }
        }
    }
    private var periodsSection: some View {
        SahamaCard {
            Text("Planetarna razdoblja").font(.headline)
            ForEach(Array(row.periods.enumerated()), id: \.offset) { _, period in
                LabeledContent(period.lord, value: "\(BirthMoment.display(period.start, zoneID: zoneID)) – \(BirthMoment.display(period.end, zoneID: zoneID))")
            }
            if row.periods.isEmpty { Text("Nema rezultata.") }
        }
    }
    private var transitsSection: some View {
        SahamaCard {
            Text("Tranziti · dopunska metoda").font(.headline)
            Toggle("Rahu i Ketu", isOn: $includeNodes)
            if report.frame == .annual, let months = report.monthlyActivations[row.id], !months.isEmpty {
                Picker("Masa", selection: $transitMonth) {
                    ForEach(months) { month in
                        Text("Masa \(month.monthNumber)").tag(month.monthNumber)
                    }
                }.pickerStyle(.menu)
            }
            if transitsLoading { ProgressView("Računanje tranzita…") }
            if let transitError { Text(transitError).foregroundStyle(AppPalette.error) }
            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(transitEvents) { event in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(event.planet) · \(event.target.kind.label)").fontWeight(.semibold)
                        Text("\(BirthMoment.display(event.date, zoneID: zoneID, seconds: true)) · \(event.angle)°")
                        Text("\(AstroMath.positionDMS(event.longitude)) · \(event.nakshatra.name) · pada \(event.nakshatra.pada)")
                        Text("\(event.direction.label) · \(String(format: "%.8f°", event.deviation))")
                            .font(.subheadline).monospacedDigit()
                    }
                    Divider()
                }
            }
            if !transitsLoading && transitEvents.isEmpty && transitError == nil { Text("Nema prijelaza.") }
        }
    }
    private var monthlySection: some View {
        SahamaCard {
            Text("Masa Pravesha").font(.headline)
            ForEach(report.monthlyActivations[row.id] ?? []) { month in
                VStack(alignment: .leading, spacing: 6) {
                    Text("Masa \(month.monthNumber) · \(BirthMoment.display(month.date, zoneID: zoneID))").fontWeight(.semibold)
                    LabeledContent("Godišnja sahama", value: AstroMath.positionDMS(month.annualLongitude))
                    LabeledContent("Mjesečna sahama", value: AstroMath.positionDMS(month.monthlyLongitude))
                    LabeledContent("Godišnji vladar", value: "\(month.annualLord) · kuća \(month.annualLordHouse)")
                    LabeledContent("Mjesečni vladar", value: "\(month.monthlyLord) · kuća \(month.monthlyLordHouse)")
                    ForEach(month.annualPointAspects.filter(\.effectiveSignContact)) { aspect in
                        Text("\(aspect.planet) · \(aspect.signAspectKind?.label ?? aspect.kind.label) · \(String(format: "%.4f / 60", aspect.strength))")
                            .font(.subheadline)
                    }
                }
                Divider()
            }
            if let fixed = report.annualInMonthly.first(where: { $0.id == row.id }) {
                LabeledContent("Godišnja sahama u ovoj masi", value: fixed.calculation.longitude.map(AstroMath.positionDMS) ?? "—")
                LabeledContent("Godišnji vladar u ovoj masi", value: "\(fixed.lord ?? "—") · kuća \(fixed.lordHouse.map(String.init) ?? "—")")
                LabeledContent("Mjesečna sahama", value: row.calculation.longitude.map(AstroMath.positionDMS) ?? "—")
                LabeledContent("Mjesečni vladar", value: "\(row.lord ?? "—") · kuća \(row.lordHouse.map(String.init) ?? "—")")
            }
            if report.frame == .natal { Text("Natalna karta") }
        }
    }
    private var sourcesSection: some View {
        SahamaCard {
            Text("Literatura").font(.headline)
            ForEach(sources) { source in
                Text(source.citation).textSelection(.enabled)
            }
        }
    }
    private var sources: [SahamaSourceReference] {
        var all = row.calculation.sourceReferences + row.aspects.flatMap(\.sources)
        all += row.manifestation?.rules.map(\.rule.source) ?? []
        all += row.yogas.flatMap(\.sourceReferences)
        all += row.timing.map(\.source)
        var seen = Set<String>()
        return all.filter { seen.insert($0.id).inserted }
    }
    private func loadTransits() async {
        transitsLoading = true
        transitEvents = []
        transitError = nil
        let start = report.frame == .natal ? Date.now : report.periodStart
        let end = report.periodEnd ?? start.addingTimeInterval(365.2425 * 86400)
        guard end > start else { transitsLoading = false; return }
        var targets = row.transitTargets
        if report.frame == .annual,
           let month = report.monthlyActivations[row.id]?.first(where: { $0.monthNumber == transitMonth }) {
            targets.removeAll { $0.kind == .monthlySahama || $0.kind == .monthlyLord }
            targets.append(SahamaTransitTarget(id: row.id + "/month-point/\(month.monthNumber)", kind: .monthlySahama, longitude: month.monthlyLongitude))
            targets.append(SahamaTransitTarget(id: row.id + "/month-lord/\(month.monthNumber)", kind: .monthlyLord, longitude: month.monthlyLordLongitude))
        }
        let selectedTargets = targets
        let nodes = includeNodes
        let work = Task.detached(priority: .userInitiated) {
            try SahamaTransitEngine.events(targets: selectedTargets, interval: DateInterval(start: start, end: end),
                includeNodes: nodes, timeConvention: NativeCalculations.pl9TimeConvention,
                nodeConvention: .meanTropicalTrueAyanamsa)
        }
        do {
            let events = try await withTaskCancellationHandler(operation: { try await work.value }, onCancel: { work.cancel() })
            guard !Task.isCancelled else { return }
            transitEvents = events
        } catch is CancellationError {
        } catch {
            guard !Task.isCancelled else { return }
            transitError = error.localizedDescription
        }
        if !Task.isCancelled { transitsLoading = false }
    }
    private func motion(_ value: SahamaAspectMotion) -> String {
        switch value {
        case .applying: return "Aplicirajući"
        case .exact: return "Egzaktni"
        case .separating: return "Separirajući"
        case .stationary: return "Stacionarni"
        }
    }
    private func hand(_ value: SahamaAspectHand) -> String {
        switch value {
        case .dexterBalabhadra: return "Dexter"
        case .sinisterBalabhadra: return "Sinister"
        case .undirected: return "—"
        }
    }
    private func nature(_ value: SahamaPlanetNature) -> String {
        switch value { case .benefic: return "Benefik"; case .malefic: return "Malefik"; case .unknown: return "—" }
    }
    private func aspectNature(_ value: SahamaAspectNature) -> String {
        switch value {
        case .friendly: return "Prijateljski"
        case .hostile: return "Neprijateljski"
        case .conditional: return "Uvjetno"
        case .none: return "Bez aspekta"
        }
    }
    private func relationship(_ value: SahamaLordRelationship) -> String {
        switch value {
        case .same: return "Vlastiti vladar"
        case .friendly: return "Prijateljski"
        case .neutral: return "Neutralan"
        case .hostile: return "Neprijateljski"
        case .unknown: return "—"
        }
    }
}
