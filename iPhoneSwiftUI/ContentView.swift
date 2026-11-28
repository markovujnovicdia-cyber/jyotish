import SwiftUI
import JyotishCore

private enum Screen: String, CaseIterable, Identifiable {
    case natal = "Karte", dasha = "Daše", annual = "Varshaphala", masa = "Masa Praveša", transit = "Tranziti", ashtakavarga = "Ashtakavarga"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .natal: return "square.on.square"
        case .dasha: return "timeline.selection"
        case .annual: return "sun.max"
        case .masa: return "calendar"
        case .transit: return "globe.europe.africa"
        case .ashtakavarga: return "chart.bar.xaxis"
        }
    }
    var kind: CalculationKind {
        switch self {
        case .natal: return .natal
        case .dasha: return .dasha
        case .annual: return .annual
        case .masa: return .masa
        case .transit: return .transit
        case .ashtakavarga: return .ashtakavarga
        }
    }
}

@MainActor
struct ContentView: View {
    @StateObject private var store: PersonStore
    @StateObject private var calculations = CalculationModel()
    @State private var selectedID: UUID?
    @State private var screen: Screen = .natal
    @State private var year = Calendar.current.component(.year, from: .now)
    @State private var referenceDate = Date.now
    @State private var annualSelectionGeneration = UUID()
    @State private var annualSelectionPersonID: UUID?
    @State private var hasManualAnnualYear = false
    @State private var annualSelectionError: String?
    @State private var showAdd = false
    @State private var showPeople = false
    @State private var showLicenses = false
    @State private var editing: Person?

    init() {
        let testing = ProcessInfo.processInfo.arguments.contains("-ui-testing-reset")
        let defaults: UserDefaults
        if testing, let isolated = UserDefaults(suiteName: "JyotishUITests") {
            isolated.removePersistentDomain(forName: "JyotishUITests")
            defaults = isolated
        } else {
            defaults = .standard
        }
        _store = StateObject(wrappedValue: PersonStore(defaults: defaults))
    }

    private var person: Person? { store.people.first(where: { $0.id == selectedID }) ?? store.people.first }
    private var request: CalculationRequest? {
        guard let person else { return nil }
        return CalculationRequest(person: person, kind: screen.kind, year: year, referenceDate: referenceDate)
    }
    private var birthYear: Int {
        guard let person else { return 1800 }
        var calendar = BirthMoment.calendar
        calendar.timeZone = TimeZone(identifier: person.timeZone) ?? BirthMoment.utc
        return calendar.component(.year, from: person.birthDate)
    }

    var body: some View {
        navigation
            .tint(AppPalette.accent)
    }

    @ViewBuilder private var navigation: some View {
        #if targetEnvironment(macCatalyst)
        NavigationSplitView {
            List(selection: Binding<Screen?>(
                get: { screen },
                set: { if let selection = $0 { screen = selection } }
            )) {
                SwiftUI.Section("Izračuni") {
                    ForEach(Screen.allCases) { item in
                        Label(item.rawValue, systemImage: item.symbol)
                            .tag(item)
                            .accessibilityIdentifier("screen-\(item.kind.rawValue)")
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Jyotish")
            .navigationSplitViewColumnWidth(min: 200, ideal: 230, max: 300)
        } detail: {
            NavigationStack { workspace }
        }
        .navigationSplitViewStyle(.balanced)
        .frame(minWidth: 900, minHeight: 620)
        #else
        NavigationStack { workspace }
        #endif
    }

    private var workspace: some View {
        GeometryReader { window in
            VStack(spacing: 0) {
                #if !targetEnvironment(macCatalyst)
                screenPicker
                #endif
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        personHeader
                        if let message = store.storageError { ErrorCard(message: message) }
                        if let person {
                            controls(for: person)
                            if calculations.isLoading {
                                ProgressView("Računanje na uređaju…")
                                    .frame(maxWidth: .infinity).padding(32)
                                    .accessibilityIdentifier("calculation-progress")
                            } else if let error = calculations.error {
                                ErrorCard(message: error)
                            } else if let output = calculations.output {
                                results(output, person: person)
                            }
                        } else {
                            ContentUnavailableView("Vaša prva karta", systemImage: "sparkles", description: Text("Dodajte podatke rođenja. Svi izračuni i spremljene osobe ostaju na ovom uređaju."))
                            Button("Dodaj osobu", systemImage: "plus") { showAdd = true }
                                .buttonStyle(.borderedProminent).foregroundStyle(AppPalette.onAccent).frame(maxWidth: .infinity)
                        }
                        Button("O aplikaciji i licencama", systemImage: "info.circle") { showLicenses = true }
                            .font(.subheadline).frame(maxWidth: .infinity)
                        Text("Model PL9 · Lahiri · mean Rahu · Whole Sign")
                            .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .padding(window.size.width >= 820 ? 20 : 16)
                    .frame(maxWidth: 1180)
                    .frame(maxWidth: .infinity)
                    .environment(\.monitorLayout, window.size.width >= 820)
                }
                .accessibilityIdentifier("calculation-results-scroll")
                .background(Color(uiColor: .systemGroupedBackground))
            }
        }
        .navigationTitle("Jyotish")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Osobe", systemImage: "person.2") { showPeople = true }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("Dodaj osobu", systemImage: "plus") { showAdd = true }
                    .accessibilityIdentifier("add-person")
                    .keyboardShortcut("n", modifiers: .command)
            }
        }
        .sheet(isPresented: $showAdd) {
            PersonEditor { saved in try store.save(saved); selectedID = saved.id }
                .desktopSheetSize()
        }
        .sheet(item: $editing) { person in
            PersonEditor(person: person) { saved in try store.save(saved); selectedID = saved.id }
                .desktopSheetSize()
        }
        .sheet(isPresented: $showPeople) {
            PeopleView(store: store, selectedID: $selectedID)
                .desktopSheetSize()
        }
        .sheet(isPresented: $showLicenses) { LicenseView().desktopSheetSize() }
        .task(id: request) {
            if let request { await calculations.calculate(request) }
        }
        .task(id: person) {
            if annualSelectionPersonID != person?.id {
                annualSelectionPersonID = person?.id
                hasManualAnnualYear = false
            }
            if let person, !hasManualAnnualYear { await selectCurrentAnnualYear(for: person) }
        }
        .onChange(of: person, initial: true) { _, _ in
            year = min(2398, max(birthYear, year))
            if let person, referenceDate < person.birthDate { referenceDate = person.birthDate }
        }
    }

    private var screenPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Screen.allCases) { item in
                    Button { screen = item } label: {
                        Label(item.rawValue, systemImage: item.symbol)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14).padding(.vertical, 11)
                            .background(screen == item ? AppPalette.accent : Color(uiColor: .secondarySystemGroupedBackground), in: Capsule())
                            .foregroundStyle(screen == item ? AppPalette.onAccent : Color.primary)
                    }
                    .accessibilityAddTraits(screen == item ? .isSelected : [])
                    .accessibilityIdentifier("screen-\(item.kind.rawValue)")
                }
            }.padding(.horizontal).padding(.vertical, 10)
        }
        .accessibilityIdentifier("screen-picker")
    }

    private var personHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(screen.rawValue).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                if screen == .annual || screen == .masa {
                    Text("Godišnji ciklus \(String(year))–\(String(year + 1))")
                        .font(.headline).foregroundStyle(AppPalette.secondaryText)
                }
                if let person {
                    Menu {
                        ForEach(store.people) { saved in
                            Button(saved.name) { selectedID = saved.id }
                        }
                        Divider()
                        Button("Uredi osobu", systemImage: "pencil") { editing = person }
                    } label: {
                        Label(person.name, systemImage: "person.crop.circle").font(.headline)
                    }
                    Text("\(BirthMoment.display(person.birthDate, zoneID: person.timeZone)) · \(person.timeZone)")
                        .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                    Text("Koordinate: \(person.latitude, specifier: "%.7f")°, \(person.longitude, specifier: "%.7f")°")
                        .font(.subheadline).monospacedDigit().foregroundStyle(AppPalette.secondaryText)
                    if let place = person.birthPlace, !place.isEmpty {
                        Text(place).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder private func controls(for person: Person) -> some View {
        if screen == .annual || screen == .masa {
            DataCard {
                Stepper("Godina povratka: \(year.formatted(.number.grouping(.never)))", value: Binding(
                    get: { year },
                    set: { value in
                        annualSelectionGeneration = UUID()
                        hasManualAnnualYear = true
                        year = value
                    }
                ), in: min(2398, birthYear)...2398)
                Button("Trenutačna Varshaphala", systemImage: "clock.arrow.circlepath") {
                    hasManualAnnualYear = false
                    Task { await selectCurrentAnnualYear(for: person) }
                }
                if let annualSelectionError { Text(annualSelectionError).font(.subheadline).foregroundStyle(AppPalette.error) }
                Text("Godišnja karta počinje u trenutku solarnog povratka, ne 1. siječnja.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            }
        }
        if screen == .dasha || screen == .transit {
            DataCard {
                DatePicker("Trenutak pregleda", selection: $referenceDate, in: BirthMoment.supportedDates, displayedComponents: [.date, .hourAndMinute])
                    .environment(\.timeZone, TimeZone(identifier: person.timeZone) ?? BirthMoment.utc)
                Text(person.timeZone).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            }
        }
    }

    private func selectCurrentAnnualYear(for selected: Person) async {
        let token = UUID()
        annualSelectionGeneration = token
        annualSelectionError = nil
        let now = Date.now
        let selectedTimeConvention = NativeCalculations.pl9TimeConvention
        let work = Task.detached(priority: .userInitiated) {
            guard let zone = TimeZone(identifier: selected.timeZone) else { throw InputError.message("Nepoznata vremenska zona.") }
            if now < selected.birthDate {
                var calendar = BirthMoment.calendar
                calendar.timeZone = zone
                return calendar.component(.year, from: selected.birthDate)
            }
            return try Annual.activeYear(birthDate: selected.birthDate, latitude: selected.latitude, longitude: selected.longitude, referenceDate: now, birthTimeZone: zone, timeConvention: selectedTimeConvention)
        }
        do {
            let activeYear = try await withTaskCancellationHandler(operation: { try await work.value }, onCancel: { work.cancel() })
            guard !Task.isCancelled, annualSelectionGeneration == token, person == selected else { return }
            year = min(2398, max(birthYear, activeYear))
        } catch is CancellationError {
        } catch {
            guard !Task.isCancelled, annualSelectionGeneration == token, person == selected else { return }
            annualSelectionError = error.localizedDescription
        }
    }

    @ViewBuilder private func results(_ output: CalculationOutput, person: Person) -> some View {
        if output.usesSwissGeometry {
            DataCard {
                Text("Na ovoj visokoj geografskoj širini prikaz koristi Swiss geometriju; podudarnost s PL9 kutovima nije potvrđena.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            }
        }
        switch screen {
        case .natal:
            NatalView(chart: output.natal, special: output.specialPoints,
                      shadbala: output.natalShadbala, shadbalaError: output.shadbalaError)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("natal-results")
        case .dasha:
            DashaView(periods: output.mahaDashas, current: output.currentDashas, referenceDate: referenceDate, zoneID: person.timeZone, yearConvention: output.vimshottariYear)
        case .annual:
            if let annual = output.annual {
                AnnualView(annual: annual, zoneID: person.timeZone, tajika: output.annualTajika,
                           strength: output.annualStrength)
            }
        case .masa:
            MasaView(months: output.months, zoneID: person.timeZone, tajikaReports: output.monthlyTajika,
                     strengthReports: output.monthlyStrength)
        case .transit:
            if let transit = output.transit {
                TransitComparisonView(natal: output.natal, transit: transit, date: referenceDate, zoneID: person.timeZone)
            }
        case .ashtakavarga:
            if let result = output.ashtakavarga {
                AshtakavargaView(result: result, ascendantSign: output.natal.ascendantSign)
            }
        }
    }
}

private struct DataCard<Content: View>: View {
    let content: Content
    init(@ViewBuilder content: () -> Content) { self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
    }
}

private struct ErrorCard: View {
    let message: String
    var body: some View {
        DataCard {
            Label("Provjerite podatke", systemImage: "exclamationmark.triangle").font(.headline).foregroundStyle(AppPalette.warning)
            Text(message).font(.subheadline)
        }
    }
}

private struct NatalView: View {
    let chart: Chart
    let special: NatalSpecialPoints?
    let shadbala: [ShadbalaRow]?
    let shadbalaError: String?
    @State private var varga: Varga = .d1
    var body: some View {
        DataCard {
            Picker("Divizijska karta", selection: $varga) {
                ForEach(Varga.allCases) { option in Text(option.label).tag(option) }
            }.pickerStyle(.menu)
            Text(Ephemeris.backendDescription).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
        ChartDataView(chart: chart, varga: varga)
        ShadbalaCard(rows: shadbala, error: shadbalaError)
        if let special {
            DataCard {
                Text("Posebne točke · D1").font(.headline)
                LabeledContent("Arudha Lagna · AL", value: Astro.signs[special.arudhaSign])
                LabeledContent("Upapada · UL", value: Astro.signs[special.upapadaSign])
                LabeledContent("Darapada · A7", value: Astro.signs[special.darapadaSign])
                LabeledContent("Bhrigu Bindu", value: AstroMath.position(special.bhriguBinduLongitude))
                GulikaRows(gulika: special.gulika, error: special.gulikaError)
            }
        }
    }
}

/// SB always belongs to natal D1, even when another divisional chart is shown.
private struct ShadbalaCard: View {
    let rows: [ShadbalaRow]?
    let error: String?
    @Environment(\.monitorLayout) private var wide
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        DataCard {
            Text("SB · Shadbala · natalna D1").font(.headline)
            if let rows {
                Text("SB omjer 1,00× znači 100 % potrebne snage. Jedna rupa ima 60 virupa.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                ForEach(rows, id: \.planet) { row in
                    VStack(alignment: .leading, spacing: 8) {
                        if wide && !dynamicTypeSize.isAccessibilitySize {
                            HStack(spacing: 16) {
                                Text(row.planet).fontWeight(.semibold).frame(width: 110, alignment: .leading)
                                ratioBar(row)
                                Text("\(row.requiredRatio, specifier: "%.2f")×")
                                    .fontWeight(.bold).monospacedDigit().foregroundStyle(AppPalette.accent)
                                Text("\(row.rupas, specifier: "%.2f") rupa").monospacedDigit()
                                Text("Poredak \(row.rank)")
                            }
                        } else {
                            HStack(alignment: .firstTextBaseline) {
                                Text(row.planet).fontWeight(.semibold)
                                Spacer()
                                Text("SB \(row.requiredRatio, specifier: "%.2f")×")
                                    .fontWeight(.bold).monospacedDigit().foregroundStyle(AppPalette.accent)
                            }
                            HStack {
                                Text("\(row.rupas, specifier: "%.2f") rupa").monospacedDigit()
                                Spacer()
                                Text("Poredak \(row.rank)")
                            }
                            ratioBar(row)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("\(row.planet), SB omjer \(row.requiredRatio, specifier: "%.2f"), \(row.rupas, specifier: "%.2f") rupa, poredak \(row.rank)"))
                    .accessibilityIdentifier("natal-shadbala-\(row.planet)")
                    Divider()
                }
                DisclosureGroup("Šest sastavnica SB-a") {
                    ForEach(rows, id: \.planet) { row in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(row.planet).font(.headline)
                            component("Sthana Bala", row.sthana)
                            component("Dig Bala", row.dig)
                            component("Kaala Bala", row.kaala)
                            component("Chesta Bala", row.chesta)
                            component("Naisargika Bala", row.naisargika)
                            component("Drig Bala", row.drig)
                            Divider()
                            component("Ukupno virupa", row.total)
                            component("Potrebno virupa", row.minimumRequired)
                        }
                        .font(.subheadline).monospacedDigit()
                        Divider()
                    }
                }
                Text("Izračun uključuje šest sastavnica Shadbale. Poredak prati SB omjer prikazan na dvije decimale.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            } else {
                Text(error ?? "SB izračun nije dostupan za ovu kartu.")
                    .foregroundStyle(AppPalette.secondaryText)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("natal-shadbala")
    }

    private func ratioBar(_ row: ShadbalaRow) -> some View {
        // Numbers and VoiceOver retain the full ratio; only the visual bar has
        // a fixed 0–200% scale so seven planets remain visually comparable.
        ProgressView(value: min(2, max(0, row.requiredRatio)), total: 2)
            .tint(AppPalette.accent).accessibilityHidden(true)
    }

    private func component(_ name: String, _ value: Double) -> some View {
        LabeledContent(name) { Text(value, format: .number.precision(.fractionLength(2))) }
    }
}

/// Tajika strength uses each annual/monthly chart's own positions and day/night.
private struct PlanetStrengthCard: View {
    let rows: [PlanetaryStrengthRow]
    let identifier: String
    @Environment(\.monitorLayout) private var wide
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        DataCard {
            Text("Snaga planeta").font(.headline)
            Text("Panchavargiya Bala · 0–20 · Harsha Bala · 0–20")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            ForEach(rows, id: \.planet) { row in
                VStack(alignment: .leading, spacing: 8) {
                    if wide && !dynamicTypeSize.isAccessibilitySize {
                        HStack(spacing: 16) {
                            Text(row.planet).fontWeight(.semibold).frame(width: 110, alignment: .leading)
                            ProgressView(value: row.panchavargiya.total, total: 20)
                                .tint(AppPalette.accent).accessibilityHidden(true)
                            Text(row.panchavargiya.total, format: .number.precision(.fractionLength(2)))
                                .monospacedDigit().fontWeight(.semibold)
                            harshaValue(row)
                        }
                    } else {
                        HStack {
                            Text(row.planet).fontWeight(.semibold)
                            Spacer()
                            Text(row.panchavargiya.total, format: .number.precision(.fractionLength(2)))
                                .monospacedDigit().fontWeight(.semibold)
                        }
                        ProgressView(value: row.panchavargiya.total, total: 20)
                            .tint(AppPalette.accent).accessibilityHidden(true)
                        harshaValue(row)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(row.planet), Panchavargiya Bala \(row.panchavargiya.total, specifier: "%.2f") od 20, Harsha Bala \(row.harsha.total) od 20"))
                .accessibilityIdentifier("\(identifier)-\(row.planet)")
                Divider()
            }
            DisclosureGroup("Sastavnice snage") {
                ForEach(rows, id: \.planet) { row in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(row.planet).fontWeight(.semibold)
                        Text("Graha \(row.panchavargiya.kshetra, specifier: "%.2f") · Uchcha \(row.panchavargiya.uchcha, specifier: "%.2f") · Hudda \(row.panchavargiya.hadda, specifier: "%.2f") · Drekkana \(row.panchavargiya.drekkana, specifier: "%.2f") · Navamsha \(row.panchavargiya.navamsa, specifier: "%.2f")")
                        Text("Harsha: \(row.harsha.first) + \(row.harsha.second) + \(row.harsha.third) + \(row.harsha.fourth) = \(row.harsha.total)")
                    }
                    .font(.subheadline).monospacedDigit()
                    .accessibilityElement(children: .combine)
                    Divider()
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    private func harshaValue(_ row: PlanetaryStrengthRow) -> some View {
        Text("Harsha \(row.harsha.total)/20").monospacedDigit()
            .foregroundStyle(AppPalette.secondaryText)
    }
}

private struct ChartDataView: View {
    @Environment(\.monitorLayout) private var wide
    let chart: Chart
    var varga: Varga = .d1
    private var ascendantSign: Int? { try? varga.signIndex(longitude: chart.ascendantLongitude) }
    var body: some View {
        DataCard {
            Text(varga.label).font(.headline)
            if let ascendantSign {
                MonitorColumns {
                    NorthIndianChart(chart: chart, varga: varga, ascendantSign: ascendantSign)
                        .frame(maxWidth: 420)
                        .frame(maxWidth: .infinity)
                } right: {
                    VStack(alignment: .leading, spacing: 8) {
                        if wide {
                            planetTable(ascendantSign: ascendantSign)
                        } else {
                            planetDetails(ascendantSign: ascendantSign)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                Text("Divizijsku kartu nije moguće izračunati.").foregroundStyle(AppPalette.error)
            }
        }
    }

    private func planetTable(ascendantSign: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            LabeledContent("Lagna", value: Astro.signs[ascendantSign])
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 5) {
                GridRow {
                    Text("Planet")
                    Text("Znak")
                    Text("Stupanj")
                    Text("Kuća")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppPalette.secondaryText)
                Divider().gridCellColumns(4)
                ForEach(Astro.planetOrder, id: \.self) { name in
                    if let position = chart.positions[name], let sign = try? varga.signIndex(longitude: position.longitude) {
                        GridRow {
                            Text(name + (position.isRetrograde ? " ᴿ" : "")).fontWeight(.medium)
                            Text(Astro.signs[sign])
                            Text("\(position.degree, specifier: "%.2f")°").monospacedDigit()
                            Text("\(Astro.house(sign: sign, ascendantSign: ascendantSign))").monospacedDigit()
                        }
                        if varga == .d1, let nak = try? Nakshatra.at(longitude: position.longitude) {
                            Text("\(nak.name) · pada \(nak.pada) · \(nak.lord)")
                                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                                .gridCellColumns(4)
                        }
                    }
                }
            }
            .font(.subheadline)
            .textSelection(.enabled)
        }
    }

    @ViewBuilder private func planetDetails(ascendantSign: Int) -> some View {
        LabeledContent("Lagna", value: Astro.signs[ascendantSign])
        if varga == .d1 {
            Text("\(AstroMath.position(chart.ascendantLongitude)) · JD \(chart.julianDay, specifier: "%.7f")")
                .font(.subheadline).monospacedDigit().foregroundStyle(AppPalette.secondaryText)
        }
        Divider()
        ForEach(Astro.planetOrder, id: \.self) { name in
            if let position = chart.positions[name], let sign = try? varga.signIndex(longitude: position.longitude) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(name).fontWeight(.semibold)
                        if position.isRetrograde { Text("R").font(.caption.bold()).accessibilityLabel("Retrogradno") }
                        Spacer()
                        Text(Astro.signs[sign])
                    }
                    if varga == .d1 {
                        Text("\(position.degree, specifier: "%.5f")° · kuća \(Astro.house(sign: sign, ascendantSign: ascendantSign))")
                            .font(.body).monospacedDigit()
                        if let nak = try? Nakshatra.at(longitude: position.longitude) {
                            Text("\(nak.name) · pada \(nak.pada) · \(nak.lord)")
                                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                        }
                    } else {
                        Text("Kuća \(Astro.house(sign: sign, ascendantSign: ascendantSign)) · natalna dužina \(position.longitude, specifier: "%.5f")°")
                            .font(.subheadline).monospacedDigit().foregroundStyle(AppPalette.secondaryText)
                    }
                }
                .accessibilityElement(children: .combine)
                Divider()
            }
        }
    }

}

struct NorthIndianChartFrame: Shape {
    func path(in rect: CGRect) -> Path {
        let left = rect.minX, right = rect.maxX, top = rect.minY, bottom = rect.maxY
        return Path { path in
            path.addRect(rect.insetBy(dx: 1, dy: 1))
            path.move(to: CGPoint(x: left, y: top)); path.addLine(to: CGPoint(x: right, y: bottom))
            path.move(to: CGPoint(x: right, y: top)); path.addLine(to: CGPoint(x: left, y: bottom))
            path.move(to: CGPoint(x: rect.midX, y: top))
            for point in [CGPoint(x: right, y: rect.midY), CGPoint(x: rect.midX, y: bottom),
                          CGPoint(x: left, y: rect.midY), CGPoint(x: rect.midX, y: top)] {
                path.addLine(to: point)
            }
        }
    }
}

private struct NorthIndianChart: View {
    let chart: Chart
    let varga: Varga
    let ascendantSign: Int
    private let centers: [CGPoint] = [
        CGPoint(x: 0.50, y: 0.25), CGPoint(x: 0.25, y: 0.085), CGPoint(x: 0.085, y: 0.25),
        CGPoint(x: 0.25, y: 0.50), CGPoint(x: 0.085, y: 0.75), CGPoint(x: 0.25, y: 0.915),
        CGPoint(x: 0.50, y: 0.75), CGPoint(x: 0.75, y: 0.915), CGPoint(x: 0.915, y: 0.75),
        CGPoint(x: 0.75, y: 0.50), CGPoint(x: 0.915, y: 0.25), CGPoint(x: 0.75, y: 0.085)
    ]
    private let shortNames = ["Sunce": "Su", "Mjesec": "Mo", "Mars": "Ma", "Merkur": "Me", "Jupiter": "Ju", "Venera": "Ve", "Saturn": "Sa", "Rahu": "Ra", "Ketu": "Ke"]
    private func names(in house: Int) -> String {
        Astro.planetOrder.compactMap { name -> String? in
            guard let position = chart.positions[name], let sign = try? varga.signIndex(longitude: position.longitude), Astro.house(sign: sign, ascendantSign: ascendantSign) == house else { return nil }
            return (shortNames[name] ?? name) + (position.isRetrograde ? "ᴿ" : "")
        }.joined(separator: " ")
    }
    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            ZStack {
                NorthIndianChartFrame().stroke(AppPalette.outline, lineWidth: 2)
                ForEach(0..<12, id: \.self) { index in
                    VStack(spacing: 2) {
                        Text("\((ascendantSign + index) % 12 + 1)")
                            .font(.system(size: max(14, side * 0.036), weight: .semibold))
                        Text(names(in: index + 1))
                            .font(.system(size: max(14, side * 0.044), weight: .bold))
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.95)
                            .lineLimit(3)
                    }
                    .frame(width: side * 0.20, height: side * 0.16)
                    .position(x: side * centers[index].x, y: side * centers[index].y)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sjevernoindijska \(varga.label) karta. Lagna \(Astro.signs[ascendantSign]). Položaji su navedeni u tablici ispod.")
    }
}

private struct GulikaRows: View {
    let gulika: GulikaResult?
    let error: String?
    var body: some View {
        if let gulika {
            LabeledContent("Gulika", value: AstroMath.position(gulika.longitude))
            if let mandi = gulika.mandiLongitude { LabeledContent("Mandi", value: AstroMath.position(mandi)) }
            if let ghatikas = gulika.mandiGhatikas { LabeledContent("Mandi · ghatike", value: String(format: "%.2f", ghatikas)) }
        } else if let error {
            Text("Gulika / Mandi: \(error)").font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
    }
}

private struct DashaView: View {
    let periods: [DashaPeriod]
    let current: [DashaPeriod]
    let referenceDate: Date
    let zoneID: String
    let yearConvention: VimshottariYearConvention
    private let levels = ["Maha", "Antar", "Pratyantar", "Sookshma", "Prana"]
    var body: some View {
        DataCard {
            Text("Vimshottari · 5 razina").font(.headline)
            Text(BirthMoment.display(referenceDate, zoneID: zoneID, seconds: true)).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            ForEach(Array(current.enumerated()), id: \.offset) { index, period in
                PeriodRow(period: period, title: "\(levels[min(index, levels.count - 1)]) · \(period.lord)", zoneID: zoneID)
            }
        }
        DataCard {
            Text("Mahadaše i podrazdoblja").font(.headline)
            Text("Godina = \(yearConvention == .julian ? "365,25" : "365,2425") dana. Prvo puno razdoblje može početi prije rođenja.").font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            ForEach(Array(periods.enumerated()), id: \.offset) { _, period in
                DashaDisclosure(period: period, depth: 0, zoneID: zoneID)
            }
        }
    }
}

private struct DashaDisclosure: View {
    let period: DashaPeriod
    let depth: Int
    let zoneID: String
    @State private var expanded = false
    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            if expanded {
                if let children = try? Dasha.subperiods(parent: period) {
                    ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                        if depth < 3 {
                            DashaDisclosure(period: child, depth: depth + 1, zoneID: zoneID)
                        } else {
                            PeriodRow(period: child, zoneID: zoneID)
                        }
                    }
                }
            }
        } label: {
            PeriodRow(period: period, zoneID: zoneID)
        }
    }
}

private struct PeriodRow: View {
    let period: DashaPeriod
    var title: String? = nil
    let zoneID: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title ?? period.lord).font(.subheadline.weight(.semibold))
            Text("\(BirthMoment.display(period.start, zoneID: zoneID, seconds: true)) – \(BirthMoment.display(period.end, zoneID: zoneID, seconds: true))")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText).monospacedDigit()
        }.padding(.vertical, 4).accessibilityElement(children: .combine)
    }
}

private enum TajikaYogaLabels {
    static func name(_ name: String) -> String {
        ["Isarapha": "Esharpha", "Nakta": "Nakata", "Manau": "Manua",
         "Kambula": "Kamboola", "Radda": "Rudda", "Duparikutha": "Duphali-Kutta",
         "Duttota": "Dutthotta-Daivira", "Ishkavala": "Iqabala"][name] ?? name
    }
}

private struct ActiveTajikaYogasCard: View {
    let groups: [TajikaYogaGroup]
    let identifier: String

    var body: some View {
        DataCard {
            Text("Aktivne Tajika yoge").font(.title3.bold()).accessibilityAddTraits(.isHeader)
            if groups.isEmpty {
                Text("U ovoj karti nisu pronađene aktivne yoge prema podržanim pravilima.")
            } else {
                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(TajikaYogaLabels.name(group.name)).font(.headline)
                        ForEach(group.formations) { formation in
                            VStack(alignment: .leading, spacing: 4) {
                                if formation.pair.isEmpty {
                                    Text("Cijela karta")
                                } else {
                                    Text(formation.pair.joined(separator: " – ")).font(.body.weight(.medium))
                                }
                                if !formation.helpers.isEmpty {
                                    Text("Sudjeluju: " + formation.helpers.joined(separator: ", "))
                                        .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                                }
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    Divider()
                }
            }
            Text("Provjerava se \(16 - Tajika.chartWideYogaLimitations.count) od 16 vrsta yoga. Ostale još nisu potvrđene prema PL9.")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            DisclosureGroup("Yoge koje još nisu potvrđene") {
                Text(Tajika.chartWideYogaLimitations.map(TajikaYogaLabels.name).joined(separator: ", "))
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }
}

private struct TajikaAspectsCard: View {
    let report: TajikaChartReport
    let identifier: String

    var body: some View {
        DataCard {
            Text("Tajika aspekti").font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Text("PL9 · aspekti znakova i stupnjevi unutar znaka · srednji orbis")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            relations(report.ithasala, heading: "Ithasala · primjena")
            Divider()
            relations(report.isarapha, heading: "Esharpha · separacija")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private func relations(_ relations: [TajikaRelation], heading: String) -> some View {
        Text(heading).font(.headline)
        if relations.isEmpty {
            Text("Nema parova.").foregroundStyle(AppPalette.secondaryText)
        }
        ForEach(relations) { relation in
            VStack(alignment: .leading, spacing: 6) {
                Text("\(relation.planetA) – \(relation.planetB) · \(relation.aspect ?? "–")")
                    .font(.body.weight(.medium))
                Text("Odstupanje \(relation.orbDifference, specifier: "%.4f")° · orbis \(relation.combinedOrb, specifier: "%.2f")°")
                    .font(.subheadline).monospacedDigit().foregroundStyle(AppPalette.secondaryText)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private enum ReturnLordText {
    static let parasharaLight = "Pri usporedbi snage Mjesec se izuzima. Kandidat mora aspektirati lagnu i imati Balu najmanje 5; inače se uzima vladar Munthe."
}

private struct AnnualView: View {
    let annual: AnnualResult
    let zoneID: String
    let tajika: TajikaChartReport?
    let strength: [PlanetaryStrengthRow]
    @State private var fixedMuddaOffset = false
    private var muddaZoneID: String {
        ReportTimeZonePicker.displayZone(base: zoneID, referenceDate: annual.returnDate, fixed: fixedMuddaOffset)
    }
    var body: some View {
        ChartDataView(chart: annual.chart)
        PlanetStrengthCard(rows: strength, identifier: "annual-planet-strength")
        MonitorColumns {
            yogasCard
        } right: {
            aspectsCard
        }
        MonitorColumns {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                specialCard
                sahamsCard
            }
        } right: {
            VStack(alignment: .leading, spacing: 16) {
                lordCard
                muddaCard
            }
        }
    }

    private var summaryCard: some View {
        DataCard {
            Text("Solarni povratak \(annual.year.formatted(.number.grouping(.never)))").font(.headline)
            LabeledContent("Početak", value: BirthMoment.display(annual.returnDate, zoneID: zoneID, seconds: true))
            LabeledContent("Sljedeći povratak", value: BirthMoment.display(annual.nextReturnDate, zoneID: zoneID, seconds: true))
            LabeledContent("Navršene godine", value: "\(annual.completedYears)")
            LabeledContent("Godina života", value: "\(annual.lifeYear)")
            LabeledContent("Muntha", value: AstroMath.positionDMS(annual.munthaLongitude))
            LabeledContent("Vladar Munthe", value: annual.munthaLord)
            LabeledContent("Dnevni povratak", value: annual.isDay ? "Da" : "Ne")
            Text(zoneID).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
    }

    private var specialCard: some View {
        DataCard {
            Text("Godišnje posebne točke").font(.headline)
            LabeledContent("Arudha Lagna", value: Astro.signs[annual.arudhaSign])
            LabeledContent("Bhrigu Bindu", value: AstroMath.position(annual.bhriguBinduLongitude))
            GulikaRows(gulika: annual.gulika, error: annual.gulikaError)
        }
    }

    private var lordCard: some View {
        DataCard {
            Text("Varshesha · godišnji vladar").font(.headline)
            LabeledContent("Odabir", value: annual.varsheshwara.winner?.planet ?? "Nema kvalificiranog kandidata")
            Text(lordSelectionExplanation)
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            ForEach(Array(annual.varsheshwara.candidates.enumerated()), id: \.offset) { _, candidate in
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(candidate.role) · \(candidate.planet)").font(.subheadline.weight(.semibold))
                    Text("Bala \(candidate.strengthScore, specifier: "%.3f") · aspekt lagne: \(candidate.aspectsAscendant ? "da" : "ne")")
                        .font(.subheadline).monospacedDigit()
                    Text("Kshetra \(candidate.bala.kshetra, specifier: "%.2f") · Uchcha \(candidate.bala.uchcha, specifier: "%.2f") · Hadda \(candidate.bala.hadda, specifier: "%.2f") · Drekkana \(candidate.bala.drekkana, specifier: "%.2f") · Navamsa \(candidate.bala.navamsa, specifier: "%.2f")")
                        .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                }
                Divider()
            }
            Text("Snaga kandidata: Panchavargiya Bala prema istoj tablici kao snaga svih planeta.")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
    }

    private var lordSelectionExplanation: String {
        switch annual.varsheshwaraConvention {
        case .parasharaLight:
            return ReturnLordText.parasharaLight
        case .signAspect:
            return "Kandidat mora aspektirati znak godišnje lagne."
        case .legacyOrb:
            return "Kandidat mora aspektirati godišnju lagnu unutar orbisa."
        }
    }

    @ViewBuilder private var aspectsCard: some View {
        if let tajika {
            TajikaAspectsCard(report: tajika, identifier: "annual-tajika-aspects")
        } else {
            ErrorCard(message: "Tajika aspekti nisu dostupni.")
        }
    }

    @ViewBuilder private var yogasCard: some View {
        if let tajika {
            ActiveTajikaYogasCard(groups: tajika.activeYogas, identifier: "annual-active-yogas")
        } else {
            ErrorCard(message: "Tajika yoge nisu dostupne.")
        }
    }

    private var sahamsCard: some View {
        DataCard {
            Text("Sahami · 20 točaka").font(.headline)
            ForEach(Sahams.order, id: \.self) { name in
                if let value = annual.sahams[name] { LabeledContent(name, value: AstroMath.position(value)) }
            }
            Text("Primjenjuju se dnevna i noćna pravila te korekcija luka +30°.")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
    }

    private var muddaCard: some View {
        DataCard {
            Text("Mudda daše").font(.headline)
            Text(annual.muddaYearConvention == .fixedGregorianYear
                 ? "Mudda godina: 365,2425 dana. Početno podrazdoblje čuva protekli dio natalne nakshatre."
                 : "360 tradicionalnih dijelova razmjerno do sljedećeg solarnog povratka.")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            if annual.muddaCoverage == .completeFinalPeriod {
                Text("Završno razdoblje prikazano je u cijelosti i može završiti nakon sljedećeg solarnog povratka.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            }
            ReportTimeZonePicker(zoneID: zoneID, referenceDate: annual.returnDate, fixed: $fixedMuddaOffset)
            ForEach(Array(annual.muddaDasha.enumerated()), id: \.offset) { _, period in
                DisclosureGroup {
                    if let children = try? Dasha.muddaSubperiods(
                        parent: period, natalMoonLongitude: annual.natalMoonLongitude,
                        annualStart: annual.returnDate, annualEnd: annual.nextReturnDate,
                        yearConvention: annual.muddaYearConvention
                    ) {
                        ForEach(Array(children.enumerated()), id: \.offset) { _, child in
                            PeriodRow(period: child, zoneID: muddaZoneID)
                        }
                    } else {
                        Text("Podrazdoblja nisu dostupna.").foregroundStyle(AppPalette.secondaryText)
                    }
                } label: {
                    PeriodRow(period: period, zoneID: muddaZoneID)
                }
            }
        }
    }
}

private struct MasaView: View {
    let months: [MasaResult]
    let zoneID: String
    let tajikaReports: [Int: TajikaChartReport]
    let strengthReports: [Int: [PlanetaryStrengthRow]]
    @State private var selectedMonth = 1
    @State private var fixedOffset = false
    private var reportZoneID: String {
        ReportTimeZonePicker.displayZone(base: zoneID, referenceDate: months.first?.returnDate ?? .now, fixed: fixedOffset)
    }
    private var month: MasaResult? { months.first { $0.monthNumber == selectedMonth } }
    var body: some View {
        DataCard {
            Text("12 solarnih mjesečnih ulazaka").font(.headline)
            ReportTimeZonePicker(zoneID: zoneID, referenceDate: months.first?.returnDate ?? .now, fixed: $fixedOffset)
            Picker("Masa", selection: $selectedMonth) {
                ForEach(months) { Text("Masa \($0.monthNumber) · \(BirthMoment.display($0.returnDate, zoneID: reportZoneID))").tag($0.monthNumber) }
            }.pickerStyle(.menu)
            Text("Prvi ulazak je Varsha Praveša; svaki sljedeći prati natalno Sunce +30°.").font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
        if let month {
            DataCard {
                LabeledContent("Masa \(month.monthNumber)", value: BirthMoment.display(month.returnDate, zoneID: reportZoneID, seconds: true))
                Text(reportZoneID).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                if let lord = month.monthLord {
                    LabeledContent("Vladar mjeseca", value: lord.winner?.planet ?? "Nema kvalificiranog kandidata")
                    Text(ReturnLordText.parasharaLight)
                        .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                    DisclosureGroup("Kandidati za vladara mjeseca") {
                        ForEach(lord.candidates) { candidate in
                            VStack(alignment: .leading, spacing: 4) {
                                Text("\(candidate.role) · \(candidate.planet)")
                                Text("Bala \(candidate.strengthScore, specifier: "%.2f") · aspekt znaka lagne: \(candidate.aspectsAscendant ? "da" : "ne")")
                                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                            }
                        }
                    }
                }
                if let muntha = month.munthaLongitude {
                    LabeledContent("Muntha", value: AstroMath.positionDMS(muntha))
                    LabeledContent("Vladar Munthe", value: month.munthaLord ?? "—")
                }
            }
            ChartDataView(chart: month.chart)
            if let strength = strengthReports[month.monthNumber] {
                PlanetStrengthCard(rows: strength, identifier: "monthly-planet-strength")
            }
            if let report = tajikaReports[month.monthNumber] {
                MonitorColumns {
                    ActiveTajikaYogasCard(groups: report.activeYogas, identifier: "monthly-active-yogas")
                } right: {
                    TajikaAspectsCard(report: report, identifier: "monthly-tajika-aspects")
                }
            } else {
                ErrorCard(message: "Tajika izvještaj za odabrani mjesec nije dostupan.")
            }
            DataCard {
                LabeledContent("Arudha Lagna", value: Astro.signs[month.arudhaSign])
                LabeledContent("Bhrigu Bindu", value: AstroMath.position(month.bhriguBinduLongitude))
                GulikaRows(gulika: month.gulika, error: month.gulikaError)
            }
        }
    }
}

private struct PersonEditor: View {
    @Environment(\.dismiss) private var dismiss
    let person: Person?
    let onSave: (Person) throws -> Void
    @State private var name: String
    @State private var wallClock: Date
    @State private var latitude: String
    @State private var longitude: String
    @State private var zone: String
    @State private var birthPlace: String
    @State private var showCityPicker = false
    @State private var repeatedChoice: Int?
    @State private var error: String?

    init(person: Person? = nil, onSave: @escaping (Person) throws -> Void) {
        self.person = person
        self.onSave = onSave
        _name = State(initialValue: person?.name ?? "")
        _wallClock = State(initialValue: person.map { BirthMoment.wallClock(from: $0.birthDate, zoneID: $0.timeZone) } ?? BirthMoment.defaultWallClock)
        _latitude = State(initialValue: person.map { String($0.latitude) } ?? "45.44")
        _longitude = State(initialValue: person.map { String($0.longitude) } ?? "16.28")
        _zone = State(initialValue: person?.timeZone ?? "Europe/Zagreb")
        _birthPlace = State(initialValue: person?.birthPlace ?? "")
    }

    private var candidates: [Date] { (try? BirthMoment.candidates(wallClock: wallClock, zoneID: zone)) ?? [] }
    private var coordinatesValid: Bool {
        guard let lat = AstroMath.number(latitude), let lon = AstroMath.number(longitude) else { return false }
        return lat > -90 && lat < 90 && (-180...180).contains(lon)
    }
    var body: some View {
        NavigationStack {
            Form {
                SwiftUI.Section("Osoba") {
                    TextField("Ime", text: $name).textContentType(.name).accessibilityIdentifier("person-name")
                }
                SwiftUI.Section("Mjesto rođenja") {
                    Button {
                        showCityPicker = true
                    } label: {
                        Label("Pronađi grad", systemImage: "magnifyingglass")
                    }.accessibilityIdentifier("birthplace-picker")
                    TextField("Naziv mjesta (opcionalno)", text: $birthPlace)
                        .accessibilityIdentifier("person-birthplace")
                    Text("Odabir grada automatski popunjava koordinate i vremensku zonu. Pretraga radi bez interneta.")
                        .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                }
                SwiftUI.Section {
                    DatePicker("Datum i lokalno vrijeme rođenja", selection: $wallClock, in: BirthMoment.supportedDates, displayedComponents: [.date, .hourAndMinute])
                        .environment(\.timeZone, BirthMoment.utc)
                        .environment(\.calendar, BirthMoment.calendar)
                    Stepper("Sekunde: \(BirthMoment.calendar.component(.second, from: wallClock))", value: Binding(
                        get: { BirthMoment.calendar.component(.second, from: wallClock) },
                        set: { value in
                            let previous = BirthMoment.calendar.component(.second, from: wallClock)
                            wallClock = wallClock.addingTimeInterval(Double(value - previous))
                        }
                    ), in: 0...59)
                    TextField("IANA vremenska zona", text: $zone)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .accessibilityIdentifier("person-timezone")
                    Menu("Česte vremenske zone") {
                        ForEach(["Europe/Zagreb", "Europe/London", "America/New_York", "Asia/Kolkata", "Australia/Sydney", "UTC"], id: \.self) { value in
                            Button(value) { zone = value }
                        }
                    }
                    if candidates.count > 1 {
                        Picker("Ponavljanje sata", selection: $repeatedChoice) {
                            Text("Odaberite pojavljivanje").tag(Optional<Int>.none)
                            ForEach(Array(candidates.enumerated()), id: \.offset) { index, date in
                                Text("\(index + 1). · \(BirthMoment.display(date)) UTC").tag(Optional(index))
                            }
                        }
                        Text("Ovo lokalno vrijeme pojavljuje se dvaput pri promjeni sata. Odaberite točan UTC trenutak.").font(.subheadline)
                    } else if let date = candidates.first {
                        LabeledContent("UTC trenutak", value: BirthMoment.display(date, seconds: true))
                    } else {
                        Text(TimeZone(identifier: zone) == nil ? "Nepoznata vremenska zona." : "Ovo lokalno vrijeme ne postoji zbog promjene sata. Odaberite drugo vrijeme.")
                            .font(.subheadline).foregroundStyle(AppPalette.error)
                    }
                } header: { Text("Rođenje") } footer: {
                    Text("Unesite vrijeme zapisano na mjestu rođenja. Odabrana zona automatski primjenjuje povijesni pomak i ljetno računanje vremena.")
                }
                SwiftUI.Section {
                    TextField("Geografska širina", text: $latitude).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("person-latitude")
                    TextField("Geografska dužina", text: $longitude).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("person-longitude")
                } header: { Text("Koordinate mjesta rođenja") } footer: {
                    Text("Sjever i istok su pozitivni; jug i zapad negativni. Za usporedbu s drugim programom unesite iste koordinate; točka u bazi gradova može se razlikovati. Ručni unos radi bez interneta.")
                }
                if let error { SwiftUI.Section { Text(error).foregroundStyle(AppPalette.error) } }
            }
            .navigationTitle(person == nil ? "Nova osoba" : "Uredi osobu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Odustani") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Spremi", action: save)
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !coordinatesValid || candidates.isEmpty || (candidates.count > 1 && repeatedChoice == nil))
                        .accessibilityIdentifier("save-person")
                }
            }
            .onChange(of: wallClock) { _, _ in repeatedChoice = nil; error = nil }
            .onChange(of: zone) { _, _ in repeatedChoice = nil; error = nil }
            .sheet(isPresented: $showCityPicker) {
                CityPickerView { city in
                    birthPlace = city.displayLabel
                    latitude = String(city.latitude)
                    longitude = String(city.longitude)
                    zone = city.timeZone
                    repeatedChoice = nil
                    error = nil
                }
                .desktopSheetSize()
            }
        }
    }
    private func save() {
        do {
            guard let lat = AstroMath.number(latitude), let lon = AstroMath.number(longitude) else {
                throw InputError.message("Unesite brojčane koordinate.")
            }
            let possibilities = try BirthMoment.candidates(wallClock: wallClock, zoneID: zone)
            let index = possibilities.count > 1 ? (repeatedChoice ?? -1) : 0
            guard possibilities.indices.contains(index) else { throw InputError.message("Provjerite lokalno vrijeme rođenja.") }
            let place = birthPlace.trimmingCharacters(in: .whitespacesAndNewlines)
            let value = Person(id: person?.id ?? UUID(), name: name.trimmingCharacters(in: .whitespacesAndNewlines), birthDate: possibilities[index], latitude: lat, longitude: lon, timeZone: zone, birthPlace: place.isEmpty ? nil : place)
            try value.validate()
            try onSave(value)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

@MainActor
private struct PeopleView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: PersonStore
    @Binding var selectedID: UUID?
    @State private var editing: Person?
    @State private var deleting: Person?
    @State private var error: String?
    var body: some View {
        NavigationStack {
            List {
                if store.people.isEmpty { Text("Još nema spremljenih osoba.").foregroundStyle(AppPalette.secondaryText) }
                ForEach(store.people) { person in
                    Button {
                        selectedID = person.id
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(person.name).foregroundStyle(.primary)
                            Text("\(BirthMoment.display(person.birthDate, zoneID: person.timeZone)) · \(person.timeZone)")
                                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Obriši", role: .destructive) { deleting = person }
                        Button("Uredi") { editing = person }.tint(AppPalette.accent)
                    }
                }
                if let error { Text(error).foregroundStyle(AppPalette.error) }
            }
            .navigationTitle("Osobe")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotovo") { dismiss() } } }
            .sheet(item: $editing) { person in PersonEditor(person: person) { try store.save($0) } }
            .confirmationDialog("Obrisati osobu?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }), titleVisibility: .visible) {
                Button("Obriši osobu", role: .destructive) {
                    guard let person = deleting else { return }
                    do { try store.delete(person.id) } catch { self.error = error.localizedDescription }
                    deleting = nil
                }
                Button("Odustani", role: .cancel) { deleting = nil }
            }
        }
    }
}

private struct LicenseView: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Label("Jyotish", systemImage: "sparkles").font(.largeTitle.bold())
                    Text("Swiss Ephemeris \(Ephemeris.version)").font(.headline)
                    Text(CityCatalog.licenseNotice).textSelection(.enabled)
                    Text(Ephemeris.licenseNotice).textSelection(.enabled)
                }.frame(maxWidth: .infinity, alignment: .leading).padding()
            }
            .navigationTitle("O aplikaciji")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotovo") { dismiss() } } }
        }
    }
}

// Catalyst sheets need a useful initial size in a resizable desktop window.
extension View {
    @ViewBuilder func desktopSheetSize() -> some View {
        #if targetEnvironment(macCatalyst)
        self.frame(minWidth: 540, idealWidth: 640, minHeight: 560, idealHeight: 700)
        #else
        self
        #endif
    }
}

private struct MonitorLayoutKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var monitorLayout: Bool {
        get { self[MonitorLayoutKey.self] }
        set { self[MonitorLayoutKey.self] = newValue }
    }
}

/// One layout instance preserves control state when a window crosses the breakpoint.
struct MonitorColumns<Left: View, Right: View>: View {
    @Environment(\.monitorLayout) private var wide
    let left: Left
    let right: Right

    init(@ViewBuilder left: () -> Left, @ViewBuilder right: () -> Right) {
        self.left = left()
        self.right = right()
    }

    var body: some View {
        let layout = wide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: 20))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
        layout {
            left.frame(maxWidth: .infinity, alignment: .topLeading)
            right.frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}

/// A fixed offset makes older report timestamps comparable without moving the
/// computed astronomical instant or changing the person's birth time zone.
private struct ReportTimeZonePicker: View {
    let zoneID: String
    let referenceDate: Date
    @Binding var fixed: Bool

    static func displayZone(base: String, referenceDate: Date, fixed: Bool) -> String {
        guard fixed, let zone = TimeZone(identifier: base),
              let offset = TimeZone(secondsFromGMT: zone.secondsFromGMT(for: referenceDate)) else { return base }
        return offset.identifier
    }

    var body: some View {
        Picker("Prikaz vremena", selection: $fixed) {
            Text(zoneID).tag(false)
            Text("Stalni \(Self.displayZone(base: zoneID, referenceDate: referenceDate, fixed: true))").tag(true)
        }
        .pickerStyle(.menu)
        if fixed {
            Text("Stalni pomak s početka godine; bez promjene na ljetno vrijeme.")
                .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
    }
}
