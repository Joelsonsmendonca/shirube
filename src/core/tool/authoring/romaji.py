"""Hepburn romaji for kana, in the style the Shirube catalog already uses.

Long vowels stay as written (おう is ou, ー repeats the vowel) and lone は,
へ and を tokens in a sentence read as particles.

    python3 src/core/tool/authoring/romaji.py --check
compares every catalog word and example reading against this converter.
"""
import unicodedata

BASE = {
 'あ':'a','い':'i','う':'u','え':'e','お':'o','か':'ka','き':'ki','く':'ku','け':'ke','こ':'ko',
 'さ':'sa','し':'shi','す':'su','せ':'se','そ':'so','た':'ta','ち':'chi','つ':'tsu','て':'te','と':'to',
 'な':'na','に':'ni','ぬ':'nu','ね':'ne','の':'no','は':'ha','ひ':'hi','ふ':'fu','へ':'he','ほ':'ho',
 'ま':'ma','み':'mi','む':'mu','め':'me','も':'mo','や':'ya','ゆ':'yu','よ':'yo',
 'ら':'ra','り':'ri','る':'ru','れ':'re','ろ':'ro','わ':'wa','を':'o','ん':'n',
 'が':'ga','ぎ':'gi','ぐ':'gu','げ':'ge','ご':'go','ざ':'za','じ':'ji','ず':'zu','ぜ':'ze','ぞ':'zo',
 'だ':'da','ぢ':'ji','づ':'zu','で':'de','ど':'do','ば':'ba','び':'bi','ぶ':'bu','べ':'be','ぼ':'bo',
 'ぱ':'pa','ぴ':'pi','ぷ':'pu','ぺ':'pe','ぽ':'po','ゔ':'vu',
 'ぁ':'a','ぃ':'i','ぅ':'u','ぇ':'e','ぉ':'o',
}
YOON = {'ゃ':'a','ゅ':'u','ょ':'o'}
SPECIAL = {'しゃ':'sha','しゅ':'shu','しょ':'sho','ちゃ':'cha','ちゅ':'chu','ちょ':'cho','じゃ':'ja','じゅ':'ju','じょ':'jo',
 'ふぁ':'fa','ふぃ':'fi','ふぇ':'fe','ふぉ':'fo','てぃ':'ti','でぃ':'di','うぃ':'wi','うぇ':'we','うぉ':'wo','しぇ':'she','ちぇ':'che','じぇ':'je','ゔぁ':'va'}
PARTICLES = {'は':'wa','へ':'e','を':'o'}

def to_hira(s):
    return ''.join(chr(ord(c)-0x60) if 'ァ'<=c<='ヶ' else c for c in s)

WHOLE = {'こんにちは':'konnichiwa','こんばんは':'konbanwa'}

def word(s):
    if s in WHOLE: return WHOLE[s]
    h=to_hira(s); out=[]; i=0
    while i<len(h):
        c=h[i]; two=h[i:i+2]
        if c=='ー':
            out.append(out[-1][-1] if out else ''); i+=1; continue
        if c=='っ':
            nxt=word(h[i+1:i+3])[:1] if i+1<len(h) else ''
            out.append('t' if nxt=='c' else nxt); i+=1; continue
        if two in SPECIAL: out.append(SPECIAL[two]); i+=2; continue
        if len(two)==2 and two[1] in YOON and c in BASE:
            out.append(BASE[c][:-1]+'y'+YOON[two[1]]); i+=2; continue
        if c=='ん':
            nx=h[i+1] if i+1<len(h) else ''
            out.append("n'" if nx and (BASE.get(nx,'x')[0] in 'aiueoy') else 'n'); i+=1; continue
        if c in BASE: out.append(BASE[c]); i+=1; continue
        out.append(c); i+=1
    return ''.join(out)

def sentence(s):
    """Romaji for a space-separated catalog sentence; lone は/へ/を read as particles."""
    end=''
    punct={'。':'.','？':'?','！':'!','、':','}
    parts=[]
    for tok in s.replace('、','、 ').split(' '):
        if not tok: continue
        tail=''
        while tok and tok[-1] in punct: tail=punct[tok[-1]]+tail; tok=tok[:-1]
        r=PARTICLES[tok] if tok in PARTICLES else word(tok)
        parts.append(r+tail)
    return ' '.join(parts)


if __name__ == '__main__':
    import json, sys
    from pathlib import Path
    catalog = Path(__file__).resolve().parents[2] / 'assets' / 'catalog'
    bad = []
    for f in sorted(catalog.glob('words/*.json')):
        for w in json.loads(f.read_text(encoding='utf-8'))['words']:
            if word(w['text']) != w['reading']:
                bad.append(f"{w['id']}: {w['reading']} != {word(w['text'])}")
            ex = w.get('example')
            if ex and sentence(ex['sentence']).lower() != ex['reading'].lower():
                bad.append(f"{w['id']} example: {ex['reading']} != {sentence(ex['sentence'])}")
    print('\n'.join(bad) or 'all catalog readings match')
    sys.exit(1 if bad else 0)
