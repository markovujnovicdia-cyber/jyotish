import Foundation
import JyotishCore

let inputPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1]
    : FileManager.default.currentDirectoryPath + "/Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/PL9TajikaPublished.json"
let source = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: inputPath))) as! [String: Any]
let families = source["familyOrder"] as! [[String: String]]
let planetNames = source["sourcePlanetNames"] as! [String: String]
let sourceNames = Dictionary(uniqueKeysWithValues: planetNames.map { ($0.value, $0.key) })
let cases = source["cases"] as! [[String: Any]]
func canonicalPair(_ names: [String]) -> String {
    names.map { sourceNames[$0] ?? $0 }.sorted().joined(separator: "-")
}
func expectedPairs(_ raw: String) -> Set<String> {
    Set(raw.split(separator: ",").map { canonicalPair($0.split(separator: "-").map(String.init)) })
}
var rows: [[String: Any]] = []
var presenceMatches = 0, pairSetMatches = 0, errors = 0
var comparablePairFields = 0, comparablePairMatches = 0
var familyStatistics: [[String: Any]] = families.map {
    ["name": $0["name"]!, "sourceName": $0["sourceName"]!, "expectedPositive": 0,
     "actualPositive": 0, "presenceMismatchCount": 0, "pairSetMismatchCount": 0,
     "comparablePairCount": 0, "comparablePairMismatchCount": 0, "unlistedActivePairCount": 0]
}
func increment(_ index: Int, _ key: String) {
    familyStatistics[index][key] = (familyStatistics[index][key] as! Int) + 1
}
for item in cases {
    let id = item["id"] as! String, clock = item["sourceClock"] as! String
    let inputs = item["planets"] as! [[String: Any]]
    let positions = Dictionary(uniqueKeysWithValues: inputs.map { input -> (String, PlanetPosition) in
        let name = input["name"] as! String
        return (name, PlanetPosition(name: name, longitude: input["longitude"] as! Double,
                                     speed: input["speed"] as! Double))
    })
    let presence = item["reportedPresence"] as! [Bool]
    let rawPairs = item["reportedPairStrings"] as! [String]
    do {
        let groups = try ParasharaLightTajika.evaluate(positions: positions,
            ascendantSign: Int((item["ascendantLongitude"] as! Double) / 30))
        var familyRows: [[String: Any]] = []
        for (index, family) in families.enumerated() {
            let name = family["name"]!
            let group = groups.first { $0.name == name }
            let actualPresence = !(group?.formations.isEmpty ?? true)
            let actual = Set((group?.formations ?? []).filter { !$0.pair.isEmpty }
                .map { canonicalPair($0.pair) })
            let expected = expectedPairs(rawPairs[index])
            let statusAgrees = group != nil && actualPresence == presence[index]
            let pairsAgree = actual == expected
            let pairComparisonApplicable = !rawPairs[index].isEmpty || !presence[index]
            if pairComparisonApplicable {
                comparablePairFields += 1
                increment(index, "comparablePairCount")
                if pairsAgree { comparablePairMatches += 1 }
                else { increment(index, "comparablePairMismatchCount") }
            } else { increment(index, "unlistedActivePairCount") }
            if statusAgrees { presenceMatches += 1 } else { increment(index, "presenceMismatchCount") }
            if pairsAgree { pairSetMatches += 1 } else { increment(index, "pairSetMismatchCount") }
            if presence[index] { increment(index, "expectedPositive") }
            if actualPresence { increment(index, "actualPositive") }
            familyRows.append([
                "name": name, "sourceName": family["sourceName"]!,
                "expectedPresence": presence[index], "actualPresence": actualPresence,
                "reportedPairString": rawPairs[index],
                "expectedPairs": expected.sorted(), "actualPairs": actual.sorted(),
                "missingPairs": expected.subtracting(actual).sorted(),
                "extraPairs": actual.subtracting(expected).sorted(),
                "presenceAgrees": statusAgrees, "pairSetAgrees": pairsAgree,
                "rawPairSetAgrees": pairsAgree, "pairComparisonApplicable": pairComparisonApplicable,
                "pairComparisonAgrees": pairComparisonApplicable ? pairsAgree as Any : NSNull(),
                "formations": (group?.formations ?? []).map {
                    ["pair": $0.pair, "helpers": $0.helpers, "participants": $0.participants]
                }
            ])
        }
        rows.append([
            "id": id, "sourceClock": clock, "sourcePath": item["sourcePath"]!,
            "sourceSha256": item["sourceSha256"]!, "returnedGroupCount": groups.count,
            "presenceMismatchCount": familyRows.filter { !($0["presenceAgrees"] as! Bool) }.count,
            "pairSetMismatchCount": familyRows.filter { !($0["pairSetAgrees"] as! Bool) }.count,
            "secondaryBenchKnownPending": item["secondaryBenchKnownPending"]!,
            "families": familyRows
        ])
    } catch {
        errors += 1
        rows.append(["id": id, "sourceClock": clock, "error": String(describing: error)])
    }
}
let result: [String: Any] = [
    "source": source["source"]!, "inputPath": inputPath,
    "scope": "All sixteen presence flags are compared. Raw pair-set equality is retained; fields with TRUE and an empty printed pair string are separately labelled unlisted, not forbidden context identities. Comparable pair fields are those with a nonempty printed list or expected FALSE. No source observations are altered. Secondary TEMPO observations are distinct from the user's original Tajika PDF.",
    "caseCount": cases.count, "evaluationErrorCount": errors,
    "presenceFieldCount": (cases.count - errors) * 16, "presenceMatches": presenceMatches,
    "pairSetFieldCount": (cases.count - errors) * 16, "pairSetMatches": pairSetMatches,
    "rawPairSetEqualityCount": pairSetMatches,
    "comparablePairFieldCount": comparablePairFields, "comparablePairMatches": comparablePairMatches,
    "unlistedActivePairFieldCount": (cases.count - errors) * 16 - comparablePairFields,
    "familyStatistics": familyStatistics, "cases": rows
]
print(String(data: try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys]), encoding: .utf8)!)
