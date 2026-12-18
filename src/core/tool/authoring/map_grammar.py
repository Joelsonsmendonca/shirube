"""Points Tanos N5 grammar names at the lessons that teach them.

    python3 src/core/tool/authoring/map_grammar.py '～てから=te_kara' ...
"""
import json
import sys
from pathlib import Path

REF = Path(__file__).resolve().parents[1] / 'jlpt' / 'tanos_n5.json'


def main(pairs):
    ref = json.loads(REF.read_text(encoding='utf-8'))
    names = {g['name']: g for g in ref['grammar']}
    for pair in pairs:
        name, _, keys = pair.partition('=')
        if name not in names:
            sys.exit(f'unknown Tanos grammar name: {name}')
        names[name]['lessons'] = [f'ja:grammar:{k}' for k in keys.split(',')]
    REF.write_text(json.dumps(ref, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')


if __name__ == '__main__':
    main(sys.argv[1:])
