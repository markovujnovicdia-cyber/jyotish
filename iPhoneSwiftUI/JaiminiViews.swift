import SwiftUI
import JyotishCore

struct JaiminiSelection {
    enum Page: String, CaseIterable {
        case karakas = "Karake", argalas = "Argale"
    }
    var page: Page = .karakas
    var origin: Jaimini.Origin = .house(1)
}

private extension Jaimini.Planet {
    var briefDegree: String {
        let rounded = String(format: "%.5f", degree)
        return rounded == "30.00000" ? exactDegree : rounded.replacingOccurrences(of: ".", with: ",") + "°"
    }

    // Swift's shortest round-tripping decimal distinguishes adjacent Double values.
    var exactDegree: String { String(degree).replacingOccurrences(of: ".", with: ",") + "°" }
}

private extension Jaimini.Karaka {
    var abbreviation: String { roles.map(\.rawValue).joined(separator: " / ") }
}

private struct PlanetLabel: View {
    let planet: Jaimini.Planet
    let periods: Jaimini.Periods?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(planet.id).fontWeight(.semibold)
            if let levels = periods?.levels(for: planet.id), !levels.isEmpty {
                Text(levels.map(\.rawValue).joined(separator: " · "))
                    .font(.footnote.weight(.semibold)).foregroundStyle(AppPalette.accent)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct JaiminiView: View {
    let chart: Jaimini
    let periods: Jaimini.Periods?
    @Binding var selection: JaiminiSelection
    @State private var detail: Jaimini.Karaka?
    @State private var report: Jaimini.Argala?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Jaimini", selection: $selection.page) {
                ForEach(JaiminiSelection.Page.allCases, id: \.self) { page in
                    Text(page.rawValue).tag(page)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("jaimini-pages")
            .id("jaimini-start")

            if !chart.missing.isEmpty {
                Text("Nedostaju valjani položaji D1 · " + chart.missing.joined(separator: ", "))
                    .foregroundStyle(AppPalette.error)
            }
            if chart.ascendant == nil { Text("Nedostaje lagna. Kuće nisu dostupne.") }
            if periods == nil {
                Text("Vimšottari nije dostupna za odabrani trenutak.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            }
            switch selection.page {
            case .karakas: karakas
            case .argalas: argalas
            }
            method
        }
        // The parent keys this view by the complete profile. A date change only
        // replaces the period labels, without rebuilding the natal pairs.
        .onChange(of: selection.origin, initial: true) { _, origin in
            report = chart.argala(from: origin)
        }
        .sheet(item: $detail) { karaka in
            KarakaDetails(chart: chart, karaka: karaka, periods: periods) {
                selection.origin = karaka.role.map(Jaimini.Origin.karaka) ?? .planet(karaka.id)
                selection.page = .argalas
                detail = nil
            }
            .desktopSheetSize()
        }
    }

    private var karakas: some View {
        DataCard {
            Text("Čara karake · D1").font(.headline).accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("jaimini-karakas")
            if chart.karakas.isEmpty {
                Text("Za poredak je potrebno svih sedam planeta od Sunca do Saturna.")
            }
            ForEach(chart.karakas) { row in
                Divider()
                Button { detail = row } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(row.abbreviation).font(.headline).foregroundStyle(AppPalette.accent)
                                PlanetLabel(planet: row.planet, periods: periods)
                            }
                            if row.role == nil {
                                Text("Zajednički rang \(row.rank) · uloga nerazriješena")
                                    .font(.subheadline.weight(.semibold))
                            }
                            Text("\(Astro.signs[row.planet.sign]) · \(row.planet.briefDegree) · \(house(row.planet))")
                                .font(.subheadline).monospacedDigit().foregroundStyle(AppPalette.secondaryText)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.footnote).accessibilityHidden(true)
                    }
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Otvori značenje i položaje karake")
                .accessibilityIdentifier("karaka-\(row.abbreviation)")
            }
        }
    }

    private func house(_ planet: Jaimini.Planet) -> String {
        planet.house.map { "\($0). kuća" } ?? "Kuća nepoznata"
    }

    private func title(_ origin: Jaimini.Origin) -> String {
        let sign = chart.originSign(origin).map { Astro.signs[$0] } ?? "Nedostupan znak"
        switch origin {
        case .house(let n): return "\(n). kuća · \(sign)"
        case .planet(let name): return "\(name) · \(sign)"
        case .karaka(let role):
            let name = chart.karakas.first { $0.role == role }?.id ?? "Nerazriješena uloga"
            return "\(role.rawValue) · \(name) · \(sign)"
        }
    }

    private func choice(_ origin: Jaimini.Origin) -> some View {
        Button {
            selection.origin = origin
        } label: {
            if selection.origin == origin {
                Label(title(origin), systemImage: "checkmark")
            } else {
                Text(title(origin))
            }
        }
    }

    private var originMenu: some View {
        DataCard {
            Text("Brojanje od").font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            Menu {
                Section("Kuće") {
                    ForEach(1...12, id: \.self) { n in choice(.house(n)) }
                }
                Section("Planeti") {
                    ForEach(chart.planets) { planet in choice(.planet(planet.id)) }
                }
                Section("Karake") {
                    ForEach(chart.karakas) { row in
                        if let role = row.role { choice(.karaka(role)) }
                    }
                }
            } label: {
                HStack {
                    Text(title(selection.origin)).font(.headline).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel(title(selection.origin))
            .accessibilityHint("Odaberite kuću, planet ili karaku")
            .accessibilityIdentifier("argala-origin")
            Text(selection.origin.reversed ? "Brojanje unatrag od čvora" : "Brojanje unaprijed")
                .font(.subheadline)
        }
    }

    @ViewBuilder private var argalas: some View {
        originMenu
        if let result = report {
            ForEach(result.pairs) { pair in
                ArgalaRow(pair: pair, karakas: chart.karakas, periods: periods) { detail = $0 }
            }
            .id(selection.origin)
            DataCard {
                Text("Viparīta argala · 3. položaj").font(.headline).accessibilityAddTraits(.isHeader)
                Text(result.viparita ? "Uvjet je ispunjen" : "Uvjet nije ispunjen").bold()
                let names = result.maleficsInThird.map(\.id)
                Text("Broj malefika \(names.count)" + (names.isEmpty ? "" : " · " + names.joined(separator: ", ")))
                Text("Potrebna su najmanje tri malefika. Ova provjera je odvojena od para 11/3.")
                Text("BPHS 3.11 · Sunce, Mars, Saturn, Rahu, Ketu, padajući Mjesec te Merkur u istom znaku s malefikom.")
                    .font(.subheadline).foregroundStyle(AppPalette.secondaryText)
            }
        } else {
            Text("Za ove argale potrebni su valjano polazište i položaji svih devet planeta.")
        }
    }

    private var method: some View {
        DataCard {
            DisclosureGroup("Kako je izračunato") {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Natalni D1 · Lahiri · srednji čvor · cijeli znakovi").bold()
                    if let ascendant = chart.ascendant { Text("Lagna · " + Astro.signs[ascendant]) }
                    ForEach(chart.planets) { p in
                        Text("\(p.id) · \(Astro.signs[p.sign]) · \(p.exactDegree)").monospacedDigit()
                    }
                    Divider()
                    if selection.page == .karakas {
                        Text("Stupanj u znaku je ostatak dužine pri dijeljenju s 30°. Sedam planeta bez čvorova poredano je silazno, bez zaokruživanja i korekcije za retrogradnost. Kod jednakosti dijele rang.")
                        Text("D9 prati isti planet po odsječcima od 3°20′. Pokretni i fiksni znakovi međusobno se aspektiraju osim susjednih, a dvojni aspektiraju ostala tri dvojna.")
                        Text("Rao · Jaiminisutras I.1.2–4 i 11–19 · BPHS 6, 8 i 32")
                    } else {
                        Text(title(selection.origin) + " · položaj 1")
                        Text("Za položaj n pomakni se n − 1 znakova od polazišta na obje strane para. Broji unatrag samo za odabranog Rahua ili Ketua. Svi planeti i čvorovi broje se jednom.")
                        Text("Glavne argale čine parovi 2/12, 4/10 i 11/3, a dodatnu 5/9. Četvrtine znaka počinju na 0°, 7°30′, 15° i 22°30′. Zapreka se provjerava samo za 1 → 4 i 2 → 3.")
                        Text("Brojnija ili dokazano jača argala prevladava. Kad se zapreka ne može jednoznačno pripisati, ishod ostaje neodređen.")
                        Text("BPHS 31.2–10 · R. Santhanam, sv. I, str. 312–314")
                    }
                    Text("Oznake Vimšottarija pokazuju podudarnost s razdobljem na odabrani datum. Ne utječu na snagu ni na ishod zapreke.")
                }
                .font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

private struct KarakaDetails: View {
    let chart: Jaimini
    let karaka: Jaimini.Karaka
    let periods: Jaimini.Periods?
    let showArgalas: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if karaka.role == nil { Text("Zajednički rang \(karaka.rank) · uloga nerazriješena") }
                    ForEach(karaka.roles, id: \.self) { role in
                        Text("\(role.rawValue) · \(role.name)").font(.headline)
                        Text(role.meaning)
                    }
                    let p = karaka.planet
                    Text("D1 · \(Astro.signs[p.sign]) · \(p.exactDegree)").monospacedDigit()
                    LabeledContent("Dispozitor D1", value: p.dispositor)
                    LabeledContent("Znak u D9", value: Astro.signs[p.navamsha])
                }
                Section("Aspekti znakova · rāśi dṛṣṭi") {
                    ForEach(Jaimini.aspectSigns(from: karaka.planet.sign), id: \.self) { sign in
                        let names = chart.occupants(of: sign).map(\.id)
                        LabeledContent(Astro.signs[sign], value: names.isEmpty ? "Prazno" : names.joined(separator: ", "))
                    }
                }
                Section("Vimšottari") {
                    if let levels = periods?.levels(for: karaka.id) {
                        Text(levels.isEmpty ? "Nema podudaranja na prve tri razine." : levels.map(\.rawValue).joined(separator: " · "))
                    } else { Text("Daše nisu dostupne.") }
                }
                Button("Prikaži argale", action: showArgalas)
                    .accessibilityIdentifier("show-argalas")
            }
            .navigationTitle(karaka.id)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Gotovo") { dismiss() } } }
        }
    }
}

private struct ArgalaRow: View {
    let pair: Jaimini.Pair
    let karakas: [Jaimini.Karaka]
    let periods: Jaimini.Periods?
    let open: (Jaimini.Karaka) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var expanded = false

    var body: some View {
        DataCard {
            Text(pair.supplementary ? "Dodatna argala" : "Glavna argala")
                .font(.subheadline.weight(.semibold)).foregroundStyle(AppPalette.secondaryText)
            let layout = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            layout {
                side(pair.argala, title: "Argala")
                side(pair.opposite, title: "Virodhargala")
            }
            Divider()
            Button {
                expanded.toggle()
            } label: {
                HStack {
                    Text(pair.outcome.rawValue).font(.headline).multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("\(pair.id). i \(pair.opposite.position). položaj · \(pair.outcome.rawValue)")
            .accessibilityHint(expanded ? "Sakrij detalje para" : "Prikaži detalje para")
            .accessibilityIdentifier("argala-pair-\(pair.id)")
            if expanded { details }
        }
    }

    private func side(_ side: Jaimini.Side, title: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.footnote).foregroundStyle(AppPalette.secondaryText)
            Text("\(side.position). \(Astro.signs[side.sign])").font(.headline)
            Text("Broj planeta \(side.planets.count)").font(.footnote).monospacedDigit()
            if side.planets.isEmpty { Text("Prazno").foregroundStyle(AppPalette.secondaryText) }
            ForEach(side.planets) { planet in
                if let role = karakas.first(where: { $0.id == planet.id }) {
                    Button { open(role) } label: {
                        PlanetLabel(planet: planet, periods: periods)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityHint("Otvori karaku · " + role.abbreviation)
                } else {
                    PlanetLabel(planet: planet, periods: periods)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach([pair.argala, pair.opposite], id: \.position) { side in
                Text("\(side.position). \(Astro.signs[side.sign])").bold()
                if side.planets.isEmpty { Text("Prazno") }
                ForEach(side.planets) { planet in
                    Text("\(planet.id) · \(planet.exactDegree) · \(planet.quarter). četvrtina").monospacedDigit()
                }
            }
            Divider()
            Text("Brojnost · \(pair.argala.planets.count) prema \(pair.opposite.planets.count)").bold()
            Text("Različite zapreke koje zadovoljavaju uvjet četvrtina · \(pair.qualifyingCount)")
            if pair.members.isEmpty { Text("Na strani argale nema planeta.") }
            ForEach(pair.members) { member in
                Text(member.id + " · " + memberStatus(member)).bold()
                ForEach(member.matches) { match in
                    Text("\(member.id) → \(match.id) · \(member.planet.quarter) → \(match.quarter)")
                }
                Text(reason(member))
            }
            if pair.qualifyingCount > 0 {
                Text("Snaga · BPHS 31 daje prednost jačoj argali, ali ne propisuje mjerilo za usporedbu ovih planeta. Prednost po snazi nije potvrđena.")
            } else {
                Text("Snaga se ne uspoređuje jer nema odgovarajućeg para četvrtina.")
            }
        }
        .font(.subheadline)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func memberStatus(_ member: Jaimini.Member) -> String {
        switch member.outcome {
        case .clear, .prevails: return "Djelotvorna argala"
        default: return member.outcome.rawValue
        }
    }

    private func reason(_ member: Jaimini.Member) -> String {
        switch member.outcome {
        case .clear:
            return pair.opposite.planets.isEmpty ? "Suprotni znak je prazan."
                : "Nema podudaranja 1 → 4 ili 2 → 3."
        case .prevails: return "Na strani argale više je planeta nego na suprotnoj strani."
        case .obstructed: return "Jednoznačan par četvrtina prema BPHS 31.10, bez prednosti po brojnosti."
        case .uncertain: return "Više je mogućih povezivanja. Izvor ne određuje raspodjelu zapreka među tim planetima."
        default: return member.outcome.rawValue
        }
    }
}
