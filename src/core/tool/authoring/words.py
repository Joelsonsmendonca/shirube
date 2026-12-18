"""Adds study words (with an example sentence each) to a catalog word file.

    from words import W, add_words
    add_words('n5_time', [
        W('あさって', ('the day after tomorrow', 'depois de amanhã', 'pasado mañana'),
          'あさって は やすみ です。',
          ('The day after tomorrow is a day off.', 'Depois de amanhã é folga.',
           'Pasado mañana es día libre.')),
    ])

The id and romaji come from the kana; pass slug= when two words share a
reading (きる to wear, きる to cut). A word whose example uses its polite
form passes polite='きます'. The batch fails before writing anything when an
id is taken, a story glossary entry already uses that audio name for other
kana, or a polite form is missing from its example or does not end in ます.
"""
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path

import romaji

CATALOG = Path(__file__).resolve().parents[2] / 'assets' / 'catalog'


@dataclass
class W:
    text: str
    meaning: tuple
    sentence: str
    translation: tuple
    slug: str | None = None
    polite: str | None = None


def L3(t):
    en, pt, es = t
    return {'en': en, 'pt-BR': pt, 'es': es}


def slug_of(text):
    return re.sub(r'[^a-z0-9]', '', romaji.word(text).lower())


def _script(text):
    return 'katakana' if any('ァ' <= c <= 'ヶ' for c in text) else 'hiragana'


def _existing():
    index = json.loads((CATALOG / 'index.json').read_text(encoding='utf-8'))
    ids = {w['id'] for p in index['words']
           for w in json.loads((CATALOG / p).read_text(encoding='utf-8'))['words']}
    vocab = json.loads((CATALOG / index['readingVocab']).read_text(encoding='utf-8'))
    story = {e.get('audio', e['id'].split(':')[-1]): e['kana']
             for e in vocab['entries'] if e['kind'] == 'word'}
    return index, ids, story


def add_words(file_key, words):
    index, ids, story = _existing()
    entries, errors = [], []
    for w in words:
        slug = w.slug or slug_of(w.text)
        wid = f'ja:word:{slug}'
        if wid in ids:
            errors.append(f'{wid} already exists')
        if slug in story and story[slug] != w.text:
            errors.append(f'{wid}: story audio word_{slug} speaks {story[slug]}')
        if w.polite and w.polite not in w.sentence:
            errors.append(f'{wid}: polite form {w.polite} not in its example')
        if w.polite and not w.polite.endswith('ます'):
            errors.append(f'{wid}: polite form {w.polite} does not end in ます')
        ids.add(wid)
        entry = {'id': wid, 'language': 'ja', 'script': _script(w.text), 'text': w.text,
                 'reading': romaji.word(w.text), 'translations': L3(w.meaning),
                 'example': {'sentence': w.sentence, 'reading': romaji.sentence(w.sentence),
                             'translations': L3(w.translation), 'audio': f'w_{slug}'}}
        if w.polite:
            entry['politeForm'] = w.polite
        entries.append(entry)
    if errors:
        sys.exit('\n'.join(errors))
    rel = f'words/{file_key}.json'
    path = CATALOG / rel
    doc = json.loads(path.read_text(encoding='utf-8')) if path.exists() else {'schemaVersion': 1, 'words': []}
    doc['words'].extend(entries)
    path.write_text(json.dumps(doc, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    if rel not in index['words']:
        index['words'].append(rel)
        (CATALOG / 'index.json').write_text(json.dumps(index, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
    print(f'{len(entries)} words -> {rel}')
