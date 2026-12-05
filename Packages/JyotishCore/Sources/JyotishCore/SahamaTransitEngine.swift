import Foundation

public enum SahamaTransitTargetKind: String, Codable, CaseIterable, Sendable {
    case natalSahama, annualSahama, monthlySahama, natalLord, annualLord, monthlyLord
    public var label: String {
        switch self {
        case .natalSahama: return "Natalna sahama"
        case .annualSahama: return "Godišnja sahama"
        case .monthlySahama: return "Mjesečna sahama"
        case .natalLord: return "Natalni vladar"
        case .annualLord: return "Godišnji vladar"
        case .monthlyLord: return "Mjesečni vladar"
        }
    }
}

public struct SahamaTransitTarget: Codable, Equatable, Sendable, Identifiable {
    public let id: String
    public let kind: SahamaTransitTargetKind
    public let longitude: Double
    public init(id: String, kind: SahamaTransitTargetKind, longitude: Double) {
        self.id = id; self.kind = kind; self.longitude = Astro.normalize(longitude)
    }
}

public enum SahamaTransitDirection: String, Codable, Sendable {
    case direct, retrograde, stationary
    public var label: String {
        switch self {
        case .direct: return "Direktno"
        case .retrograde: return "Retrogradno"
        case .stationary: return "Stacionarno"
        }
    }
}

public struct SahamaTransitEvent: Codable, Sendable, Identifiable {
    public let id: String
    public let target: SahamaTransitTarget
    public let planet: String
    public let date: Date
    /// Canonical aspect magnitude; 60 and 300 are both sextiles.
    public let angle: Int
    /// Full directed branch, preserving dexter/sinister geometry.
    public let directedAngle: Int
    public let longitude: Double
    public let speed: Double
    public let direction: SahamaTransitDirection
    public let deviation: Double
    public let nakshatra: NakshatraInfo
    public let source: SahamaSourceReference
}

public enum SahamaTransitError: Error, LocalizedError, Equatable {
    case invalidInput
    case missingPlanet(String)
    case tooRapidMotion
    public var errorDescription: String? {
        switch self {
        case .invalidInput: return "Nevaljani podaci pretrage tranzita sahame."
        case .missingPlanet(let name): return "Nedostaje efemeridski položaj: \(name)."
        case .tooRapidMotion: return "Korak pretrage prevelik je za zadano gibanje."
        }
    }
}

/// Supplementary geometric transits are deliberately separate from classical
/// manifestation rules and never contribute to a Sahama strength score.
public enum SahamaTransitEngine {
    public static let source = SahamaSourceReference(id: "supplementary-sahama-transits",
        work: "Swiss Ephemeris", author: "Astrodienst / geometrijski izračun",
        chapter: "Dopunski tranziti", note: "Egzaktni aspekti fiksne točke; bez utjecaja na klasičnu procjenu.")
    private static let branches = [0, 60, 90, 120, 180, 240, 270, 300]
    private static let moonWindow: TimeInterval = 24 * 3600

    /// Look beyond both display boundaries so a corroborating planet just
    /// outside the selected month/year still qualifies the lunar transit.
    public static func displayEvents(targets: [SahamaTransitTarget], interval: DateInterval,
                                      includeNodes: Bool = false,
                                      timeConvention: EphemerisTimeConvention = .currentSwiss,
                                      nodeConvention: LunarNodeConvention = .swissSidereal) throws -> [SahamaTransitEvent] {
        try displayEvents(interval: interval) { searchInterval in
            try events(targets: targets, interval: searchInterval, includeNodes: includeNodes,
                       timeConvention: timeConvention, nodeConvention: nodeConvention)
        }
    }

    static func displayEvents(interval: DateInterval,
                              search: (DateInterval) throws -> [SahamaTransitEvent]) throws -> [SahamaTransitEvent] {
        guard interval.start.timeIntervalSince1970.isFinite, interval.end.timeIntervalSince1970.isFinite,
              interval.duration > 0, interval.duration <= 400 * 86400 else { throw SahamaTransitError.invalidInput }
        var all = try search(interval)
        let dataStart = Ephemeris.date(julianDay: Ephemeris.supportedJulianDays.lowerBound)
        let dataEnd = Ephemeris.date(julianDay: Ephemeris.supportedJulianDays.upperBound).addingTimeInterval(-1)
        let before = max(dataStart, interval.start.addingTimeInterval(-moonWindow))
        if before < interval.start {
            all = try search(DateInterval(start: before, end: interval.start)) + all
        }
        let after = min(dataEnd, interval.end.addingTimeInterval(moonWindow))
        if after > interval.end {
            all += try search(DateInterval(start: interval.end, end: after))
        }
        return displayEvents(all, within: interval)
    }

    /// Presentation rule for one Sahama's selected transit targets. Lunar
    /// events need another transiting body within 24 elapsed hours either
    /// side. Other lunar events cannot corroborate one another. Keep the
    /// original event order and leave all astronomical results unchanged.
    public static func displayEvents(_ events: [SahamaTransitEvent],
                                      within interval: DateInterval? = nil) -> [SahamaTransitEvent] {
        let otherDates = events.filter { $0.planet != "Mjesec" }.map(\.date).sorted()
        return events.filter { event in
            if let interval, event.date < interval.start || event.date >= interval.end { return false }
            guard event.planet == "Mjesec" else { return true }
            let earliest = event.date.addingTimeInterval(-moonWindow)
            var low = 0, high = otherDates.count
            while low < high {
                let middle = low + (high - low) / 2
                if otherDates[middle] < earliest { low = middle + 1 }
                else { high = middle }
            }
            return low < otherDates.count && otherDates[low].timeIntervalSince(event.date) <= moonWindow
        }
    }

    /// A user-selected Sahama can provide six independent fixed targets.
    /// Every returned UTC instant can be formatted in the chart's civil zone.
    public static func events(targets: [SahamaTransitTarget], interval: DateInterval,
                              includeNodes: Bool = false,
                              timeConvention: EphemerisTimeConvention = .currentSwiss,
                              nodeConvention: LunarNodeConvention = .swissSidereal) throws -> [SahamaTransitEvent] {
        var cache: [Date: [String: PlanetPosition]] = [:]
        return try events(targets: targets, planets: includeNodes ? Astro.planetOrder : Array(Astro.planetOrder.prefix(7)),
            interval: interval, positionAt: { name, date in
                if cache[date] == nil {
                    cache[date] = try Ephemeris.positions(julianDay: Ephemeris.julianDay(date: date),
                        nodeConvention: nodeConvention, timeConvention: timeConvention)
                }
                guard let point = cache[date]?[name] else { throw SahamaTransitError.missingPlanet(name) }
                return point
            })
    }

    /// The injected ephemeris makes retrograde/repeated roots independently
    /// testable. Six-hour sampling discovers stationary points from signed
    /// speed; each such point divides the bracket into monotonic pieces.
    public static func events(targets: [SahamaTransitTarget], planets: [String], interval: DateInterval,
                              stepDays: Double = 0.25,
                              positionAt: (String, Date) throws -> PlanetPosition) throws -> [SahamaTransitEvent] {
        guard interval.start.timeIntervalSince1970.isFinite, interval.end.timeIntervalSince1970.isFinite,
              interval.duration > 0, interval.duration <= 400 * 86400,
              stepDays.isFinite, stepDays > 0, stepDays <= 1,
              Set(targets.map(\.id)).count == targets.count,
              Set(planets).count == planets.count,
              targets.allSatisfy({ $0.longitude.isFinite }),
              planets.allSatisfy({ Astro.planetOrder.contains($0) }) else { throw SahamaTransitError.invalidInput }
        if targets.isEmpty || planets.isEmpty { return [] }
        let step = stepDays * 86400
        let count = Int(ceil(interval.duration / step))
        guard count <= 100_000 else { throw SahamaTransitError.invalidInput }
        let sampleDates = (0...count).map { interval.start.addingTimeInterval(min(Double($0) * step, interval.duration)) }
        var output: [SahamaTransitEvent] = []
        for planet in planets {
            try Task.checkCancellation()
            var positionCache: [Date: PlanetPosition] = [:]
            func point(_ date: Date) throws -> PlanetPosition {
                if let value = positionCache[date] { return value }
                let value = try positionAt(planet, date)
                guard value.name == planet, value.longitude.isFinite, value.speed.isFinite else {
                    throw SahamaTransitError.invalidInput
                }
                positionCache[date] = value
                return value
            }
            var dates = sampleDates
            let samples = try sampleDates.map(point)
            for index in 0..<(sampleDates.count - 1) {
                if index % 128 == 0 { try Task.checkCancellation() }
                let first = samples[index], last = samples[index + 1]
                guard abs(Astro.signedDifference(last.longitude - first.longitude)) < 120 else {
                    throw SahamaTransitError.tooRapidMotion
                }
                if first.speed * last.speed < 0 {
                    let station = try bisect(low: sampleDates[index], high: sampleDates[index + 1],
                        lowValue: first.speed, valueAt: { try point($0).speed })
                    dates.append(station)
                }
            }
            dates = Array(Set(dates)).sorted()
            for target in targets {
                try Task.checkCancellation()
                for branch in branches {
                    let exactLongitude = Astro.normalize(target.longitude + Double(branch))
                    var roots: [Date] = []
                    func difference(_ date: Date) throws -> Double {
                        Astro.signedDifference(try point(date).longitude - exactLongitude)
                    }
                    for index in 0..<(dates.count - 1) {
                        let firstDate = dates[index], lastDate = dates[index + 1]
                        let first = try difference(firstDate), last = try difference(lastDate)
                        let firstPoint = try point(firstDate), lastPoint = try point(lastDate)
                        if abs(firstPoint.speed) < 1e-12, abs(lastPoint.speed) < 1e-12,
                           abs(Astro.signedDifference(lastPoint.longitude - firstPoint.longitude)) < 1e-12 {
                            // A permanently fixed point has no isolated transit
                            // date; do not emit one event for every grid sample.
                            continue
                        }
                        if abs(first) <= 1e-8 { roots.append(firstDate) }
                        if first * last < 0, abs(last - first) < 180 {
                            roots.append(try bisect(low: firstDate, high: lastDate, lowValue: first, valueAt: difference))
                        }
                        if index == dates.count - 2, abs(last) <= 1e-8 { roots.append(lastDate) }
                    }
                    var previous: Date?
                    for date in roots.sorted() where date >= interval.start && date < interval.end {
                        if let previous, abs(date.timeIntervalSince(previous)) < 1 { continue }
                        let position = try point(date)
                        let deviation = abs(Astro.signedDifference(position.longitude - exactLongitude))
                        guard deviation <= 1e-6 else { continue }
                        let direction: SahamaTransitDirection = abs(position.speed) < 1e-8 ? .stationary
                            : position.speed < 0 ? .retrograde : .direct
                        let canonical = min(branch, 360 - branch)
                        output.append(SahamaTransitEvent(
                            id: "\(target.id)/\(planet)/\(branch)/\(date.timeIntervalSince1970.rounded())",
                            target: target, planet: planet, date: date, angle: canonical, directedAngle: branch,
                            longitude: position.longitude, speed: position.speed, direction: direction,
                            deviation: deviation, nakshatra: try Nakshatra.at(longitude: position.longitude), source: source))
                        previous = date
                    }
                }
            }
        }
        return output.sorted {
            if $0.date != $1.date { return $0.date < $1.date }
            if $0.target.id != $1.target.id { return $0.target.id < $1.target.id }
            if $0.planet != $1.planet { return $0.planet < $1.planet }
            return $0.directedAngle < $1.directedAngle
        }
    }

    private static func bisect(low: Date, high: Date, lowValue: Double,
                               valueAt: (Date) throws -> Double) throws -> Date {
        var lower = low, upper = high
        var lowerValue = lowValue
        for _ in 0..<55 {
            let middle = lower.addingTimeInterval(upper.timeIntervalSince(lower) / 2)
            let value = try valueAt(middle)
            guard value.isFinite else { throw SahamaTransitError.invalidInput }
            if abs(value) < 1e-10 || upper.timeIntervalSince(lower) < 0.000001 { return middle }
            if (value < 0) == (lowerValue < 0) { lower = middle; lowerValue = value }
            else { upper = middle }
        }
        return lower.addingTimeInterval(upper.timeIntervalSince(lower) / 2)
    }
}
