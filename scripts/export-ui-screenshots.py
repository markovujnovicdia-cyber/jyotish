"""Export named screenshots of the isolated UI test profile, separate from diagnostics."""
from pathlib import Path
import json
import shutil
import subprocess
import sys
import tempfile


def export(result, destination):
    with tempfile.TemporaryDirectory() as work:
        attachments = Path(work) / 'attachments'
        subprocess.run(['xcrun', 'xcresulttool', 'export', 'attachments', '--path',
                        str(result), '--output-path', str(attachments)], check=True)
        manifest = json.loads((attachments / 'manifest.json').read_text())
        destination.mkdir(parents=True, exist_ok=True)
        for group in manifest:
            for attachment in group['attachments']:
                name = Path(attachment['suggestedHumanReadableName']).name
                if not name.startswith(('Karte', 'Jaimini', 'Argale')):
                    continue
                source = attachments / Path(attachment['exportedFileName']).name
                if source.suffix.lower() not in {'.png', '.jpeg', '.jpg', '.heic'}:
                    continue
                shutil.copyfile(source, destination / name)
                print('Screenshot:', name)


if __name__ == '__main__':
    run = Path(sys.argv[1])
    for result in run.glob('JyotishUITests*.xcresult'):
        export(result, run / 'screenshots' / result.stem)
