import SwiftUI
import JyotishCore

@MainActor
struct ContentView: View {
    @StateObject private var store: PersonStore
    @StateObject private var reviewPeriod: ReviewPeriodModel
    @State private var selectedID: UUID?
    @State private var screen: Screen = .natal
    @State private var visited: Set<Screen> = []
    @State private var showAdd = false
    @State private var showPeople = false
    @State private var showLicenses = false
    @State private var editing: Person?
    @AppStorage("classical-upgrade-v1") private var sahamaUpgradeAcknowledged = false
    @State private var showSahamaUpgrade = false

    init(defaults: UserDefaults, reviewDate: Date) {
        _reviewPeriod = StateObject(wrappedValue: ReviewPeriodModel(referenceDate: reviewDate))
        let store = PersonStore(defaults: defaults)
        _store = StateObject(wrappedValue: store)
        _selectedID = State(initialValue: store.selectedID)
        _screen = State(initialValue: store.selectedScreen)
    }

    private var person: Person? { store.people.first(where: { $0.id == selectedID }) ?? store.people.first }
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
                            .accessibilityIdentifier("screen-\(item.accessibilityKey)")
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
        VStack(spacing: 0) {
            #if !targetEnvironment(macCatalyst)
            phoneHeader
            #endif
            // Instantiate only opened modules. Keep their scroll and disclosure state,
            // but never start a calculation for an inactive page.
            ZStack {
                ForEach(Screen.allCases.filter { visited.contains($0) || screen == $0 }) { item in
                    ModulePage(screen: item, active: item == screen, store: store,
                               reviewPeriod: reviewPeriod, selectedID: $selectedID,
                               showAdd: $showAdd, showLicenses: $showLicenses, editing: $editing)
                        .opacity(item == screen ? 1 : 0)
                        .allowsHitTesting(item == screen)
                        .accessibilityHidden(item != screen)
                }
            }
        }
        #if targetEnvironment(macCatalyst)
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
        #else
        .toolbar(.hidden, for: .navigationBar)
        #endif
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
        .onAppear {
            if !store.people.isEmpty && !sahamaUpgradeAcknowledged { showSahamaUpgrade = true }
            if store.people.isEmpty { sahamaUpgradeAcknowledged = true }
        }
        .alert("Ažurirani izračuni", isPresented: $showSahamaUpgrade) {
            Button("U redu") { sahamaUpgradeAcknowledged = true }
        } message: {
            Text("Nakon ažuriranja izračuni se mogu promijeniti. Podaci rođenja su sačuvani.")
        }
        .onChange(of: person?.id) { _, id in store.selectedID = id }
        .onChange(of: screen, initial: true) { _, value in
            visited.insert(value)
            store.selectedScreen = value
        }
    }

    #if !targetEnvironment(macCatalyst)
    private var phoneHeader: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("Jyotish").font(.title3.bold())
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .padding(.horizontal, 60)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("app-title")
                HStack {
                    Button { showPeople = true } label: {
                        headerIcon("person.2", width: 56)
                    }
                    .accessibilityLabel("Osobe")
                    .accessibilityIdentifier("people")
                    Spacer()
                    Button { showAdd = true } label: {
                        headerIcon("plus", width: 44)
                    }
                    .accessibilityLabel("Dodaj osobu")
                    .accessibilityIdentifier("add-person")
                    .keyboardShortcut("n", modifiers: .command)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            Divider()
            screenPicker
        }
        .background(Color(uiColor: .systemBackground))
    }

    private func headerIcon(_ symbol: String, width: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 24, weight: .medium))
            .foregroundStyle(AppPalette.accent)
            .frame(width: width, height: 44)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Color(uiColor: .separator), lineWidth: 0.5))
            .contentShape(Rectangle())
    }

    private var screenPicker: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Screen.allCases) { item in
                        Button {
                            screen = item
                            proxy.scrollTo(item)
                        } label: {
                            Label(item.rawValue, systemImage: item.symbol)
                                .labelStyle(.titleAndIcon)
                                .font(.title3.weight(.semibold))
                                .fixedSize()
                                .padding(.horizontal, 16)
                                .padding(.vertical, 9)
                                .frame(minHeight: 48)
                                .foregroundStyle(screen == item ? Color.white : Color.primary)
                                .background(screen == item ? AppPalette.activeTab : Color.clear, in: Capsule())
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(screen == item ? .isSelected : [])
                        .accessibilityIdentifier("screen-\(item.id)")
                        .id(item)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("screen-picker")
            .onAppear { proxy.scrollTo(screen) }
        }
    }
    #endif
}

@MainActor
private struct ModulePage: View {
    let screen: Screen
    let active: Bool
    @ObservedObject var store: PersonStore
    @ObservedObject var reviewPeriod: ReviewPeriodModel
    @Binding var selectedID: UUID?
    @Binding var showAdd: Bool
    @Binding var showLicenses: Bool
    @Binding var editing: Person?
    @StateObject private var calculations = CalculationModel()
    @State private var sahamaScope: SahamaListScope = .natal
    @State private var jaiminiSelection = JaiminiSelection()

    private var person: Person? { store.people.first(where: { $0.id == selectedID }) ?? store.people.first }
    private var request: CalculationRequest? {
        guard let person else { return nil }
        if needsSolarPeriod && !reviewPeriod.isReady(for: person) { return nil }
        let date = screen == .natal || screen == .ashtakavarga || screen == .jaimini ? person.birthDate : max(person.birthDate, referenceDate)
        return CalculationRequest(person: person, kind: screen.kind ?? sahamaScope.calculationKind,
                                  year: needsSolarPeriod ? year : birthYear, referenceDate: date,
                                  sahamaMonth: screen == .sahamas ? monthSelection.wrappedValue : nil)
    }
    private var referenceDate: Date { reviewPeriod.referenceDate }
    private var year: Int { reviewPeriod.selection?.year ?? birthYear }
    private var monthSelection: Binding<Int> {
        Binding(get: { reviewPeriod.selection?.monthNumber ?? 1 }, set: { month in
            guard let person else { return }
            Task {
                guard self.person == person else { return }
                await reviewPeriod.selectMonth(month, for: person)
            }
        })
    }
    private var needsSolarPeriod: Bool {
        screen == .annual || screen == .masa || (screen == .sahamas && sahamaScope != .natal)
    }
    private var birthYear: Int {
        guard let person else { return 1800 }
        var calendar = BirthMoment.calendar
        calendar.timeZone = TimeZone(identifier: person.timeZone) ?? BirthMoment.utc
        return calendar.component(.year, from: person.birthDate)
    }

    var body: some View {
        GeometryReader { window in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        personHeader
                        if let message = store.storageError {
                            ErrorCard(message: message)
                            if store.recoveryData != nil && !store.people.isEmpty {
                                Button("Oporavi čitljive osobe u novoj kopiji") {
                                    do { try store.recover() } catch { store.storageError = error.localizedDescription }
                                }
                            }
                        }
                        if let person {
                            controls(for: person)
                            if needsSolarPeriod, let error = reviewPeriod.error {
                                ErrorCard(message: error)
                            } else if (needsSolarPeriod && (reviewPeriod.isLoading || !reviewPeriod.isReady(for: person))) || calculations.isLoading {
                                calculationProgress
                            } else if let error = calculations.error {
                                ErrorCard(message: error)
                            } else if let output = calculations.output, calculations.outputRequest == request {
                                results(output, person: person)
                            } else {
                                calculationProgress
                            }
                        } else {
                            ContentUnavailableView("Vaša prva karta", systemImage: "sparkles")
                            Button("Dodaj osobu", systemImage: "plus") { showAdd = true }
                                .buttonStyle(.borderedProminent).foregroundStyle(AppPalette.onAccent).frame(maxWidth: .infinity)
                        }
                        Button("O aplikaciji i licencama", systemImage: "info.circle") { showLicenses = true }
                            .font(.subheadline).frame(maxWidth: .infinity)
                    }
                    .padding(window.size.width >= 820 ? 20 : 16)
                    .frame(maxWidth: 1180)
                    .frame(maxWidth: .infinity)
                    .environment(\.monitorLayout, window.size.width >= 820)
                    .environment(\.workspaceSize, window.size)
                }
                .accessibilityIdentifier("calculation-results-scroll")
                .background(Color(uiColor: .systemGroupedBackground))
                .onChange(of: jaiminiSelection.page) { _, _ in
                    proxy.scrollTo("jaimini-start", anchor: .top)
                }
            }
        }
        .task(id: active ? request : nil) {
            guard active, let request, calculations.outputRequest != request else { return }
            await calculations.calculate(request)
        }
        .task(id: active && !needsSolarPeriod ? person : nil) {
            if active, !needsSolarPeriod, let person, !Task.isCancelled {
                reviewPeriod.selectNonSolarDate(referenceDate, for: person)
            }
        }
        .task(id: active && needsSolarPeriod ? person : nil) {
            if active, needsSolarPeriod, let person, !reviewPeriod.isReady(for: person) {
                await reviewPeriod.selectDate(referenceDate, for: person)
            }
        }
    }

    private var calculationProgress: some View {
        ProgressView("Računanje…")
            .frame(maxWidth: .infinity).padding(32)
            .accessibilityIdentifier("calculation-progress")
    }

    private var personHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(screen.rawValue).font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                if needsSolarPeriod {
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
        if screen != .ashtakavarga && screen != .natal {
        DataCard {
            DatePicker("Datum pregleda", selection: Binding(
                get: { max(person.birthDate, referenceDate) },
                set: { selectReferenceDate($0) }
            ), in: person.birthDate...BirthMoment.supportedDates.upperBound,
               displayedComponents: [.date, .hourAndMinute])
                .environment(\.timeZone, TimeZone(identifier: person.timeZone) ?? BirthMoment.utc)
                .accessibilityIdentifier("review-date")
            Button("Sada", systemImage: "clock") { selectReferenceDate(.now) }
        }
        }
        if screen == .sahamas {
            DataCard {
                Picker("Vrsta sahama", selection: $sahamaScope) {
                    ForEach(SahamaListScope.allCases) { scope in
                        Text(scope.rawValue).tag(scope)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("sahama-scope-picker")
            }
        }
        if needsSolarPeriod {
            DataCard {
                Stepper("Godina povratka: \(year.formatted(.number.grouping(.never)))", value: Binding(
                    get: { year },
                    set: { value in
                        Task {
                            guard self.person == person else { return }
                            await reviewPeriod.selectYear(value, for: person)
                        }
                    }
                ), in: min(2398, birthYear)...2398)
                .disabled(reviewPeriod.isLoading)
                .accessibilityIdentifier("review-year")
            }
        }
    }

    private func selectReferenceDate(_ date: Date) {
        guard let person else { return }
        if !needsSolarPeriod {
            reviewPeriod.selectNonSolarDate(date, for: person)
            return
        }
        Task {
            guard self.person == person else { return }
            await reviewPeriod.selectDate(date, for: person)
        }
    }

    @ViewBuilder private func results(_ output: CalculationOutput, person: Person) -> some View {
        switch screen {
        case .natal:
            NatalView(chart: output.natal, report: output.bhavas[output.natal.julianDay], special: output.specialPoints,
                      shadbala: output.natalShadbala, shadbalaError: output.shadbalaError,
                      yogas: output.natalYogas)
        case .dasha:
            DashaView(periods: output.mahaDashas, current: output.currentDashas, referenceDate: referenceDate, zoneID: person.timeZone)
        case .annual:
            if let annual = output.annual {
                AnnualView(annual: annual, report: output.bhavas[annual.chart.julianDay], zoneID: person.timeZone, tajika: output.annualTajika,
                           strength: output.annualStrength, referenceDate: referenceDate)
            }
        case .masa:
            MasaView(months: output.months, bhavas: output.bhavas, zoneID: person.timeZone, tajikaReports: output.monthlyTajika,
                     strengthReports: output.monthlyStrength, referenceDate: referenceDate,
                     selectedMonth: monthSelection)
        case .transit:
            if let transit = output.transit {
                TransitComparisonView(natal: output.natal, transit: transit, date: referenceDate, zoneID: person.timeZone)
            }
        case .ashtakavarga:
            if let result = output.ashtakavarga {
                AshtakavargaView(result: result, ascendantSign: output.natal.ascendantSign)
            }
        case .sahamas:
            SahamaPageView(output: output, zoneID: person.timeZone, scope: sahamaScope,
                           selectedMonth: monthSelection)
        case .jaimini:
            if let chart = output.jaimini {
                JaiminiView(chart: chart, periods: chart.periods(birthDate: person.birthDate,
                    at: max(referenceDate, person.birthDate)), selection: $jaiminiSelection)
                    .id(person)
            }
        }
    }
}

struct DataCard<Content: View>: View {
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
    let report: BhavaReport?
    let special: NatalSpecialPoints?
    let shadbala: [ShadbalaRow]?
    let shadbalaError: String?
    let yogas: [NatalYogaResult]
    @State private var varga: Varga = .d1
    var body: some View {
        DataCard {
            Picker("Divizijska karta", selection: $varga) {
                ForEach(Varga.allCases) { option in Text(option.label).tag(option) }
            }.pickerStyle(.menu)
                .accessibilityIdentifier("natal-results")
        }
        ChartDataView(chart: chart, varga: varga, includesLagnaInList: varga == .d1, report: report)
        NatalYogaCard(yogas: NatalYoga.summary(yogas))
        ShadbalaCard(rows: shadbala, error: shadbalaError)
        if let special {
            DataCard {
                Text("Posebne točke · D1").font(.headline)
                LabeledContent("Arudha Lagna · AL", value: Astro.signs[special.arudhaSign])
                LabeledContent("Upapada · UL", value: Astro.signs[special.upapadaSign])
                LabeledContent("Darapada · A7", value: Astro.signs[special.darapadaSign])
                DisclosureGroup("Kako se računaju arudhe") {
                    Text("BPHS 29.1–5 · Od vladara ponovi udaljenost od početnog znaka do vladara. Ako rezultat pada u početni znak, uzmi deseti, a za sedmi uzmi četvrti od početnog znaka.")
                }
                GulikaRows(gulika: special.gulika, error: special.gulikaError)
            }
        }
    }
}

private struct NatalYogaCard: View {
    let yogas: [NatalYogaResult]

    var body: some View {
        DataCard {
            Text("Natalne yoge · D1").font(.headline)
            ForEach(yogas) { yoga in
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 16) {
                        Text(yoga.name).fontWeight(.semibold).fixedSize()
                        Spacer(minLength: 8)
                        Text(yoga.planets.joined(separator: ", ")).fixedSize()
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(yoga.name).fontWeight(.semibold)
                        Text(yoga.planets.joined(separator: ", "))
                    }
                }
                .font(.body)
                .accessibilityElement(children: .combine)
                if let source = NatalYoga.sources[yoga.familyID] {
                    Text(source + " · " + yoga.reference).font(.caption)
                }
                if yoga.id != yogas.last?.id { Divider() }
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
            Text("SB · Shadbala · natalna D1").font(.headline).accessibilityIdentifier("natal-shadbala")
            if let rows {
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
            } else {
                Text(error ?? "SB izračun nije dostupan za ovu kartu.")
                    .foregroundStyle(AppPalette.secondaryText)
            }
        }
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

struct ChartDataView: View {
    @Environment(\.monitorLayout) private var wide
    @Environment(\.workspaceSize) private var workspaceSize
    let chart: Chart
    var varga: Varga = .d1
    let includesLagnaInList: Bool
    let report: BhavaReport?
    let muntha: Double?
    @AppStorage("chart.d1.showBhavas") private var showBhavas = false
    private var layout: BhavaChalit? { varga == .d1 ? report?.layout : nil }
    private var selectedBhavas: BhavaChalit? { showBhavas ? layout : nil }
    private var columnCount: Int { varga != .d1 ? 3 : (layout == nil ? 5 : 6) }

    init(chart: Chart, varga: Varga = .d1, includesLagnaInList: Bool = false,
         report: BhavaReport? = nil, muntha: Double? = nil) {
        self.report = report
        self.muntha = muntha
        self.chart = chart
        self.varga = varga
        self.includesLagnaInList = includesLagnaInList
    }
    private var ascendantSign: Int? { try? varga.signIndex(longitude: chart.ascendantLongitude) }
    var body: some View {
        DataCard {
            if layout != nil {
                Picker("Prikaz karte", selection: $showBhavas) {
                    Text("D1 · Rāśi").tag(false)
                    Text("Bhāva Chalit").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 420)
                .accessibilityIdentifier("d1-chart-mode")
                Text(showBhavas
                     ? "Śrīpati · Brojevi u karti označavaju kuće. Znakovi planeta ostaju isti."
                     : "Rāśi · Brojevi u karti označavaju znakove zodijaka.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            } else {
                Text(varga.label).font(.headline)
                if varga == .d1, case .unavailable(let message) = report {
                    Text("Bhāva Chalit nije dostupan. \(message)")
                        .font(.subheadline).foregroundStyle(AppPalette.warning)
                }
            }
            if let ascendantSign {
                if wide {
                    // Reserve the drawing before the grid measures its longest planet row.
                    let side = min(420, (workspaceSize.width * 0.4).rounded(.down))
                    HStack(alignment: .top, spacing: 20) {
                        VStack {
                            NorthIndianChart(chart: chart, varga: varga, ascendantSign: ascendantSign,
                                             bhavas: selectedBhavas, sideLength: side)
                        }
                        .frame(width: side)
                        planetTable(ascendantSign: ascendantSign)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    NorthIndianChart(chart: chart, varga: varga, ascendantSign: ascendantSign, bhavas: selectedBhavas)
                        .frame(maxWidth: 420)
                        .frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 8) {
                        planetDetails(ascendantSign: ascendantSign)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                if let layout {
                    if let muntha {
                        let signHouse = Astro.house(sign: Int(Astro.normalize(muntha) / 30), ascendantSign: ascendantSign)
                        LabeledContent("Muntha", value: "Rāśi \(signHouse) · Bhāva \(bhavaLabel(muntha, layout))")
                            .font(.subheadline).monospacedDigit()
                    }
                    BhavaLimits(layout: layout)
                }
            } else {
                Text("Divizijsku kartu nije moguće izračunati.").foregroundStyle(AppPalette.error)
            }
        }
    }

    private func bhavaLabel(_ longitude: Double, _ layout: BhavaChalit) -> String {
        if let number = layout.house(at: longitude) { return String(number) }
        if let edge = layout.junction(at: longitude) { return "\(edge.before)/\(edge.after)" }
        return "—"
    }

    private func houseValue(_ label: String, bhava: Bool) -> some View {
        let active = layout != nil && showBhavas == bhava
        return Text(label).monospacedDigit()
            .fontWeight(active ? .bold : .regular)
            .foregroundStyle(active ? AppPalette.accent : Color.primary)
            .accessibilityLabel((bhava ? "Kuća po Śrīpatiju " : "Kuća po znaku ") + label)
    }

    private func navamsha(_ longitude: Double) -> String {
        guard let sign = try? Varga.d9.signIndex(longitude: longitude) else { return "—" }
        return Astro.signs[sign]
    }

    @ViewBuilder private func nakshatraDetails(_ longitude: Double) -> some View {
        if varga == .d1, let nak = try? Nakshatra.at(longitude: longitude) {
            Text("\(nak.name) · pada \(nak.pada) · vladar \(nak.lord)")
                .font(.subheadline)
                .foregroundStyle(AppPalette.secondaryText)
            if !wide {
                Text("Navamša (D9) · \(navamsha(longitude))")
                    .font(.subheadline)
                    .foregroundStyle(AppPalette.secondaryText)
            }
        }
    }

    private func planetTable(ascendantSign: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if !includesLagnaInList {
                LabeledContent("Lagna", value: Astro.signs[ascendantSign])
            }
            Grid(alignment: .leading, horizontalSpacing: layout == nil ? 14 : 10, verticalSpacing: 5) {
                GridRow {
                    Text(includesLagnaInList ? "Točka" : "Planet")
                    Text("Znak")
                    if varga == .d1 {
                        Text("Stupanj")
                        Text("Navamša (D9)")
                    }
                    if layout != nil {
                        Text("Rāśi")
                        Text("Bhāva")
                    } else { Text("Kuća") }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppPalette.secondaryText)
                Divider().gridCellColumns(columnCount)
                if includesLagnaInList {
                    GridRow {
                        Text("Lagna").fontWeight(.semibold)
                        Text(Astro.signs[ascendantSign])
                        Text("\(chart.ascendantLongitude.truncatingRemainder(dividingBy: 30), specifier: "%.2f")°")
                            .monospacedDigit()
                        Text(navamsha(chart.ascendantLongitude))
                        houseValue("1", bhava: false)
                        if layout != nil { houseValue("1", bhava: true) }
                    }
                    nakshatraDetails(chart.ascendantLongitude)
                        .gridCellColumns(columnCount)
                }
                ForEach(Astro.planetOrder, id: \.self) { name in
                    if let position = chart.positions[name], let sign = try? varga.signIndex(longitude: position.longitude) {
                        GridRow {
                            Text(name + (position.isRetrograde ? " ᴿ" : "")).fontWeight(.medium)
                            Text(Astro.signs[sign])
                            if varga == .d1 {
                                Text("\(position.degree, specifier: "%.2f")°").monospacedDigit()
                                Text(navamsha(position.longitude))
                            }
                            houseValue(String(Astro.house(sign: sign, ascendantSign: ascendantSign)), bhava: false)
                            if let layout {
                                houseValue(bhavaLabel(position.longitude, layout), bhava: true)
                            }
                        }
                        nakshatraDetails(position.longitude)
                            .gridCellColumns(columnCount)
                    }
                }
            }
            .font(.subheadline)
            .textSelection(.enabled)
        }
    }

    @ViewBuilder private func planetDetails(ascendantSign: Int) -> some View {
        if includesLagnaInList {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Lagna").fontWeight(.semibold)
                    Spacer()
                    Text(Astro.signs[ascendantSign])
                }
                Text("\(chart.ascendantLongitude.truncatingRemainder(dividingBy: 30), specifier: "%.5f")° · kuća 1")
                    .font(.body).monospacedDigit()
                nakshatraDetails(chart.ascendantLongitude)
            }
            .accessibilityElement(children: .combine)
        } else {
            LabeledContent("Lagna", value: Astro.signs[ascendantSign])
            if varga == .d1 {
                Text("\(AstroMath.position(chart.ascendantLongitude)) · JD \(chart.julianDay, specifier: "%.7f")")
                    .font(.subheadline).monospacedDigit().foregroundStyle(AppPalette.secondaryText)
            }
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
                        let bySign = Astro.house(sign: sign, ascendantSign: ascendantSign)
                        Text("\(position.degree, specifier: "%.5f")°").monospacedDigit()
                        if let layout {
                            HStack(spacing: 12) {
                                houseValue("Rāśi \(bySign)", bhava: false)
                                houseValue("Bhāva " + bhavaLabel(position.longitude, layout), bhava: true)
                            }.font(.subheadline)
                        } else {
                            Text("Kuća \(bySign)").font(.subheadline)
                        }
                        nakshatraDetails(position.longitude)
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

private struct BhavaLimits: View {
    let layout: BhavaChalit
    @Environment(\.monitorLayout) private var wide

    var body: some View {
        DisclosureGroup("Granice i središta kuća · Śrīpati") {
            VStack(alignment: .leading, spacing: 10) {
                Text("Rāśi broji znakove od Lagne. Bhāva prikazuje kuću između dviju granica. Na samoj granici prikazana su oba broja, npr. 7/8.")
                Text("Hāyanaratna 1.9 · Kuće za učinke položaja, znakovi za dostojanstva i aspekte.")
                    .foregroundStyle(AppPalette.secondaryText)
                if wide {
                    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 7) {
                        GridRow {
                            Text("Kuća")
                            Text("Početak")
                            Text("Središte")
                            Text("Kraj")
                        }.fontWeight(.semibold)
                        ForEach(layout.houses) { house in
                            GridRow {
                                Text(String(house.number)).fontWeight(.semibold)
                                Text(AstroMath.positionDMS(house.start))
                                Text(AstroMath.positionDMS(house.middle)).fontWeight(.medium)
                                Text(AstroMath.positionDMS(house.end))
                            }
                        }
                    }
                } else {
                    ForEach(layout.houses) { house in
                        Divider()
                        Text("Kuća \(house.number)").fontWeight(.semibold)
                        LabeledContent("Početak", value: AstroMath.positionDMS(house.start))
                        LabeledContent("Središte", value: AstroMath.positionDMS(house.middle))
                        LabeledContent("Kraj", value: AstroMath.positionDMS(house.end))
                    }
                }
            }
            .padding(.top, 8)
            .font(.subheadline).monospacedDigit().textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("d1-bhava-limits")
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
    let bhavas: BhavaChalit?
    var sideLength: CGFloat? = nil
    private let centers: [CGPoint] = [
        CGPoint(x: 0.50, y: 0.25), CGPoint(x: 0.25, y: 0.085), CGPoint(x: 0.085, y: 0.25),
        CGPoint(x: 0.25, y: 0.50), CGPoint(x: 0.085, y: 0.75), CGPoint(x: 0.25, y: 0.915),
        CGPoint(x: 0.50, y: 0.75), CGPoint(x: 0.75, y: 0.915), CGPoint(x: 0.915, y: 0.75),
        CGPoint(x: 0.75, y: 0.50), CGPoint(x: 0.915, y: 0.25), CGPoint(x: 0.75, y: 0.085)
    ]
    private let shortNames = ["Sunce": "Su", "Mjesec": "Mo", "Mars": "Ma", "Merkur": "Me", "Jupiter": "Ju", "Venera": "Ve", "Saturn": "Sa", "Rahu": "Ra", "Ketu": "Ke"]
    private func names(in house: Int) -> String {
        Astro.planetOrder.compactMap { name -> String? in
            guard let position = chart.positions[name] else { return nil }
            if let bhavas {
                guard bhavas.house(at: position.longitude) == house else { return nil }
            } else {
                guard let sign = try? varga.signIndex(longitude: position.longitude),
                      Astro.house(sign: sign, ascendantSign: ascendantSign) == house else { return nil }
            }
            return (shortNames[name] ?? name) + (position.isRetrograde ? "ᴿ" : "")
        }.joined(separator: " ")
    }
    private func drawing(side: CGFloat) -> some View {
        ZStack {
            NorthIndianChartFrame().stroke(AppPalette.outline, lineWidth: 2)
            ForEach(0..<12, id: \.self) { index in
                VStack(spacing: 2) {
                    Text(String(bhavas == nil ? (ascendantSign + index) % 12 + 1 : index + 1))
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
        .frame(width: side, height: side)
    }

    var body: some View {
        Group {
            if let sideLength {
                drawing(side: sideLength)
            } else {
                GeometryReader { geometry in
                    drawing(side: min(geometry.size.width, geometry.size.height))
                }
                .aspectRatio(1, contentMode: .fit)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sjevernoindijska \(bhavas == nil ? varga.label : "Bhāva Chalit") karta. Lagna \(Astro.signs[ascendantSign]). Položaji su navedeni u tablici.")
        if let bhavas {
            ForEach(Astro.planetOrder, id: \.self) { name in
                if let planet = chart.positions[name], let edge = bhavas.junction(at: planet.longitude) {
                    Text("\(name) na granici kuća \(edge.before) i \(edge.after)")
                        .font(.caption).foregroundStyle(AppPalette.secondaryText)
                }
            }
        }
    }
}

private struct GulikaRows: View {
    let gulika: GulikaResult?
    let error: String?
    var body: some View {
        if let gulika {
            LabeledContent("Gulika", value: AstroMath.position(gulika.longitude))
        } else if let error {
            Text("Gulika: \(error)").font(.subheadline).foregroundStyle(AppPalette.secondaryText)
        }
    }
}

private struct DashaView: View {
    let periods: [DashaPeriod]
    let current: [DashaPeriod]
    let referenceDate: Date
    let zoneID: String
    private let levels = ["Maha", "Antar", "Pratyantar", "Sookshma", "Prana"]
    var body: some View {
        DataCard {
            Text("Vimšottari").font(.headline).accessibilityIdentifier("dasha-results")
            Text("BPHS 46.12–16 · Početni udio odgovara proteklom vremenu Mjeseca u nakšatri. Godina traje 365,25 dana.").font(.caption)
            Text(BirthMoment.display(referenceDate, zoneID: zoneID, seconds: true)).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            ForEach(Array(current.prefix(3).enumerated()), id: \.offset) { index, period in
                PeriodRow(period: period, title: "\(levels[min(index, levels.count - 1)]) · \(period.lord)", zoneID: zoneID)
            }
        }
        DataCard {
            DisclosureGroup("Sookshma i Prana") {
                ForEach(Array(current.enumerated().dropFirst(3)), id: \.offset) { index, period in
                    PeriodRow(period: period, title: levels[index] + " · " + period.lord, zoneID: zoneID)
                }
            }
            Text("Mahadaše i podrazdoblja").font(.headline)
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

private struct TajikaAspectsCard: View {
    let report: TajikaChartReport
    let identifier: String
    var body: some View {
        DataCard {
            Text("Tājika · geometrija parova").font(.headline).accessibilityIdentifier(identifier)
            Text("Hāyanaratna 3 · primjenjuje se manji od dvaju pojedinačnih orbisa. Oznake opisuju odnose planeta bez prognoze.")
                .font(.subheadline)
            ForEach(report.global, id: \.self) { Text($0) }
            ForEach(report.pairs) { pair in
                let r = pair.relation
                DisclosureGroup {
                    ForEach(pair.details, id: \.self) { Text($0) }
                } label: {
                    VStack(alignment: .leading) {
                        Text("\(r.planetA) – \(r.planetB) · \(r.aspect ?? "bez aspekta")").bold()
                        if r.aspect != nil {
                            Text("Odstupanje \(r.orbDifference, specifier: "%.4f")° · orbis \(r.combinedOrb, specifier: "%.2f")°")
                        }
                        if !pair.labels.isEmpty {
                            Text(pair.labels.joined(separator: " · "))
                        }
                    }
                }
                .accessibilityIdentifier(identifier + (pair.labels.isEmpty ? "-pair-" : "-labels-") + pair.id)
                Divider()
            }
        }
    }
}

private struct PatyamsaRows: View {
    let dasha: PatyamsaDasha
    let referenceDate: Date
    let zoneID: String

    var body: some View {
        ForEach(dasha.periods, id: \.lord) { period in
            DisclosureGroup {
                if let children = try? dasha.subperiods(of: period) {
                    ForEach(children, id: \.lord) { child in
                        row(child)
                    }
                } else {
                    Text("Podrazdoblja nisu dostupna.").foregroundStyle(AppPalette.secondaryText)
                }
            } label: {
                row(period)
            }
        }
    }

    private func row(_ period: DashaPeriod) -> some View {
        let active = period.contains(referenceDate)
        let title = active ? period.lord + " · na datum pregleda" : period.lord
        return PeriodRow(period: period, title: title, zoneID: zoneID)
            .foregroundStyle(active ? AppPalette.accent : Color.primary)
    }
}

private struct AnnualView: View {
    let annual: AnnualResult
    let report: BhavaReport?
    let zoneID: String
    let tajika: TajikaChartReport?
    let strength: [PlanetaryStrengthRow]
    let referenceDate: Date
    @State private var fixedOffset = false
    private var reportZoneID: String {
        ReportTimeZonePicker.displayZone(base: zoneID, referenceDate: annual.returnDate, fixed: fixedOffset)
    }
    var body: some View {
        ChartDataView(chart: annual.chart, includesLagnaInList: true,
                      report: report, muntha: annual.munthaLongitude)
        PlanetStrengthCard(rows: strength, identifier: "annual-planet-strength")
        aspectsCard
        MonitorColumns {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                specialCard
            }
        } right: {
            VStack(alignment: .leading, spacing: 16) {
                lordCard
                patyamsaCard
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
            GulikaRows(gulika: annual.gulika, error: annual.gulikaError)
        }
    }

    private var lordCard: some View {
        DataCard {
            Text("Varshesha · godišnji vladar").font(.headline)
            LabeledContent("Odabir", value: annual.varsheshwara.winner?.planet ?? "Nema kvalificiranog kandidata")
            Text("Hāyanaratna 5.8 · " + annual.varsheshwara.reason).font(.caption)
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
        }
    }

    @ViewBuilder private var aspectsCard: some View {
        if let tajika {
            TajikaAspectsCard(report: tajika, identifier: "annual-tajika-aspects")
        } else {
            ErrorCard(message: "Tajika aspekti nisu dostupni.")
        }
    }

    private var patyamsaCard: some View {
        DataCard {
            Text("Godišnje daše · Pātyāṃśa").font(.headline).accessibilityIdentifier("annual-patyamsa")
            ReportTimeZonePicker(zoneID: zoneID, referenceDate: annual.returnDate, fixed: $fixedOffset)
            PatyamsaRows(dasha: annual.patyamsa, referenceDate: referenceDate, zoneID: reportZoneID)
                .id(annual.returnDate)
        }
    }
}

private struct MasaView: View {
    let months: [MasaResult]
    let bhavas: [Double: BhavaReport]
    let zoneID: String
    let tajikaReports: [Int: TajikaChartReport]
    let strengthReports: [Int: [PlanetaryStrengthRow]]
    let referenceDate: Date
    @Binding var selectedMonth: Int
    @State private var fixedOffset = false
    private var reportZoneID: String {
        ReportTimeZonePicker.displayZone(base: zoneID, referenceDate: months.first?.returnDate ?? referenceDate, fixed: fixedOffset)
    }
    private var month: MasaResult? { months.first { $0.monthNumber == selectedMonth } }
    var body: some View {
        DataCard {
            Text("12 solarnih mjesečnih ulazaka").font(.headline)
            ReportTimeZonePicker(zoneID: zoneID, referenceDate: months.first?.returnDate ?? referenceDate, fixed: $fixedOffset)
            Picker("Masa", selection: $selectedMonth) {
                ForEach(months) { Text("Masa \($0.monthNumber) · \(BirthMoment.display($0.returnDate, zoneID: reportZoneID))").tag($0.monthNumber) }
            }.pickerStyle(.menu)
        }
        if let month {
            DataCard {
                LabeledContent("Masa \(month.monthNumber)", value: BirthMoment.display(month.returnDate, zoneID: reportZoneID, seconds: true))
                Text(reportZoneID).font(.subheadline).foregroundStyle(AppPalette.secondaryText)
                if let lord = month.monthLord {
                    LabeledContent("Vladar mjeseca", value: lord.winner?.planet ?? "Nema kvalificiranog kandidata")
                    Text("Hāyanaratna 8.4 · " + lord.reason).font(.caption)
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
            ChartDataView(chart: month.chart, includesLagnaInList: true,
                          report: bhavas[month.chart.julianDay], muntha: month.munthaLongitude)
            if let strength = strengthReports[month.monthNumber] {
                PlanetStrengthCard(rows: strength, identifier: "monthly-planet-strength")
            }
            if let report = tajikaReports[month.monthNumber] {
                TajikaAspectsCard(report: report, identifier: "monthly-tajika-aspects")
            } else {
                ErrorCard(message: "Tajika izvještaj za odabrani mjesec nije dostupan.")
            }
            DataCard {
                GulikaRows(gulika: month.gulika, error: month.gulikaError)
            }
            DataCard {
                Text("Mjesečne daše · Pātyāṃśa").font(.headline).accessibilityIdentifier("monthly-patyamsa")
                PatyamsaRows(dasha: month.patyamsa, referenceDate: referenceDate, zoneID: reportZoneID)
                    .id(month.returnDate)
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
        if let person {
            let wall = BirthMoment.wallClock(from: person.birthDate, zoneID: person.timeZone)
            let options = try? BirthMoment.candidates(wallClock: wall, zoneID: person.timeZone)
            _repeatedChoice = State(initialValue: options?.firstIndex { abs($0.timeIntervalSince(person.birthDate)) < 1 })
        }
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
                    TextField("Ime", text: $name)
                        .textContentType(.name)
                        .submitLabel(.done)
                        .accessibilityIdentifier("person-name")
                }
                SwiftUI.Section("Mjesto rođenja") {
                    Button {
                        showCityPicker = true
                    } label: {
                        Label("Pronađi grad", systemImage: "magnifyingglass")
                    }.accessibilityIdentifier("birthplace-picker")
                    TextField("Naziv mjesta (opcionalno)", text: Binding(
                        get: { birthPlace },
                        set: { value in
                            if value != birthPlace && (!birthPlace.isEmpty || person != nil) {
                                latitude = ""
                                longitude = ""
                                zone = ""
                            }
                            birthPlace = value
                        }))
                        .accessibilityIdentifier("person-birthplace")
                }
                SwiftUI.Section {
                    TextField("Geografska širina", text: $latitude).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("person-latitude")
                    TextField("Geografska dužina", text: $longitude).keyboardType(.numbersAndPunctuation).accessibilityIdentifier("person-longitude")
                } header: { Text("Koordinate mjesta rođenja") }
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
                    } else if let date = candidates.first {
                        LabeledContent("UTC trenutak", value: BirthMoment.display(date, seconds: true))
                    } else {
                        Text(TimeZone(identifier: zone) == nil ? "Nepoznata vremenska zona." : "Nepostojeće lokalno vrijeme.")
                            .font(.subheadline).foregroundStyle(AppPalette.error)
                    }
                } header: { Text("Rođenje") }
                if let error { SwiftUI.Section { Text(error).foregroundStyle(AppPalette.error) } }
            }
            .scrollDismissesKeyboard(.immediately)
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
                    .accessibilityIdentifier("saved-person-\(person.id)")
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

private struct WorkspaceSizeKey: EnvironmentKey {
    static let defaultValue = CGSize(width: 900, height: 700)
}

extension EnvironmentValues {
    var workspaceSize: CGSize {
        get { self[WorkspaceSizeKey.self] }
        set { self[WorkspaceSizeKey.self] = newValue }
    }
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
    }
}
