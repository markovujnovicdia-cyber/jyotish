#!/usr/bin/env python3
"""Export printed annual PL9 observations, independently of calculation code.

The pinned third-party repository claims TEMPO PDF transcriptions. This script
copies numerical facts and provenance; it does not evaluate any yoga predicate.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("clone", type=Path, help="Local checkout of the pinned Ganaka repository")
parser.add_argument("--selected12", action="store_true", help="Export the balanced twelve-report checked-in subset")
args = parser.parse_args()
root = args.clone.resolve()
commit = '08589fa0c0b2b75bb4c99303016f1c651f610035'
actual_commit = subprocess.run(["git", "-C", str(root), "rev-parse", "HEAD"],
                               check=True, text=True, capture_output=True).stdout.strip()
if actual_commit != commit:
    parser.error(f"Expected pinned commit {commit}, found {actual_commit}")
signs = ['Ari', 'Tau', 'Gem', 'Can', 'Leo', 'Vir', 'Lib', 'Sco', 'Sag', 'Cap', 'Aqu', 'Pis']
planet_names = {'sun': 'Sunce', 'moon': 'Mjesec', 'mars': 'Mars', 'mercury': 'Merkur',
                'jupiter': 'Jupiter', 'venus': 'Venera', 'saturn': 'Saturn'}
families = [
    ('Ishkavala', 'Iqabala'), ('Induvara', 'Induvara'), ('Ithasala', 'Ithasala'),
    ('Isarapha', 'Esharpha'), ('Nakta', 'Nakata'), ('Yamaya', 'Yamaya'),
    ('Manau', 'Manua'), ('Kambula', 'Kamboola'), ('Gairi-Kambula', 'Gairi-Kamboola'),
    ('Khallasara', 'Khallsara'), ('Radda', 'Rudda'), ('Duparikutha', 'Duphali-Kutta'),
    ('Duttota', 'Dutthotta-Daivira'), ('Tambira', 'Tambira'), ('Kutta', 'Kutta'), ('Durupha', 'Durupha')
]
selected = [
    ('2000', 'ref-0129'), ('2000', 'ref-0006'), ('2000', 'ref-0010'),
    ('2000', 'ref-0143'), ('2000', 'ref-0038'), ('2000', 'ref-0377'),
    ('2030', 'ref-0095'), ('2030', 'ref-0264'), ('2030', 'ref-0076'),
    ('2030', 'ref-0003'), ('2030', 'ref-0067'), ('2030', 'ref-0109')
]
pending_path = 'packages/oracle/src/varshaphalaTables.ts'
pending_text = (root / pending_path).read_text()
pending = {}
for identity, clock, fields in re.findall(r"'(ref-\d{4}) (2000|2030)': \[([^\]]*)\]", pending_text):
    pending[(clock, identity)] = [field for field in re.findall(r"'([^']*)'", fields)
                                  if field.startswith('yoga ')]
natal_path = 'packages/oracle/refset-tempo.json'
natal = {r['id']: r for r in json.loads((root / natal_path).read_text())}

def dms(value):
    negative = value.startswith('-')
    degree, minute, second = map(int, value.lstrip('+-').split(':'))
    absolute = degree + minute / 60 + second / 3600
    return -absolute if negative else absolute

def extract(clock, identity):
    source_path = f'packages/oracle/fixtures-varshaphala/{clock}/{identity}.json'
    content = (root / source_path).read_bytes()
    source = json.loads(content)
    tables = source['pl9']
    shown = tables['vsplanet']
    yogas = tables['vsyoga']
    completed = int(tables['vsyear']['passed'])
    assert 0 <= completed <= 120
    expected_keys = {f'{n}.{part}' for n in range(1, 17) for part in ('present', 'planets')}
    assert set(yogas) == expected_keys
    asc = signs.index(shown['lagna.sign']) * 30 + dms(shown['lagna.degree'])
    planets = []
    for source_name, name in planet_names.items():
        longitude = signs.index(shown[f'{source_name}.sign']) * 30 + dms(shown[f'{source_name}.degree'])
        planets.append({
            'name': name, 'longitude': longitude, 'speed': dms(shown[f'{source_name}.speed']),
            'printedLongitude': shown[f'{source_name}.sign'] + ' ' + shown[f'{source_name}.degree'],
            'printedSpeed': shown[f'{source_name}.speed'],
            'printedRC': shown.get(f'{source_name}.rc', ''),
            'printedDignity': shown[f'{source_name}.status']
        })
    return {
        'id': identity, 'sourceClock': clock,
        'sourcePath': source_path, 'sourceSha256': hashlib.sha256(content).hexdigest(),
        'provenance': source['provenance'],
        'printedAnnualDate': tables['vsyear']['date'], 'printedAnnualTime': tables['vsyear']['time'],
        'reportedCompletedYears': completed,
        'latitude': natal[identity]['latitude'], 'longitudeEast': natal[identity]['longitudeEast'],
        'ascendantLongitude': asc,
        'printedAscendant': shown['lagna.sign'] + ' ' + shown['lagna.degree'],
        'planets': planets,
        'panchavargiya': {name: {component: float(tables['vspancha'][f'{source_name}.{component}'])
                                for component in ('graha', 'uchcha', 'hudda', 'drekkana', 'navamsha', 'total')}
                          for source_name, name in planet_names.items()},
        'reportedPresence': [yogas[f'{n}.present'] == '1' for n in range(1, 17)],
        'reportedPairStrings': [yogas[f'{n}.planets'] for n in range(1, 17)],
        'secondaryBenchKnownPending': pending.get((clock, identity), [])
    }

cases = [extract(clock, identity) for clock, identity in selected]
assert len(cases) == 12 and len({r['id'] for r in cases}) == 12
assert sum(r['latitude'] >= 0 for r in cases) == 6
assert max(abs(r['latitude']) for r in cases) <= 65
coverage = [sum(r['reportedPresence'][i] for r in cases) for i in range(16)]
all_cases = []
for clock in ('2000', '2030'):
    for path in sorted((root / 'packages/oracle/fixtures-varshaphala' / clock).glob('*.json')):
        age = int(json.loads(path.read_text())['pl9']['vsyear']['passed'])
        if 0 <= age <= 120:
            all_cases.append(extract(clock, path.stem))
assert len(all_cases) == 161

source_description = {
    'repository': 'https://github.com/rhuan28/ganaka', 'commit': commit,
    'kind': 'Secondary claimed PL9 annual TEMPO PDF transcriptions; original PDFs/extractor are not available in this checkout',
    'natalMetadataPath': natal_path,
    'natalMetadataSha256': hashlib.sha256((root / natal_path).read_bytes()).hexdigest(),
    'presenceSemantics': 'All sixteen source presence flags and all sixteen pair strings are explicit; empty pairs do not imply absence',
    'scope': 'Annual printed-input observations only; the monthly tables contain no yoga oracles',
    'limits': [
        'The independent user ta.pdf remains the primary source and reports Nakata present, unlike this source corpus.',
        'The source bench documents unresolved Tambira/Manua/Kamboola observations and skips Kutta comparison; raw expected facts are preserved here.',
        'Seven families have no positive examples in the supported default corpus. This selection does not establish positive behavior for all sixteen.',
        'Age-zero printed charts remain useful direct-input observations; no annual-year-selection or astronomy accuracy claim is made.'
    ]
}
fixture = {
    'schemaVersion': 1, 'source': source_description,
    'familyOrder': [{'name': internal, 'sourceName': source} for internal, source in families],
    'sourcePlanetNames': planet_names,
    'selection': {'reportCount': 12, 'maximumReportedAge': 120,
                  'positiveCountsInFamilyOrder': coverage,
                  'selectedBeforeImplementationComparison': True},
    'cases': cases
}
if not args.selected12:
    fixture['source']['knownPendingProvenance'] = (
        'All yoga entries from KNOWN_VARSHAPHALA_PENDING in packages/oracle/src/varshaphalaTables.ts; '
        'source also skips Kutta comparisons globally.'
    )
    fixture['selection'] = {'reportCount': len(all_cases), 'maximumReportedAge': 120}
    fixture['cases'] = all_cases
json.dump(fixture, sys.stdout, ensure_ascii=False, indent=2)
sys.stdout.write('\n')
