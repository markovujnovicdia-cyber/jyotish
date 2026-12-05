#!/usr/bin/env python3
"""Export formation results from this repository's original natal yoga engine.

This is a reproducible migration reference, not a Parashara's Light export or
an independent validation of classical source interpretations. Strength scores
and interpretations are deliberately excluded: native UI needs active names.
Run with the repository Python environment: .venv/bin/python research/NatalYoga/export_reference.py
"""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
import random
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "OriginalPython"))

from core.constants import RASHI
from core.ephemeris import PlanetPosition
from core.special_points import compute_arudha_lagna_sign_index
from core.yoga_engine.context import CLASSICAL_SEVEN, ChartContext
from core.yoga_engine.registry import YOGA_REGISTRY, run_all_yogas

SEED = 20261205
OUTPUT = ROOT / "Packages/JyotishCore/Tests/JyotishCoreTests/Fixtures/NatalYogaPythonReference.json"


def canonical_results(chart: ChartContext) -> list[dict]:
    keys = {
        (result.id, tuple(sorted(set(result.planets))), result.reference)
        for result in run_all_yogas(chart)
        if result.present and result.status != "poništena"
    }
    return [dict(familyID=family, planets=list(planets), reference=reference)
            for family, planets, reference in sorted(keys)]


def main() -> None:
    rng = random.Random(SEED)
    cases = []

    def add(identifier: str, ascendant: float, longitudes: list[float],
            retrogrades: list[bool] | None = None) -> None:
        if retrogrades is None:
            retrogrades = [False] * 7
        points = {name: PlanetPosition(name, longitude, int(longitude // 30),
                                      RASHI[int(longitude // 30)], longitude % 30,
                                      retrogrades[index])
                  for index, (name, longitude) in enumerate(zip(CLASSICAL_SEVEN, longitudes))}
        # Nodes remain antipodal and are explicitly absent from Nabhasa occupancy.
        rahu = rng.uniform(0, 360)
        for name, longitude in [("Rahu", rahu), ("Ketu", (rahu + 180) % 360)]:
            points[name] = PlanetPosition(name, longitude, int(longitude // 30),
                                         RASHI[int(longitude // 30)], longitude % 30, True)
        ascendant_sign = int(ascendant // 30)
        al = compute_arudha_lagna_sign_index(ascendant_sign,
                                           {name: p.sign_index for name, p in points.items()})
        chart = ChartContext(ascendant, ascendant_sign, points, {"AL_sign_index": al})
        cases.append(dict(id=identifier, ascendantLongitude=ascendant,
                          positions=[dict(name=p.name, longitude=p.longitude,
                                          speed=-1.0 if p.is_retrograde else 1.0)
                                     for p in points.values()],
                          active=canonical_results(chart)))

    for index in range(250):
        add(f"random-{index:03d}", rng.uniform(0, 360),
            [rng.uniform(0, 360) for _ in CLASSICAL_SEVEN],
            [False, False] + [rng.choice([False, True]) for _ in range(5)])

    # House patterns target uncommon Nabhasa formations and their zodiac wrap.
    patterns = {
        "gada": [10, 1, 10, 1, 10, 1, 10],
        "sakata": [1, 7, 1, 7, 1, 7, 1],
        "vihaga": [4, 10, 4, 10, 4, 10, 4],
        "sringataka": [1, 5, 9, 1, 5, 9, 1],
        "hala": [2, 6, 10, 2, 6, 10, 2],
        "vapi": [2, 5, 8, 11, 2, 5, 8],
        "yupa": [1, 2, 3, 4, 1, 2, 3],
        "sara": [4, 5, 6, 7, 4, 5, 6],
        "sakti": [7, 8, 9, 10, 7, 8, 9],
        "danda": [10, 11, 12, 1, 10, 11, 12],
        "nauka": [1, 2, 3, 4, 5, 6, 7],
        "kuta": [4, 5, 6, 7, 8, 9, 10],
        "chatra": [7, 8, 9, 10, 11, 12, 1],
        "chapa": [10, 11, 12, 1, 2, 3, 4],
        "ardhachandra": [2, 3, 4, 5, 6, 7, 8],
        "chakra": [1, 3, 5, 7, 9, 11, 1],
        "samudra": [2, 4, 6, 8, 10, 12, 2],
        "vajra": [4, 1, 4, 7, 1, 7, 10],
        "yava": [1, 4, 7, 4, 10, 10, 7],
        "mala": [3, 10, 3, 7, 1, 4, 3],
        "kemadruma": [3, 1, 5, 6, 8, 9, 11],
        "rajju": [1, 4, 7, 10, 1, 4, 7],
        "musala": [2, 5, 8, 11, 2, 5, 8],
        "nala": [3, 6, 9, 12, 3, 6, 9],
        "gola": [1, 1, 1, 1, 1, 1, 1],
    }
    for pattern_name, houses in patterns.items():
        for ascendant_sign in range(12):
            add(f"{pattern_name}-asc-{ascendant_sign:02d}", ascendant_sign * 30 + 13.25,
                [((ascendant_sign + house - 1) % 12) * 30 + 5.25 + index * 2.71
                 for index, house in enumerate(houses)])

    # Dignity boundaries are inclusive in the original shared context. Avoid
    # accidental equal AK degrees while exercising moolatrikona and debility.
    for ascendant_sign in range(12):
        add(f"dignity-a-asc-{ascendant_sign:02d}", ascendant_sign * 30 + 5,
            [140, 50, 12, 170, 250, 195, 320])
        add(f"dignity-b-asc-{ascendant_sign:02d}", ascendant_sign * 30 + 5,
            [195, 225, 118, 345, 275, 177, 22])

    sources = sorted((ROOT / "OriginalPython/core/yoga_engine").rglob("*.py"))
    sources += [ROOT / f"OriginalPython/core/{name}.py"
                for name in ["aspects", "chara_karaka", "planet_strength", "special_points", "varga", "combustion"]]
    coverage = {family: sum(any(r["familyID"] == family for r in c["active"]) for c in cases)
                for family in sorted(YOGA_REGISTRY)}
    fixture = dict(reference="OriginalPython/core/yoga_engine in this repository; formation only",
                   vendorReference=False, seed=SEED,
                   natureModes=dict(moon="always_benefic", mercury="always_benefic"),
                   sourceSHA256={str(path.relative_to(ROOT)): hashlib.sha256(path.read_bytes()).hexdigest()
                                 for path in sources},
                   registeredFamilyIDs=sorted(YOGA_REGISTRY), positiveCaseCountByFamily=coverage,
                   cases=cases)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"Exported {len(cases)} cases, {len(YOGA_REGISTRY)} families to {OUTPUT}")
    print("No positive fixture:", ", ".join(k for k, count in coverage.items() if not count))


if __name__ == "__main__":
    main()
