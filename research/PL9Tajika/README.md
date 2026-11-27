# Research candidate, excluded from both applications

This candidate evaluates all sixteen names to test the reconstructed rules.
It has known contradictions with independent PL9 reports. It is **not** an
application module or an option the user can select. The production app keeps
its existing six-family report and explicit unconfirmed list.

From the repository root, with Swift 5.9+ and Python 3:

```sh
bash scripts/audit-tajika.sh > /tmp/tajika-selected12.json
```

The twelve source reports were selected before comparing the implementation;
all sixteen flags and original pair fields remain intact. A true flag with no
listed pairs is treated separately from a specified pair list.

For the complete supported-age corpus, first obtain the unaffiliated Ganaka
repository at commit `08589fa0c0b2b75bb4c99303016f1c651f610035`, then run:

```sh
python3 research/PL9Tajika/export_references.py /path/to/ganaka > /tmp/tajika-161.json
bash scripts/audit-tajika.sh /tmp/tajika-161.json > /tmp/tajika-161-comparison.json
```

The exporter checks the source commit. `--selected12` reproduces the checked-in
fixture. No reference score or observed yoga result enters runtime code.

The [audit](../../docs/TAJIKA_ALL16_AUDIT.md) distinguishes individually matching
rules from confirmed application coverage and records every remaining family.
