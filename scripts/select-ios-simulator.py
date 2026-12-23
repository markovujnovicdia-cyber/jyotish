"""Choose an available iPhone supported by the active Xcode and Jyotish scheme."""
import json
import os
from pathlib import Path
import re
import sys


def select(devices, requested, destinations, compact=False):
    available = destinations.split('Ineligible destinations')[0]
    eligible = set(re.findall(r'platform:\s*iOS Simulator\s*,[^}\n]*?\bid:\s*([0-9A-Fa-f-]{36})', available))
    choices = []
    for runtime, entries in devices.items():
        match = re.search(r'\.iOS-(\d+)-(\d+)(?:-(\d+))?$', runtime)
        if not match or int(match.group(1)) < 17:
            continue
        version = tuple(int(part or 0) for part in match.groups())
        for device in entries:
            if not device.get('isAvailable') or not device['name'].startswith('iPhone'):
                continue
            udid = device['udid']
            if udid in eligible and (not requested or requested == udid):
                # An explicit UDID always wins. The two CI events cover different widths.
                name = device['name']
                reference = name in ('iPhone 16 Pro', 'iPhone 17', 'iPhone 17 Pro')
                small = name.startswith('iPhone SE') or name.endswith(' mini')
                narrow = name in ('iPhone 13', 'iPhone 14', 'iPhone 16e', 'iPhone 17e')
                priority = (small, narrow) if compact else (reference, False)
                choices.append((priority, version, device.get('state') == 'Booted', name, udid))
    if not choices:
        raise SystemExit('No matching iPhone simulator with iOS 17+ in the active Xcode.')
    return max(choices)[-1]


if __name__ == '__main__':
    data, requested_id, list_path = sys.argv[1:]
    print(select(json.loads(Path(data).read_text())['devices'], requested_id, Path(list_path).read_text(),
                 compact=os.environ.get('JYOTISH_COMPACT_TEST') == 'true'))
