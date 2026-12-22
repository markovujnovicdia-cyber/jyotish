"""Reject successful builds that did not actually execute the expected test bundles."""
from pathlib import Path
import json
import subprocess
import sys


def count_passed(nodes, counts, bundle=None):
    for node in nodes:
        name = node.get('name', '').removesuffix('.xctest')
        current = name if name in counts else bundle
        if current and node.get('nodeType') == 'Test Case' and node.get('result') == 'Passed':
            counts[current] += 1
        count_passed(node.get('children', []), counts, current)


if __name__ == '__main__':
    path = Path(sys.argv[1])
    counts = dict.fromkeys(sys.argv[2:], 0)
    report = json.loads(subprocess.check_output([
        'xcrun', 'xcresulttool', 'get', 'test-results', 'tests', '--path', str(path)
    ]))
    count_passed(report['testNodes'], counts)
    for bundle, count in counts.items():
        print(f'{bundle}: {count} passed')
        if not count:
            raise SystemExit(f'::error::Missing executed tests from {bundle} in {path.name}')
