"""Chooses sentences from Tatoeba for French Gate.

Usage: python3 -I build_sentences.py TATOEBA_FOLDER FORMS_TSV OUT_TSV [REJECTED_IDS [APPROVED_IDS]]
Without APPROVED_IDS it proposes a fresh selection to read through; with it, it writes exactly those sentences.
Sentences come from tatoeba.org under CC BY 2.0 FR; each line keeps its Tatoeba number.
"""
import bz2, collections, math, random, re, sys

folder, forms_file, out_file = sys.argv[1:4]
rejected = set(open(sys.argv[4]).read().split()) if len(sys.argv) > 4 else set()
approved = open(sys.argv[5]).read().split() if len(sys.argv) > 5 else []
PER_LEVEL = 540
LEVELS = ["A1", "A2", "B1", "B2"]
random.seed(20261223)

def rows(name):
    with bz2.open(f"{folder}/{name}", "rt", encoding="utf-8") as h:
        for line in h: yield line.rstrip("\n").split("\t")

def native(name): return {r[2] for r in rows(name) if len(r) > 2 and r[1] == "5"}

LETTERS = "a-zàâäéèêëîïôöùûüçœæ"
def words(s): return re.findall(f"[{LETTERS}]+", s.lower().replace("’", "'"))

# ---------- Which sentences are fit to use ----------
NAMES_OK = {"France", "Paris", "Japon", "Canada", "Europe", "Londres", "Boston", "Espagne", "Italie", "Allemagne", "Noël", "Angleterre",
            "Chine", "Afrique", "Lyon", "Suisse", "Belgique", "Internet", "Tokyo", "Terre", "États", "Unis", "Québec", "Rome", "Amérique",
            "Japan", "Spain", "Italy", "Germany", "England", "China", "Africa", "London", "Switzerland", "Belgium", "Christmas", "Earth",
            "English", "French", "Japanese", "Spanish", "German", "Italian", "Chinese", "America", "American", "European", "United", "States",
            "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday", "January", "February", "March", "April", "May",
            "June", "July", "August", "September", "October", "November", "December", "I", "TV", "Quebec"}
FIRST_NAMES = set("""Tom Mary Marie Sami Layla Ziri Yanni Jean John Bob Bill Jim Jane Tony Ken Mike Paul Pierre Alice Jack George Peter Kate Lucy
    Emily Betty Nancy Susan Dan Linda Fadil Mennad Skura Rima Walid Baya Anna Maria Maria David Mark Helen Carol Ann Judy Cathy Tim Fred Lisa""".split())
AVOID = re.compile(r"""\b(sex\w*|nue?s?|tu(er|é|ée|és|eur|eurs|ait|a)|assassin\w*|meurtr\w*|suicid\w*|viol\w*|drogu\w*|armes?|pistolet|fusil|bombe\w*|guerre|cadavre\w*
    |merde|putain|con|connard|cul|chier|chiant\w*|foutre|fout\w*|salope|pute|enfoir\w*|baiser|baise|idiots?|idiote|stupide\w*|imbécile\w*|débile\w*|gros|grosse|laide?|moche
    |dieu|allah|jésus|islam\w*|musulman\w*|juif\w*|juive|chrétien\w*|satan|diable|enfer|nazi\w*|hitler|trump|esclave\w*|race|nègre|poison|empoisonn\w*
    |sang|torture\w*|prison|alcoolique|ivre\w*|soûl\w*|saoul\w*|cancer|avort\w*|enceinte|pénis|seins?|fesses|pisse\w*|crever|cons|pénible|mourir|mort|morte|morts|mourra|tuer
    |ouais|ouaip|mec|mecs|meuf|flic|flics|fric|bouffe\w*|truc|machin|bagnole|boulot|gosses?|ça\s+craint|ta\s+gueule|gueule)\b""", re.I | re.X)
AVOID_EN = re.compile(r"\b(sex\w*|kill\w*|die[sd]?|dead|death|murder\w*|rape\w*|drugs?|gun|guns|shit|fuck\w*|damn|hell|bitch|ass|idiot|stupid|god|jesus|slave\w*|naked|drunk|gonna|wanna|gotta|ain't|thou|thee|y'all|pregnant)\b", re.I)

def is_clean(s, first_names=FIRST_NAMES):
    if not re.fullmatch(r"[A-ZÀÂÉÈÊÎÔÇŒ][^.!?]*\s?[.!?]", s) or re.search(r"[\d\"«»()\[\]:;/|=…–—*_~]", s): return False
    tokens = re.findall(r"[A-Za-zÀ-ÿŒœ]+", s)
    if tokens[0] in first_names: return False
    return all(t[0].islower() or t in NAMES_OK for t in tokens[1:])

def is_good_french(s):
    w = words(s)
    if not is_clean(s) or AVOID.search(s): return False
    if set(w) & {"pas", "jamais"} and not set(w) & {"ne", "n", "pourquoi", "non"} : return False  # spoken style without "ne"
    return not re.search(r"\b(t'as|t'es|t'étais|y a)\b", re.sub(r"\bil n?'?y a\b|\bn'y a\b", "", s.lower().replace("’", "'")))

fr, fr_native = {}, set()
fra_people, eng_people = native("fra_user_languages.tsv.bz2"), native("eng_user_languages.tsv.bz2")
bad_reviews, good_reviews = set(), set()
with open(f"{folder}/users_sentences.csv", encoding="utf-8") as h:
    for line in h:
        p = line.split("\t")
        if len(p) > 2: (bad_reviews if p[2] == "-1" else good_reviews if p[2] == "1" else set()).add(p[1])
frequency = collections.Counter()
for r in rows("fra_sentences_detailed.tsv.bz2"):
    frequency.update(words(r[2]))
    if r[3] in fra_people and r[0] not in bad_reviews and len(words(r[2])) <= 19 and is_good_french(r[2]): fr[r[0]] = re.sub(r"\s*([?!])$", r" \1", r[2].replace("’", "'"))
links = [(a, b) for a, b in rows("fra-eng_links.tsv.bz2") if a in fr]
wanted = {b for _, b in links}
en = {r[0]: r[2].replace("’", "'") for r in rows("eng_sentences_detailed.tsv.bz2")
      if r[0] in wanted and r[3] in eng_people and r[0] not in bad_reviews and is_clean(r[2]) and not AVOID_EN.search(r[2])}
to_en, to_fr = collections.defaultdict(list), collections.defaultdict(list)
for a, b in links:
    if b in en: to_en[a].append(b); to_fr[b].append(a)
print("usable French", len(fr), "| with usable English", len(to_en), flush=True)

# ---------- How literally each pair translates (IBM model 1) ----------
def en_words(s): return re.findall(r"[a-z]+", s.lower().replace("n't", " not").replace("'m", " am").replace("'re", " are").replace("'ll", " will").replace("'ve", " have"))
pairs = [(a, b) for a in to_en for b in to_en[a]]
sample = random.sample(pairs, min(110_000, len(pairs)))
data = [(set(words(fr[a])), set(en_words(en[b]))) for a, b in sample]
def train(source, target, rounds=4):
    t = collections.defaultdict(lambda: 1.0)
    for _ in range(rounds):
        count, total = collections.defaultdict(float), collections.defaultdict(float)
        for pair in data:
            src = pair[source]
            for f in pair[target]:
                z = sum(t[e, f] for e in src)
                for e in src:
                    c = t[e, f] / z; count[e, f] += c; total[e] += c
        t = collections.defaultdict(float, {k: v / total[k[0]] for k, v in count.items() if v > 0.02})
    return t
fr_en, en_fr = train(0, 1), train(1, 0)
common_fr = {w for w, _ in frequency.most_common(60)}
common_en = set("the a an is are was were do does did not to of in it i you he she we they that this my your be have has had will would and for on at s t".split())
def literal(a, b):
    f, e = set(words(fr[a])), set(en_words(en[b]))
    def side(items, others, table, skip):
        scores = [max((max(table[o, w], 1e-4) for o in others), default=1e-4) for w in items if w not in skip] or [0.3]
        return sum(math.log(x) for x in scores) / len(scores), min(scores)
    one, low1 = side(e, f, fr_en, common_en); two, low2 = side(f, e, en_fr, common_fr)
    return min(one, two), min(low1, low2)

# ---------- Grammar ----------
forms, infinitives, participles = collections.defaultdict(lambda: collections.defaultdict(set)), {}, {}
kinds = {}
for line in open(forms_file, encoding="utf-8"):
    tense, form, verb, kind, etre = line.rstrip("\n").split("\t")
    kinds.setdefault(verb.replace("se ", "").replace("s'", ""), kind)
    bare = verb.replace("se ", "").replace("s'", "")
    if tense == "INF": infinitives[form] = bare
    elif tense == "PP":
        for end in ["", "e", "s", "es"]: participles[form + end] = (bare, etre == "true" and not verb.startswith("s"))
    else: forms[form][tense].add(bare)
REGULAR = [("imperfect", "ais ait ions iez aient"), ("future", "erai eras era erons erez eront"), ("conditional", "erais erait erions eriez eraient"), ("present", "e es ent ons ez")]
for verb in [w for w, n in frequency.items() if n >= 20 and w.endswith("er") and len(w) >= 6 and w not in infinitives]:
    stem = verb[:-2]
    if frequency[stem + "é"] < 5: continue  # hiver, dernier...
    infinitives[verb] = verb
    for end in ["é", "ée", "és", "ées"]: participles.setdefault(stem + end, (verb, False))
    for tense, ends in REGULAR:
        for end in ends.split():
            if stem + end not in forms: forms[stem + end][tense].add(verb)
for w in "fondu applaudi vaincu survécu détruit confondu ri rempli réagi puni".split(): participles.setdefault(w, (w, False))
lemma_count = collections.Counter()
for w, n in frequency.items():
    for v in {v for t in forms.get(w, {}).values() for v in t} | ({infinitives[w]} if w in infinitives else set()): lemma_count[v] += n
order = {w: i for i, (w, _) in enumerate(frequency.most_common())}
values = sorted(frequency.values(), reverse=True)
import bisect
negated = [-v for v in values]
def rank(w):
    best = order.get(w, 10**6)
    for v in {v for t in forms.get(w, {}).values() for v in t} | ({infinitives[w]} if w in infinitives else set()) | ({participles[w][0]} if w in participles else set()):
        best = min(best, bisect.bisect_left(negated, -lemma_count[v]))
    for end, new in (("es", ""), ("s", ""), ("e", ""), ("aux", "al"), ("euse", "eux")):
        if w.endswith(end) and len(w) > 4: best = min(best, order.get(w[: -len(end)] + new, 10**6))
    return best

BETWEEN = {"ne", "pas", "jamais", "rien", "plus", "bien", "déjà", "toujours", "encore", "mal", "beaucoup", "trop", "vraiment", "tout", "tous", "y", "en", "presque", "aussi", "souvent", "peu"}
SUBJECT = {"je", "j", "tu", "il", "elle", "on", "nous", "vous", "ils", "elles", "qui"}
COMPOUND = {"present": "Passé composé", "imperfect": "Plus-que-parfait", "future": "Futur antérieur", "conditional": "Conditionnel passé"}
TAG_LEVEL = {"Présent": 0, "Futur proche": 0, "Impératif": 0, "Negation": 0, "Question words": 0, "Asking questions": 0, "Passé composé": 1, "Imparfait": 1,
             "Futur simple": 1, "Passé récent": 1, "Reflexive verbs": 1, "Object pronouns": 1, "Y and en": 1, "Relative pronouns": 1, "Questions by inversion": 1,
             "Comparisons": 1, "Connectors": 1, "Prepositions: Time": 1, "Conditionnel présent": 2, "Subjonctif présent": 2, "Plus-que-parfait": 2, "If sentences": 2,
             "Futur antérieur": 3, "Conditionnel passé": 3}
VERB_TAGS = ["Conditionnel passé", "Futur antérieur", "Plus-que-parfait", "Subjonctif présent", "Conditionnel présent", "Passé composé", "Imparfait", "Futur simple",
             "Passé récent", "Futur proche", "Impératif", "Présent"]

def grammar(s):
    # An adverb and a set phrase that would look like verbs.
    s = re.sub(r"\bpeut-être\b", "possiblement", s, flags=re.I)
    s = re.sub(r",? s'il (vous|te) plaît", "", s)
    s = re.sub(r"\b(avai\w+|a|ai|as|avez|ont|avons) vue sur\b", r"\1 panorama sur", s)
    low, w = s.lower(), words(s)
    if not w: return None
    question = s.endswith("?"); tags = set(); level = 0
    i = 0
    used = set()
    for i, x in enumerate(w):
        f = forms.get(x, {})
        verb = {v for t in f.values() for v in t}
        if verb & {"avoir", "être"} and not (x in {"été", "avions"} ):
            j = i + 1
            while j < len(w) and (w[j] in BETWEEN or (question and w[j] in SUBJECT | {"t"})): j += 1
            if j < len(w) and w[j] in participles:
                lemma, with_etre = participles[w[j]]
                is_etre = "être" in verb
                reflexive = i > 0 and w[i - 1] in {"me", "m", "te", "t", "se", "s"} or (i > 1 and w[i - 1] == w[i - 2] and w[i - 1] in {"nous", "vous"})
                if not is_etre or with_etre or reflexive:
                    for t, name in COMPOUND.items():
                        if t in f: tags.add(name); used |= {i, j}; break
                    else:
                        if "subjunctive" in f: return None  # past subjunctive: too rare to judge automatically
    for i, x in enumerate(w):
        if i in used: continue
        f = forms.get(x, {})
        before = w[i - 1] if i else ""
        if x in {"vais", "vas", "va", "allons", "allez", "vont"}:
            j = i + 1
            while j < len(w) and w[j] in BETWEEN | {"me", "te", "se", "m", "t", "s", "l", "le", "la", "les", "lui", "leur", "nous", "vous"}: j += 1
            if j < len(w) and w[j] in infinitives and i > 0: tags.add("Futur proche"); continue
        if x in {"viens", "vient", "venons", "venez", "viennent"} and i + 2 < len(w) and w[i + 1] in {"de", "d"} and w[i + 2] in infinitives: tags.add("Passé récent"); continue
        if x in {"sorte", "sortes", "vive", "voies", "entre"}: continue
        if x in {"sois", "soyez", "soyons", "aie", "ayez", "ayons"} and (i == 0 or w[:i] == ["ne"]): tags.add("Impératif"); continue
        if not f or before in {"le", "la", "les", "l", "un", "une", "des", "du", "de", "d", "ma", "mon", "sa", "ta", "cette", "au", "aux"} and x not in {"ai", "a", "est"}: continue
        if set(f) == {"simplePast"} : return None
        if "imperfect" in f and "present" not in f and "subjunctive" not in f: tags.add("Imparfait")
        elif "future" in f and "present" not in f: tags.add("Futur simple")
        elif "conditional" in f: tags.add("Conditionnel présent"); level = max(level, 1 if x in {"voudrais", "aimerais", "pourrais", "pourriez"} else 2)
        elif "subjunctive" in f and "present" not in f and "imperfect" not in f: tags.add("Subjonctif présent")
        elif "present" in f:
            if i == 0 and not question and (len(w) == 1 or w[1] not in SUBJECT - {"nous", "vous"}): tags.add("Impératif")
            else: tags.add("Présent")
    if tags & {"Passé composé", "Imparfait", "Futur simple", "Conditionnel présent", "Subjonctif présent", "Plus-que-parfait", "Conditionnel passé", "Futur antérieur", "Futur proche", "Passé récent"}: tags.discard("Présent")
    if not tags: return None
    text = " ".join(w)
    if re.search(r"\b(ne|n)\b.*\b(pas|jamais|rien|plus|personne|que|aucune?)\b", text): tags.add("Negation")
    if re.search(r"\b(je (ne )?(me|m)|tu (ne )?(te|t)|(il|elle|on|ils|elles|qui) (ne )?(se|s)|nous nous|vous vous) ", text): tags.add("Reflexive verbs")
    verbal = lambda x: x in forms or x in infinitives or x in participles
    subject = r"\b(?:je|j|tu|il|elle|on|ils|elles|nous|vous|qui) (?:ne |n )?"
    if (any(verbal(x) or x in {"y", "en"} for x in re.findall(subject + r"(?:me |te |nous |vous )?(?:le|la|les|l|lui|leur) (\w+)", text))
            or re.search(r"\b(il|elle|on|ils|elles|qui) (ne |n )?(me|m|te|t|nous|vous) ", text) or re.search(r"\btu (ne |n )?(me|m) |\bje (ne |n )?(te|t|vous) ", text)): tags.add("Object pronouns")
    after_en = re.findall(r"\b(?:j|je|tu|il|elle|on|nous|vous|ils|elles|n|m|t|s) en (?!train|retard|fait\b|colère)(\w+)", text)
    if any(map(verbal, after_en)) or re.search(r"\by\b", re.sub(r"\bil (n )?y (a|avait|aura|aurait|en)\b|y a t il", "", re.sub(r"\bil (doit|peut|va) y avoir", "", text))): tags.add("Y and en")
    for i, x in enumerate(w):
        if x not in {"qui", "dont", "où"} or i == 0 or question and i < 2: continue
        if w[i - 2:i] == ["est", "ce"] or question and w[i - 1] in SUBJECT or w[i - 1] == "cas": continue
        j = i - 1
        if w[j] in {"à", "de", "avec", "sur", "pour", "en", "par", "chez"}: j -= 1
        # After a verb it is an indirect question: "je sais où..."
        if x == "dont" or j >= 0 and not (verbal(w[j]) and w[j] not in {"homme"} or w[j] in {"pas", "jamais", "même", "sûr", "sûre", "exactement", "précisément", "de", "à"} or x == "où" and w[j] == "moi" or w[j] == "importe"): tags.add("Relative pronouns")
    if re.search(r"\b(plus|moins|aussi|autant|mieux|meilleure?s?) (\w+ )?(que|qu)\b|\b(le|la|les) (plus|moins|meilleure?s?|mieux)\b", text): tags.add("Comparisons")
    if question and "est ce qu" in text: tags.add("Asking questions")
    elif question and re.search(r"-(tu|vous|il|elle|on|ils|elles|nous|je|ce)\b", low): tags.add("Questions by inversion")
    if question and re.match(r"(comment|où|quand|pourquoi|combien|qui|que|quelles?|quels?|à quelle)\b", low): tags.add("Question words")
    clause = r"(je|j|tu|il|elle|on|nous|vous|ils|elles|c|ce|ça|cela|le|la|les|l|un|une|mon|ma|mes|ton|ta|tes|son|sa|ses|notre|votre|leur|quelqu|personne)\b"
    if (re.search(r"\b(parce que|parce qu|donc|cependant|pourtant|puisque|puisqu|lorsque|lorsqu|tandis|afin|pour que|bien que|bien qu|sinon|alors que|mais|car|dès que|dès qu|même si|si seulement)\b", text + " ")
            or re.search(r"\bs ils?\b|\bsi " + clause, text) or not question and re.search(r"(?<!dit )(?<!dire )(?<!sais )(?<!savoir )(?<!demande )(?<!demandais )\bquand " + clause, text)): tags.add("Connectors")
    if re.search(r"\b(depuis|pendant|jusqu|avant|après|durant)\b", text): tags.add("Prepositions: Time")
    if re.search(r"\b(si|s il|s ils)\b", text) and {"Imparfait", "Conditionnel présent"} <= tags or ("Conditionnel passé" in tags and "Plus-que-parfait" in tags): tags.add("If sentences"); tags.discard("Connectors")
    for t in tags: level = max(level, 0 if t == "Conditionnel présent" else TAG_LEVEL[t])
    ranked = sorted(tags, key=lambda t: (-TAG_LEVEL[t], t in VERB_TAGS, t))
    main_verb = [t for t in VERB_TAGS if t in tags]
    # The hardest point leads, and the tense is always kept.
    skills = ranked[:1] + [t for t in main_verb[:1] if t != ranked[0]] + ranked[1:]
    return level, list(dict.fromkeys(skills))[:3]

def level_of(s):
    g = grammar(s)
    if not g: return None
    w = words(s); r = max(rank(x) for x in w); n = len(w)
    by_rank = next((i for i, top in enumerate((520, 1300, 2900, 6000)) if r < top), None)
    by_length = next((i for i, top in enumerate((7, 10, 13, 18)) if n <= top), None)
    if by_rank is None or by_length is None or n < 3: return None
    return max(g[0], by_rank, by_length), g[1]

# ---------- Themes ----------
THEMES = [("Food and going out", r"mang\w* bois buvez boi\w* bu buv\w* boire café thé pain viande poisson fruits? légumes? restaurant dîner déjeuner petit-déjeuner cuisin\w* repas vin eau lait gâteaux? pommes? oranges? citron salade pizza sandwich œufs? chocolat biscuits? croissant jambon frites sel poivre soupe jus faim soif sucre fromage dessert bière verre tasse bouteille film cinéma musique concert dans\w+ chant\w* chansons? piano guitare fête soirée jouer jou\w+ tennis foot\w* match bar serveur addition recette champignons? pain"),
          ("Travel", r"voyag\w* train avion gare aéroport hôtel bus valise passeport vacances billet voiture route ville village pays étrangers? plage mer île lac montagne visit\w* chemin conduire conduis conduit vélo bicyclette bateau taxi métro rue vol pont frontière parc rivière forêt touriste carte Paris Londres Boston Japon France Europe Allemagne Espagne neige pleu\w+ pluie tempête froid chaud temps\ est randonnée camion volant pneu"),
          ("Work and study", r"travail\w* école étudi\w* professeur\w* élèves? leçon devoirs examen université lycée bureau réunion patron entreprise appren\w* appris livres? lire lis lit lu classe cours question réponses? langues? français anglais allemand italien argent payer pai\w+ pay\w+ prix dollars facture chèque compte vendre vend\w* achet\w* magasin avocat médecin journaliste ingénieur\w* secrétaire métier rapport document contrat projet lettre écri\w+ stylo crayon dictionnaire mots? phrases? ordinateur logiciel téléphon\w+ numéro internet service"),
          ("Opinions", r"pens\w* crois croit croire croyez avis d'accord raison tort idée vrai vraie faux important\w* préf\w* espèr\w* semble doute sûre? certain\w* problèmes? vérité compren\w* opinion suppose évident\w* possible impossible difficile facile simple compliqué\w* intéressant\w* bizarre étrange normal parfait\w* ridicule meilleure?s? mieux incroyabl\w+ injuste inévitable drôle dommage devr\w+ conseil sais savez savoir"),
          ("People and feelings", r"ami\w* copain copine mère père papa frère sœur parents famille enfants? fils fille bébé oncle cousine? voisin mari femme mari\w+ divorc\w+ aim\w* heureux heureuse triste content\w* peur amour colère homme garçon seule? inquiet rire ri pleur\w* sourire fière? jaloux jalouse nerveux désolée? sens senti\w* sentiments? cœur fatigué\w* malade confiance manqué embrass\w+ timide gentil\w* cruels? égoïste patient promets promis secrets? amitié anniversaire méchant honnête")]
def theme(s):
    low = s.lower()
    for name, keys in THEMES:
        if re.search(r"\b(" + "|".join(keys.split()) + r")\b", low): return name
    return "Everyday life"

# ---------- Hints and gender variants ----------
TU, VOUS = {"tu", "te", "t", "toi", "ton", "ta", "tes"}, {"vous", "votre", "vos"}
def hint(accepted, prompt):
    kind = set()
    for s in accepted:
        w = words(re.sub(r"-t-", "-", re.sub(r",? s'il vous plaît", "", s)))  # the t of "a-t-il" is nobody
        first = w[0]
        if set(w) & VOUS or first in {"dites", "faites"} or (first.endswith("ez") and first in forms): kind.add("vous")
        elif set(w) & TU: kind.add("tu")
        elif "Impératif" in (grammar(s) or (0, []))[1] and not (w[1] if first == "ne" else first).endswith("ons"): kind.add("tu")
    return kind.pop() if len(kind) == 1 else ""
GENDER = re.compile(rf"\b(suis|es|étais|êtes|serai|seras|sois)((?:-(?:tu|vous|je))?(?: (?:pas|très|trop|déjà|si|bien|vraiment|plus|jamais|encore|toujours|tout))*) ([{LETTERS}]+)", re.I)
def is_feminine_speaker(s):
    m = GENDER.search(s)
    return bool(m and m[3].endswith("e") and m[3][:-1] in order and order[m[3][:-1]] < 12000 and len(m[3]) > 3)
def feminine(s):
    m = GENDER.search(s)
    if not m or m[3] in {"pas", "un", "le", "en", "du", "au", "à"} or len(m[3]) < 3: return None
    w = m[3]
    if re.match(r" (la|le|les|que|l')\b", s[m.end(3):]) and re.search(r"\b(me|vous|t) $", s[:m.start()]): return None  # "je me suis coupé la main"
    new = w[:-2] + "se" if w.endswith("eux") else w + "e"
    return (s[: m.start(3)] + new + s[m.end(3):]).replace("tout " + new, "toute " + new) if new in order and order[new] < 30000 and not w.endswith("e") else None

# "Je suis prêt" and "je suis prête" are both right, whoever is speaking or spoken to.
PAIRS = {}
for m, f in [x.split("/") for x in """heureux/heureuse seul/seule sûr/sûre certain/certaine désolé/désolée prêt/prête fatigué/fatiguée occupé/occupée fier/fière perdu/perdue né/née
    allé/allée venu/venue resté/restée parti/partie content/contente jaloux/jalouse convaincu/convaincue sérieux/sérieuse reconnaissant/reconnaissante nerveux/nerveuse caché/cachée senti/sentie
    réveillé/réveillée levé/levée endormi/endormie assis/assise blessé/blessée reposé/reposée malheureux/malheureuse chanceux/chanceuse déçu/déçue intéressé/intéressée intéressant/intéressante
    épuisé/épuisée impressionné/impressionnée coincé/coincée persuadé/persuadée viré/virée puni/punie adopté/adoptée censé/censée supposé/supposée invité/invitée trempé/trempée amusé/amusée
    patient/patiente intelligent/intelligente certain/certaine curieux/curieuse coupable/coupable tendu/tendue poli/polie organisé/organisée vieux/vieille grand/grande gentil/gentille innocent/innocente
    parfait/parfaite honnête/honnête prudent/prudente bienvenu/bienvenue timide/timide préparé/préparée optimiste/optimiste garé/garée""".split()]:
    if m != f: PAIRS[m] = f; PAIRS[f] = m
def other_gender(s):
    w = words(s)
    if not set(w) & {"je", "j", "tu", "t", "vous", "me", "m"} or set(w) & {"il", "elle", "ils", "elles", "nous", "c", "ce", "ça", "film", "plus"}: return []
    # Only what describes the person changes: "je suis perdue", but "j'ai perdu".
    new = s
    for m in reversed(list(re.finditer(f"[{LETTERS}]+", s))):
        if m[0] not in PAIRS: continue
        earlier = [x for x in words(s[:m.start()]) if x == "air" or x == "été" or x in forms and x not in {"si", "pas", "tout", "sûr", "a"} or x == "a"]
        last = earlier[-1] if earlier else ""
        if m[0] in {"seul", "seule", "désolé", "désolée"} or last in {"air", "été", "rend", "sens", "sentez"} or "être" in {v for t in forms.get(last, {}).values() for v in t}:
            if re.match(r" (la|le|les|que|l') ?", s[m.end():]) and re.search(r"\b(me|vous) \w+", s[:m.start()]) : continue  # "je me suis coupé la main"
            new = new[:m.start()] + PAIRS[m[0]] + new[m.end():]
    new = new.replace("tout seule", "toute seule").replace("toute seul ", "tout seul ").replace("toute seul.", "tout seul.")
    return [new] if new != s else []

# ---------- Choosing ----------
candidates, approved_set = collections.defaultdict(list), set(approved)
if approved: PER_LEVEL = len(approved)
for a, linked in to_en.items():
    if a in rejected or (approved and a not in approved_set) or is_feminine_speaker(fr[a]): continue
    graded = level_of(fr[a])
    if not graded: continue
    scored = sorted(((literal(a, b), b) for b in linked), reverse=True)
    (mean, low), best = scored[0]
    if mean < -2.0 or low < 0.02: continue
    if not 0.55 <= len(en_words(en[best])) / len(words(fr[a])) <= 1.7: continue
    bonus = 0.35 * (a in good_reviews) + 0.25 * min(3, len(to_fr[best]) - 1) + 0.15 * min(3, len(linked) - 1)
    candidates[LEVELS[graded[0]]].append((mean + bonus + random.random() * 0.8, a, [b for _, b in scored], graded[1]))
print({k: len(v) for k, v in sorted(candidates.items())}, flush=True)

chosen, seen_en, seen_fr = [], set(), set()
norm = lambda s: re.sub(r"[^a-zà-ÿœ]+", " ", s.lower()).strip()
content_count = collections.Counter()
word_sets = collections.defaultdict(set); sets = []
def too_similar(s):
    w = set(words(s))
    near = {i for x in w if order.get(x, 0) > 40 for i in word_sets[x]}
    return any(len(w & sets[i]) / len(w | sets[i]) > 0.55 for i in near)
for level in LEVELS:
    groups = collections.defaultdict(list)
    for c in sorted(candidates[level], reverse=True): groups[c[3][0]].append(c)
    picked = 0; heads = {g: iter(v) for g, v in groups.items()}
    while picked < PER_LEVEL and heads:
        for g in list(heads):
            for score, a, ens, skills in heads[g]:
                s = fr[a]; e = en[ens[0]]
                content = [x for x in words(s) if order.get(x, 0) > 130]
                if norm(s) in seen_fr or norm(e) in seen_en or not approved and (any(content_count[x] >= 6 for x in content) or too_similar(s)): continue
                break
            else:
                del heads[g]; continue
            french = [s]
            f2 = feminine(s)
            if f2: french.append(f2)
            for o in sorted(to_fr[ens[0]], key=lambda o: literal(o, ens[0]), reverse=True):
                if fr[o] not in french and literal(o, ens[0])[0] > -2.8: french.append(fr[o])
            english = list(dict.fromkeys(en[b] for b in ens))
            french = french[:9]
            french += [v for v in dict.fromkeys(x for o in french for x in other_gender(o)) if v not in french]
            chosen.append((level, theme(s), a, french, english[:9], skills, hint(french, e)))
            seen_fr.add(norm(s)); seen_en.add(norm(e)); content_count.update(set(content))
            for x in set(words(s)): word_sets[x].add(len(sets))
            sets.append(set(words(s))); picked += 1
            if picked >= PER_LEVEL: break
with open(out_file, "w", encoding="utf-8") as h:
    for level, topic, a, f, e, skills, use in chosen:
        h.write("\t".join([a, level, topic, " / ".join(f), " / ".join(e), ", ".join(skills), use]) + "\n")
print("chosen", collections.Counter(c[0] for c in chosen))
for l in LEVELS: print(l, collections.Counter(c[5][0] for c in chosen if c[0] == l).most_common())
print("themes", collections.Counter(c[1] for c in chosen).most_common())
print("with 2+ French answers", sum(len(c[3]) > 1 for c in chosen), "| with 2+ English answers", sum(len(c[4]) > 1 for c in chosen))
