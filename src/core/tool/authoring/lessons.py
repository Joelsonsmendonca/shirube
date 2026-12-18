"""Writes grammar lessons (schema 2) from a compact Python description.

A batch script builds Lesson objects with tokens, examples and exercises,
then calls write() and add_to_index(). The JSON it writes is the source of
truth: edit the JSON afterwards, not the batch script.

Usage, from any folder:
    python3 src/core/tool/authoring/my_batch.py
with `from lessons import Lesson, add_to_index` at the top of the batch.
"""
import json
from pathlib import Path
import romaji

CATALOG = Path(__file__).resolve().parents[2] / 'assets' / 'catalog'

def L3(en, pt, es): return {'en': en, 'pt-BR': pt, 'es': es}

# Particles and fixed words: surface -> (reading, en, pt, es)
P = {
 'wa': ('は','wa','marks the topic','marca o tópico','marca el tema'),
 'ga': ('が','ga','marks the subject','marca o sujeito','marca el sujeto'),
 'wo': ('を','o','marks the object','marca o objeto','marca el objeto'),
 'ni_dest': ('に','ni','marks the destination','marca o destino','marca el destino'),
 'ni_time': ('に','ni','marks the time','marca o tempo','marca el tiempo'),
 'ni_place': ('に','ni','marks where something is','marca onde algo está','marca dónde está algo'),
 'ni_purpose': ('に','ni','marks the purpose','marca o objetivo','marca el propósito'),
 'ni_target': ('に','ni','marks the person or thing it goes to','marca a pessoa ou coisa que recebe','marca la persona o cosa que recibe'),
 'ni_change': ('に','ni','marks what something becomes','marca no que algo se transforma','marca en qué se convierte algo'),
 'he': ('へ','e','marks the direction','marca a direção','marca la dirección'),
 'de_place': ('で','de','marks the place of the action','marca o lugar da ação','marca el lugar de la acción'),
 'de_means': ('で','de','marks the means','marca o meio','marca el medio'),
 'de_scope': ('で','de','marks the group compared','marca o grupo comparado','marca el grupo comparado'),
 'to_and': ('と','to','and (joins nouns)','e (liga substantivos)','y (une sustantivos)'),
 'to_with': ('と','to','with','com','con'),
 'mo': ('も','mo','also','também','también'),
 'no': ('の','no','links two nouns','liga dois substantivos','une dos sustantivos'),
 'no_nom': ('の','no','turns the verb into a thing','transforma o verbo em coisa','convierte el verbo en cosa'),
 'ka': ('か','ka','makes a question','faz uma pergunta','hace una pregunta'),
 'ka_or': ('か','ka','or','ou','o'),
 'ne': ('ね','ne','right? (seeks agreement)','né? (busca concordância)','¿verdad? (busca acuerdo)'),
 'yo': ('よ','yo','tells something new','informa algo novo','informa algo nuevo'),
 'kara_reason': ('から','kara','because (gives the reason)','porque (dá o motivo)','porque (da el motivo)'),
 'kara_after': ('から','kara','after (then)','depois de','después de'),
 'kara_from': ('から','kara','from','de / desde','desde'),
 'made': ('まで','made','until','até','hasta'),
 'yori': ('より','yori','than','do que','que'),
 'ya': ('や','ya','and (among others)','e (entre outros)','y (entre otros)'),
 'desu': ('です','desu','is (polite)','é (educado)','es (cortés)'),
 'deshita': ('でした','deshita','was (polite)','era / foi (educado)','era / fue (cortés)'),
 'deshou': ('でしょう','deshou','probably','provavelmente','probablemente'),
 'node': ('ので','node','because (soft reason)','porque (motivo suave)','porque (motivo suave)'),
 'kedo': ('けど','kedo','but','mas','pero'),
}

def p(key):
    s,r,en,pt,es = P[key]
    return {'surface': s, 'reading': r, 'gloss': L3(en,pt,es)}

def reading_of(surface):
    if surface.endswith('ください') and len(surface) > 4:
        return romaji.word(surface[:-4]) + ' kudasai'
    return romaji.word(surface)

def t(surface, en, pt, es, reading=None):
    return {'surface': surface, 'reading': reading or reading_of(surface), 'gloss': L3(en,pt,es)}

def tok(x):
    return p(x) if isinstance(x, str) else t(*x)

class Lesson:
    def __init__(self, key, order, titles, steps, level='N5', folder='n5'):
        self.key, self.order, self.titles = key, order, L3(*titles)
        self.level, self.folder = level, folder
        self.steps = [{'body': L3(*s[:3]), **({'pattern': s[3]} if len(s) > 3 else {})} for s in steps]
        self.examples, self.exercises = [], []
        self._n = {'drill': 0, 'meaning': 0, 'build': 0}

    def ex(self, tokens, en, pt, es, end='。'):
        toks, words = [], []
        for x in tokens:
            if x == ',':
                words[-1] += '、'
                continue
            tk = tok(x); toks.append(tk); words.append(tk['surface'])
        sentence = ' '.join(words) + end
        self.examples.append({'sentence': sentence, 'audio': f"{self.key}_{len(self.examples)+1}",
                              'tokens': toks, 'translations': L3(en,pt,es)})
        return len(self.examples) - 1

    def _id(self, kind):
        self._n[kind] += 1
        return f"ja:grammar:{self.key}:{kind}_{self._n[kind]}"

    def choose(self, prompt, sentence, options, answer, why):
        self.exercises.append({'type':'choose','srsItemId':self._id('drill'),'prompt':L3(*prompt),
            'sentence':sentence,'options':options,'answer':answer,'why':L3(*why)})

    def meaning(self, i, wrong, at):
        e = self.examples[i]
        opts = [L3(*w) for w in wrong]
        opts.insert(at, e['translations'])
        self.exercises.append({'type':'meaning','srsItemId':self._id('meaning'),
            'prompt':L3('What does this sentence mean?','O que esta frase quer dizer?','¿Qué quiere decir esta frase?'),
            'sentence':e['sentence'],'options':opts,'answer':at,'why':e['translations']})

    def build(self, i, extra, why):
        e = self.examples[i]; tr = e['translations']
        self.exercises.append({'type':'build','srsItemId':self._id('build'),
            'prompt':L3('Build the sentence: '+tr['en'],'Monte a frase: '+tr['pt-BR'],'Arma la frase: '+tr['es']),
            'blocks':[x['surface'] for x in e['tokens']],'extra':extra,'why':L3(*why)})

    def json(self):
        return {'schemaVersion':2,'lesson':{'id':f"ja:grammar:{self.key}",'language':'ja','kind':'grammar',
            'level':self.level,'order':self.order,'titles':self.titles,'steps':self.steps,
            'examples':self.examples,'exercises':self.exercises}}

    def write(self):
        path = CATALOG / 'grammar' / self.folder / f"{self.order:02d}-{self.key}.json"
        path.write_text(json.dumps(self.json(), ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
        return f"grammar/{self.folder}/{path.name}"

def add_to_index(paths):
    idx = CATALOG / 'index.json'
    d = json.loads(idx.read_text(encoding='utf-8'))
    for path in paths:
        if path not in d['grammar']: d['grammar'].append(path)
    idx.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
