import Foundation

public enum SahamaAnalysisFrame: String, Sendable {
    case natal, annual, monthly, annualInMonthly
}

public struct SahamaMonthlyActivation: Sendable, Identifiable {
    public let monthNumber: Int
    public let date: Date
    public let monthlyLongitude: Double
    public let annualLongitude: Double
    public let annualLord: String
    public let monthlyLord: String
    public let annualLordHouse: Int
    public let monthlyLordHouse: Int
    public let annualLordLongitude: Double
    public let monthlyLordLongitude: Double
    public let annualPointAspects: [SahamaPlanetAspect]
    public var id: Int { monthNumber }
    public init(monthNumber: Int, date: Date, monthlyLongitude: Double, annualLongitude: Double,
                annualLord: String, monthlyLord: String, annualLordHouse: Int, monthlyLordHouse: Int,
                annualLordLongitude: Double, monthlyLordLongitude: Double,
                annualPointAspects: [SahamaPlanetAspect]) {
        self.monthNumber = monthNumber; self.date = date
        self.monthlyLongitude = monthlyLongitude; self.annualLongitude = annualLongitude
        self.annualLord = annualLord; self.monthlyLord = monthlyLord
        self.annualLordHouse = annualLordHouse; self.monthlyLordHouse = monthlyLordHouse
        self.annualLordLongitude = annualLordLongitude; self.monthlyLordLongitude = monthlyLordLongitude
        self.annualPointAspects = annualPointAspects
    }
}

public struct SahamaAnalysisResult: Sendable, Identifiable {
    public let calculation: SahamaCalculation
    public let house: Int?
    public let nakshatra: String?
    public let pada: Int?
    public let lord: String?
    public let lordHouse: Int?
    public let natalLongitude: Double?
    public let aspects: [SahamaPlanetAspect]
    public let strength: SahamaStrengthAssessment?
    public let natalStrength: SahamaStrengthAssessment?
    public let manifestation: SahamaManifestationAssessment?
    public let yogas: [SahamaYogaAssessment]
    public let timing: [SahamaTimingResult]
    public let periods: [DashaPeriod]
    public let transitTargets: [SahamaTransitTarget]
    public let analysisError: String?
    public var id: String { calculation.id }
    /// Applying criteria to the app's one documented reading is reproducible
    /// even when that reading is not the only philologically possible one.
    /// Such conditional results do not enter the strict classical subset.
    public var strictManifestation: SahamaManifestationAssessment? {
        calculation.permitsStrictAssessment ? manifestation : nil
    }
    public var mainActivationDate: Date? {
        timing.first { $0.method == .yadavaSignIngress }?.date
            ?? timing.first { $0.method == .kisimaSolarDays }?.date
    }
}

public struct SahamaAnalysisReport: Sendable {
    public let rows: [SahamaAnalysisResult]
    public let method: SahamaMethod
    public let context: SahamaChartContext
    public let natalContext: SahamaChartContext?
    public let frame: SahamaAnalysisFrame
    public let periodStart: Date
    public let periodEnd: Date?
    /// Annual longitudes and annual rulers assessed against this month's own
    /// planets, separate from freshly calculated monthly lots.
    public let annualInMonthly: [SahamaAnalysisResult]
    public var monthlyActivations: [String: [SahamaMonthlyActivation]] = [:]
    public var fixedAnnualRows: [SahamaAnalysisResult] { annualInMonthly }
}

/// A single on-device pipeline. Formula, aspect and rule provenance travels
/// with each row; transits never alter any natal/annual rule or strength.
public enum SahamaAnalysisEngine {
    public static func analyze(
        context: SahamaChartContext, natalContext: SahamaChartContext? = nil,
        frame: SahamaAnalysisFrame = .annual, periodEnd: Date? = nil,
        periods: [DashaPeriod] = [], annualReport: SahamaAnalysisReport? = nil,
        includeDerived: Bool = true, calculateTiming: Bool = true,
        timeConvention: EphemerisTimeConvention = .parasharaLight2000
    ) throws -> SahamaAnalysisReport {
        // Validate once before the per-row calculation. Missing chart inputs
        // are errors, never silently reinterpreted as a weak Sahama.
        _ = try PlanetaryStrength.calculate(chart: context.chart, isDaytime: context.isDay)
        let calculations = SahamaCalculator.calculate(context: context, method: .balabhadra,
                                                      includeDerived: includeDerived)
        let natalCalculations = natalContext.map {
            SahamaCalculator.calculate(context: $0, method: .balabhadra, includeDerived: includeDerived)
        } ?? []
        let natalLongitudes = Dictionary(uniqueKeysWithValues: natalCalculations.compactMap { row in
            row.longitude.map { (row.id, $0) }
        })
        let rows = try makeRows(calculations, context: context, natalContext: natalContext,
                                natalLongitudes: natalLongitudes, periods: periods,
                                calculateTiming: calculateTiming && frame == .annual,
                                timeConvention: timeConvention, frame: frame, annualReport: annualReport)
        let fixed = try makeRows(annualReport?.rows.map(\.calculation) ?? [], context: context,
                                 natalContext: natalContext, natalLongitudes: natalLongitudes,
                                 periods: [], calculateTiming: false, timeConvention: timeConvention,
                                 frame: .annualInMonthly, annualReport: annualReport)
        return SahamaAnalysisReport(rows: rows, method: .balabhadra, context: context,
                                    natalContext: natalContext, frame: frame,
                                    periodStart: context.date, periodEnd: periodEnd,
                                    annualInMonthly: fixed)
    }

    private static func makeRows(
        _ calculations: [SahamaCalculation], context: SahamaChartContext,
        natalContext: SahamaChartContext?, natalLongitudes: [String: Double],
        periods: [DashaPeriod], calculateTiming: Bool,
        timeConvention: EphemerisTimeConvention, frame: SahamaAnalysisFrame,
        annualReport: SahamaAnalysisReport?
    ) throws -> [SahamaAnalysisResult] {
        var yogaCache: [String: [SahamaYogaAssessment]] = [:]
        let geometry = calculateTiming ? try SahamaTimingEngine.geometry(context: context, timeConvention: timeConvention) : nil
        var solarCache: [Date: Double] = [:]
        func solarLongitude(_ date: Date) throws -> Double {
            if let cached = solarCache[date] { return cached }
            let value = try Ephemeris.sunLongitude(julianDay: Ephemeris.julianDay(date: date), timeConvention: timeConvention)
            solarCache[date] = value
            return value
        }
        return try calculations.map { calculation in
            try Task.checkCancellation()
            guard let longitude = calculation.longitude else {
                return SahamaAnalysisResult(calculation: calculation, house: nil, nakshatra: nil,
                    pada: nil, lord: nil, lordHouse: nil, natalLongitude: natalLongitudes[calculation.id],
                    aspects: [], strength: nil, natalStrength: nil, manifestation: nil,
                    yogas: [], timing: [], periods: [], transitTargets: [],
                    analysisError: calculation.error)
            }
            let sign = Int(longitude / 30), lord = Astro.signLords[sign]
            let nak = try Nakshatra.at(longitude: longitude)
            let house = Astro.house(sign: sign, ascendantSign: context.chart.ascendantSign)
            let lordPoint = context.chart.positions[lord]!
            let aspects = try SahamaAspectEngine.analyze(positions: context.chart.positions,
                                                         targetLongitude: longitude, targetLord: lord)
            let strength = try SahamaStrengthEngine.evaluate(longitude: longitude, context: context)
            let natalStrength: SahamaStrengthAssessment?
            if let natalContext, let natalLongitude = natalLongitudes[calculation.id] {
                natalStrength = try SahamaStrengthEngine.evaluate(longitude: natalLongitude, context: natalContext)
            } else { natalStrength = nil }
            let assessment = try SahamaManifestationEngine.evaluate(
                sahamID: calculation.definition.baseSahamaID ?? calculation.id,
                longitude: longitude, context: context, natalContext: natalContext,
                natalLongitude: natalLongitudes[calculation.id])
            let yogaKey = "\(lord)/\(house)"
            let yogas: [SahamaYogaAssessment]
            if let cached = yogaCache[yogaKey] { yogas = cached }
            else {
                yogas = SahamaYogaEngine.evaluate(context: context, sahamaLord: lord,
                                                  relevantHouse: house, method: .balabhadra)
                yogaCache[yogaKey] = yogas
            }
            var timing: [SahamaTimingResult] = []
            var analysisError: String?
            if calculateTiming {
                do {
                    timing = try SahamaTimingEngine.calculate(sahamaID: calculation.id,
                        longitude: longitude, lordLongitude: lordPoint.longitude, context: context,
                        timeConvention: timeConvention, geometry: geometry, solarLongitudeAt: solarLongitude)
                } catch is CancellationError { throw CancellationError() }
                catch { analysisError = error.localizedDescription }
            }
            timing += SahamaTimingEngine.muddaPeriods(sahamaID: calculation.id, lord: lord, periods: periods)
            let annualFrame = frame == .annual || frame == .annualInMonthly
            let pointKind: SahamaTransitTargetKind = frame == .natal ? .natalSahama
                : (annualFrame ? .annualSahama : .monthlySahama)
            let lordKind: SahamaTransitTargetKind = frame == .natal ? .natalLord
                : (annualFrame ? .annualLord : .monthlyLord)
            var targets = [SahamaTransitTarget(id: calculation.id + ".point", kind: pointKind, longitude: longitude),
                           SahamaTransitTarget(id: calculation.id + ".lord", kind: lordKind, longitude: lordPoint.longitude)]
            if frame != .natal, let natalLongitude = natalLongitudes[calculation.id], let natalContext {
                targets.append(SahamaTransitTarget(id: calculation.id + ".natal", kind: .natalSahama, longitude: natalLongitude))
                let natalLord = Astro.signLords[Int(natalLongitude / 30)]
                if let point = natalContext.chart.positions[natalLord] {
                    targets.append(SahamaTransitTarget(id: calculation.id + ".natalLord", kind: .natalLord, longitude: point.longitude))
                }
            }
            if frame == .monthly, let annualRow = annualReport?.rows.first(where: { $0.id == calculation.id }) {
                for target in annualRow.transitTargets where target.kind == .annualSahama || target.kind == .annualLord {
                    targets.append(SahamaTransitTarget(id: target.id + ".annual", kind: target.kind, longitude: target.longitude))
                }
            }
            return SahamaAnalysisResult(calculation: calculation, house: house,
                nakshatra: nak.name, pada: nak.pada, lord: lord,
                lordHouse: Astro.house(sign: lordPoint.signIndex, ascendantSign: context.chart.ascendantSign),
                natalLongitude: natalLongitudes[calculation.id], aspects: aspects,
                strength: strength, natalStrength: natalStrength,
                manifestation: assessment, yogas: yogas, timing: timing,
                periods: periods.filter { $0.lord == lord }, transitTargets: targets, analysisError: analysisError)
        }
    }
}
