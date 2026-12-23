import Foundation

enum GrammarContent {
    static let entries = ContentParser.drills("""
        # Articles :: Fill in the article
        A1 | J'ai ___ frère. (a) | I have a brother. | un
        A1 | Elle a ___ voiture. (a) | She has a car. | une
        A1 | ___ soleil brille. (the) | The sun is shining. | le
        A1 | J'aime ___ musique. | I like music. | la | After aimer, use le, la, les.
        A1 | ___ enfants jouent. (the) | The children are playing. | les
        A1 | Je mange ___ pain. (some) | I am eating bread. | du
        A1 | Il boit ___ eau. (some) | He is drinking water. | de l'
        A1 | Elle achète ___ viande. (some) | She is buying meat. | de la
        A1 | Nous avons ___ amis à Lyon. (some) | We have friends in Lyon. | des
        A2 | Je n'ai pas ___ voiture. | I do not have a car. | de | After a negative, un, une, du and des become de.
        A2 | Il ne boit pas ___ alcool. | He does not drink alcohol. | d' | After a negative: de or d'.
        A2 | Beaucoup ___ gens parlent français. | Many people speak French. | de | After a quantity: de.
        A2 | Un kilo ___ pommes, s'il vous plaît. | A kilo of apples, please. | de | After a quantity: de.
        A2 | Ce n'est pas ___ vin. (some) | It is not wine. | du | After ce n'est pas, the article does not change.
        B1 | Elle a ___ beaux yeux. (some) | She has beautiful eyes. | de / des | Before a plural adjective, careful French uses de.
        B1 | La plupart ___ étudiants travaillent. | Most of the students work. | des | la plupart des
        # Adjectives :: Put the adjective in the right form
        A1 | une ___ maison (petit) | a small house | petite
        A1 | des chats ___ (noir) | black cats | noirs
        A1 | une fille ___ (intelligent) | an intelligent girl | intelligente
        A1 | des fleurs ___ (blanc) | white flowers | blanches | blanc, blanche
        A1 | une voiture ___ (rouge) | a red car | rouge | Already ends in e.
        A2 | une ___ amie (bon) | a good friend | bonne
        A2 | une ___ ville (beau) | a beautiful city | belle
        A2 | un ___ homme (vieux) | an old man | vieil | Before a masculine vowel sound: vieil.
        A2 | un ___ appartement (nouveau) | a new flat | nouvel | Before a masculine vowel sound: nouvel.
        A2 | une femme ___ (heureux) | a happy woman | heureuse
        A2 | une robe ___ (long) | a long dress | longue
        A2 | ma couleur ___ (préféré) | my favourite colour | !préférée
        A2 | une veste ___ (cher) | an expensive jacket | chère
        B1 | une fille ___ (sportif) | a sporty girl | sportive
        B1 | une réponse ___ (faux) | a wrong answer | fausse
        B1 | une histoire ___ (fou) | a crazy story | folle
        B1 | des problèmes ___ (national) | national problems | nationaux
        B1 | une boisson ___ (frais) | a cool drink | fraîche / fraiche
        B2 | des chemises ___ (bleu clair) | light blue shirts | bleu clair | Compound colours do not change.
        B2 | des chaussures ___ (marron) | brown shoes | marron | Colours named after things do not change.
        B2 | une attitude ___ (franc) | a frank attitude | franche
        # Possessives :: Fill in the possessive
        A1 | C'est ___ frère. (my) | It is my brother. | mon
        A1 | C'est ___ sœur. (my) | It is my sister. | ma
        A1 | Où sont ___ clés ? (your, informal) | Where are your keys? | tes
        A1 | Il aime ___ mère. (his) | He loves his mother. | sa | It agrees with mère, not with him.
        A1 | Voici ___ maison. (our) | Here is our house. | notre
        A1 | ___ enfants sont petits. (their) | Their children are small. | leurs
        A2 | C'est ___ amie Julie. (my) | It is my friend Julie. | mon | Mon before a feminine vowel sound.
        A2 | Donnez-moi ___ adresse. (your, formal) | Give me your address. | votre
        B1 | Ce livre est ___. (mine) | This book is mine. | le mien
        B1 | Ta voiture est plus rapide que ___. (mine) | Your car is faster than mine. | la mienne
        B1 | Mes parents et ___ sont amis. (yours, informal) | My parents and yours are friends. | les tiens
        B2 | Notre maison est plus petite que ___. (theirs) | Our house is smaller than theirs. | la leur
        # This and that :: Fill in the blank
        A1 | ___ livre est intéressant. (this) | This book is interesting. | ce
        A1 | ___ robe est belle. (this) | This dress is beautiful. | cette
        A1 | ___ chaussures sont chères. (these) | These shoes are expensive. | ces
        A2 | ___ homme est mon père. (this) | This man is my father. | cet | Before a masculine vowel sound: cet.
        A2 | ___ hôtel est complet. (this) | This hotel is full. | cet
        B1 | Quelle robe ? ___-ci. (this one) | Which dress? This one. | celle
        B1 | Ce sac et ___ de Marie (the one) | This bag and Marie's | celui
        B1 | ___ qui travaillent réussissent. (those, masc.) | Those who work succeed. | ceux
        # Negation :: Make the sentence negative, using the words in brackets
        A1 | Je parle anglais. (ne … pas) | I do not speak English. | Je ne parle pas anglais.
        A1 | Il aime le café. (ne … pas) | He does not like coffee. | Il n'aime pas le café.
        A1 | C'est difficile. (ne … pas) | It is not difficult. | Ce n'est pas difficile.
        A2 | Il fume. (ne … jamais) | He never smokes. | Il ne fume jamais.
        A2 | J'habite à Paris. (ne … plus) | I no longer live in Paris. | Je n'habite plus à Paris.
        A2 | J'ai mangé. (ne … pas) | I have not eaten. | Je n'ai pas mangé. | Ne and pas go around the auxiliary.
        A2 | Elle est partie. (ne … pas) | She has not left. | Elle n'est pas partie.
        A2 | J'ai un chien. (ne … pas) | I do not have a dog. | Je n'ai pas de chien. | un becomes de.
        B1 | Je vois quelque chose. (ne … rien) | I see nothing. | Je ne vois rien.
        B1 | J'ai vu quelqu'un. (ne … personne) | I did not see anyone. | Je n'ai vu personne. | Personne follows the participle.
        B1 | Il a dix euros. (ne … que) | He only has ten euros. | Il n'a que dix euros.
        B1 | Quelqu'un est venu. (personne ne) | Nobody came. | Personne n'est venu.
        B2 | Il boit du thé et du café. (ne … ni … ni) | He drinks neither tea nor coffee. | Il ne boit ni thé ni café.
        B2 | J'ai une idée. (ne … aucune) | I have no idea. | Je n'ai aucune idée.
        # Question words :: Fill in the question word
        A1 | ___ tu t'appelles ? (how) | What is your name? | comment
        A1 | ___ habites-tu ? (where) | Where do you live? | !où | Où with an accent means where.
        A1 | ___ est ton anniversaire ? (when) | When is your birthday? | quand
        A1 | ___ tu pleures ? (why) | Why are you crying? | pourquoi
        A1 | C'est ___ ? (how much) | How much is it? | combien
        A1 | ___ est-ce ? (who) | Who is it? | qui
        A1 | ___ heure est-il ? (what) | What time is it? | quelle
        A2 | ___ sont tes livres préférés ? (which) | Which are your favourite books? | quels
        A2 | ___ tu fais ce soir ? (what) | What are you doing tonight? | qu'est-ce que
        B1 | ___ se passe ici ? (what) | What is happening here? | qu'est-ce qui | It is the subject, so qui.
        B1 | De ces deux films, ___ préfères-tu ? (which one) | Of these two films, which do you prefer? | lequel
        B1 | De ___ parles-tu ? (what) | What are you talking about? | quoi
        # Asking questions :: Turn it into a question with est-ce que
        A1 | Tu parles français. | Do you speak French? | Est-ce que tu parles français ?
        A1 | Il aime le chocolat. | Does he like chocolate? | Est-ce qu'il aime le chocolat ?
        A2 | Vous avez fini. | Have you finished? | Est-ce que vous avez fini ?
        A2 | Elle est arrivée. | Has she arrived? | Est-ce qu'elle est arrivée ?
        # Questions by inversion :: Turn it into a question by inversion
        A2 | Vous parlez anglais. | Do you speak English? | Parlez-vous anglais ?
        A2 | Tu veux un café. | Do you want a coffee? | Veux-tu un café ?
        B1 | Il a une voiture. | Does he have a car? | A-t-il une voiture ? | Add -t- between two vowels.
        B1 | Elle est partie. | Has she left? | Est-elle partie ?
        B1 | On mange ici. | Do we eat here? | Mange-t-on ici ?
        B2 | Paul habite à Lyon. | Does Paul live in Lyon? | Paul habite-t-il à Lyon ? | Keep the noun and add a pronoun.
        # Object pronouns :: Fill in the pronoun
        A2 | Je regarde le film. Je ___ regarde. | I am watching it. | le
        A2 | Elle aime la robe. Elle ___ aime. | She likes it. | l' | Before a vowel: l'.
        A2 | Tu vois les enfants ? Oui, je ___ vois. | Yes, I see them. | les
        A2 | Il parle à Marie. Il ___ parle. | He speaks to her. | lui | Parler à someone: lui.
        A2 | J'écris à mes parents. Je ___ écris. | I write to them. | leur | Écrire à several people: leur.
        A2 | Tu ___ entends ? (me) | Can you hear me? | m'
        B1 | Il me donne le livre. Il me ___ donne. | He gives it to me. | le | me, te, nous, vous come before le, la, les.
        B1 | Je donne la clé à Paul. Je ___ donne. (both pronouns) | I give it to him. | la lui | le, la, les come before lui, leur.
        B1 | La lettre ? Je l'ai ___. (écrire) | The letter? I wrote it. | écrite | The participle agrees with an object that comes before.
        B2 | Les fleurs qu'il a ___ (acheter) | The flowers he bought | !achetées | The participle agrees with an object that comes before.
        B2 | Donne-___. (it, masc., to me) | Give it to me. | le-moi / le moi
        # Stressed pronouns :: Fill in the pronoun
        A2 | C'est pour ___. (me) | It is for me. | moi
        A2 | Je viens avec ___. (you, informal) | I am coming with you. | toi
        A2 | Nous allons chez ___. (him) | We are going to his place. | lui
        A2 | Elles sont parties sans ___. (them, masc.) | They left without them. | eux
        # Y and en :: Y or en?
        A2 | Tu vas à Paris ? Oui, j'___ vais. | Yes, I am going there. | y | Y replaces à + a place.
        A2 | Tu veux du café ? Oui, j'___ veux. | Yes, I want some. | en | En replaces du, de la, des.
        A2 | Il a trois chats ? Oui, il ___ a trois. | Yes, he has three. | en | En stays with a number.
        B1 | Tu penses à ton examen ? Oui, j'___ pense. | Yes, I am thinking about it. | y | penser à a thing: y
        B1 | Tu as besoin de ce livre ? Oui, j'___ ai besoin. | Yes, I need it. | en | avoir besoin de: en
        B1 | Elle revient de Rome ? Oui, elle ___ revient. | Yes, she is coming back from there. | en | En replaces de + a place.
        B2 | Je m'___ occupe. (de cela) | I will take care of it. | en | s'occuper de: en
        B2 | Il faut s'___ habituer. (à cela) | One has to get used to it. | y | s'habituer à: y
        # Relative pronouns :: Qui, que, où, dont…
        A2 | L'homme ___ parle est mon oncle. | The man who is speaking is my uncle. | qui | Qui is the subject.
        A2 | Le film ___ je regarde est long. | The film I am watching is long. | que | Que is the object.
        A2 | La ville ___ j'habite est belle. | The city where I live is beautiful. | !où
        B1 | Le livre ___ je parle est ici. | The book I am talking about is here. | dont | parler de: dont
        B1 | Le jour ___ il est né | The day he was born | !où | Où also works for time.
        B1 | Dis-moi ___ tu veux. (what) | Tell me what you want. | ce que
        B1 | ___ est important, c'est la santé. (what) | What matters is health. | ce qui
        B2 | L'outil avec ___ je travaille | The tool I work with | lequel
        B2 | C'est ___ j'ai besoin. (what) | That is what I need. | ce dont | avoir besoin de: ce dont
        B2 | La réunion à ___ j'ai assisté | The meeting I attended | laquelle
        C1 | Les amis sur ___ je compte (plural, not qui) | The friends I rely on | lesquels
        C1 | Les projets ___ il pense (à) | The projects he is thinking about | auxquels
        # Comparisons :: Fill in the comparison
        A2 | Paul est ___ grand que Marc. (more) | Paul is taller than Marc. | plus
        A2 | Ce livre est ___ cher que l'autre. (less) | This book is less expensive than the other. | moins
        A2 | Elle est ___ intelligente que lui. (as) | She is as intelligent as him. | aussi
        A2 | Ce gâteau est ___ que l'autre. (better) | This cake is better than the other. | meilleur | bon becomes meilleur.
        B1 | Elle chante ___ que moi. (better) | She sings better than me. | mieux | bien becomes mieux.
        B1 | J'ai ___ travail que toi. (as much) | I have as much work as you. | autant de
        B1 | C'est ___ film de l'année. (the best) | It is the best film of the year. | le meilleur
        B1 | C'est la ville ___ belle du pays. (the most) | It is the most beautiful city in the country. | la plus
        B2 | C'est encore ___ qu'avant. (worse) | It is even worse than before. | pire
        B2 | Plus je lis, ___ j'apprends. (the more) | The more I read, the more I learn. | plus
        # If sentences :: Put the verb in the right form
        A2 | S'il fait beau, nous ___ (sortir, futur). | If the weather is nice, we will go out. | sortirons | si + présent, futur
        B1 | Si j'avais le temps, je ___ plus. (lire) | If I had time, I would read more. | lirais | si + imparfait, conditionnel
        B1 | Si tu ___ plus, tu réussirais. (travailler) | If you worked more, you would succeed. | travaillais | Never a conditional after si.
        B1 | Si nous étions riches, nous ___. (voyager) | If we were rich, we would travel. | voyagerions
        B2 | Si j'avais su, je ne ___ pas venu. (être) | If I had known, I would not have come. | serais | si + plus-que-parfait, conditionnel passé
        B2 | Si elle ___ étudié, elle aurait réussi. (avoir) | If she had studied, she would have passed. | avait
        # Indicative or subjunctive? :: Put the verb in the right form
        B1 | Il faut que tu ___. (venir) | You have to come. | viennes | il faut que + subjonctif
        B1 | Je pense qu'il ___ raison. (avoir) | I think he is right. | a | penser que + indicatif
        B1 | Je veux que vous ___ heureux. (être) | I want you to be happy. | soyez | vouloir que + subjonctif
        B1 | J'espère que tu ___ bien. (aller) | I hope you are well. | vas | espérer que + indicatif
        B2 | Bien qu'il ___ tard, je reste. (être) | Although it is late, I am staying. | soit | bien que + subjonctif
        B2 | Je ne crois pas qu'elle ___ venir. (pouvoir) | I do not think she can come. | puisse | A negative opinion takes the subjunctive.
        B2 | Appelle-moi avant que je ___. (partir) | Call me before I leave. | parte | avant que + subjonctif
        B2 | Après qu'il ___ mangé, il est sorti. (avoir) | After he had eaten, he went out. | a / eut | après que + indicatif
        C1 | C'est le seul qui ___ la vérité. (savoir) | He is the only one who knows the truth. | sache | After le seul qui, the subjunctive is usual.
        C1 | Quoi que tu ___, je t'aime. (dire) | Whatever you say, I love you. | dises | quoi que + subjonctif
        # Passé composé or imparfait? :: Put the verb in the right past tense
        A2 | Quand j'étais petit, je ___ au foot. (jouer) | When I was little, I used to play football. | jouais | A habit: imparfait.
        A2 | Hier, j'___ un film. (regarder) | Yesterday I watched a film. | !ai regardé | A single finished event: passé composé.
        A2 | Il ___ beau hier matin. (faire) | The weather was nice yesterday morning. | faisait | A description: imparfait.
        B1 | Je dormais quand le téléphone ___. (sonner) | I was sleeping when the phone rang. | !a sonné | The interruption: passé composé.
        B1 | Pendant qu'elle ___, il cuisinait. (lire) | While she was reading, he was cooking. | lisait | Two actions going on together: imparfait.
        B1 | Soudain, il ___ à pleuvoir. (commencer) | Suddenly it started to rain. | !a commencé | Soudain signals an event.
        # Connectors :: Fill in the connector
        A1 | J'aime le thé ___ le café. (and) | I like tea and coffee. | et
        A1 | Il est petit ___ fort. (but) | He is small but strong. | mais
        A1 | Thé ___ café ? (or) | Tea or coffee? | ou
        A1 | Je reste ici ___ il pleut. (because) | I am staying here because it is raining. | parce qu'
        A2 | Il pleut, ___ je reste ici. (so) | It is raining, so I am staying here. | donc / alors
        A2 | ___ je suis fatigué, je vais au lit. (since, as) | As I am tired, I am going to bed. | comme
        A2 | Je t'appelle ___ j'arrive. (when) | I will call you when I arrive. | quand / lorsque
        B1 | Il est riche ; ___, il n'est pas heureux. (however) | He is rich; however, he is not happy. | cependant / pourtant / toutefois
        B1 | Il parle fort ___ tout le monde entende. (so that) | He speaks loudly so that everyone can hear. | pour que / afin que
        B1 | Elle lit ___ il cuisine. (while) | She reads while he cooks. | pendant qu' / tandis qu'
        B2 | ___ il soit malade, il travaille. (although) | Although he is ill, he works. | bien qu' / quoiqu'
        B2 | Je viendrai ___ tu m'invites. (provided that) | I will come provided that you invite me. | à condition que / pourvu que
        B2 | ___, c'est trop cher ; de l'autre, c'est trop loin. (on the one hand) | On the one hand it is too expensive; on the other it is too far. | d'un côté
        C1 | ___ soit la difficulté, il persiste. (whatever) | Whatever the difficulty, he persists. | quelle que
        C1 | Il a échoué, ___ de travail. (for lack) | He failed for lack of work. | faute
        """, section: .grammar)
}

enum SentenceContent {
    /// Everything in Sentences: written for the app, then the Tatoeba ones.
    static let entries = written + TatoebaContent.entries

    /// `level | French | English | note | skills`
    static let written = ContentParser.translations("""
        # Everyday life
        A1 | Je m'appelle Marie et j'ai vingt ans. | My name is Marie and I am [twenty;20] [;years old]. / I am called Marie and I am [twenty;20] [;years old]. |  | Présent, Reflexive verbs
        A1 | J'habite à Paris avec ma famille. / Je vis à Paris avec ma famille. | I live in Paris with my family. |  | Présent
        A1 | Il fait froid aujourd'hui. / Aujourd'hui il fait froid. | It is cold today. / Today it is cold. / The weather is cold today. |  | Présent
        A1 | Je ne comprends pas. | I do not understand. / I don't get it. |  | Negation, Présent
        A1 | Tu aimes lire ? / Tu aimes la lecture ? / Tu aimes bien lire ? | Do you like to read? / Do you like reading? |  | Asking questions, Présent
        A1 | Tu parles anglais ? / Tu sais parler anglais ? | Do you speak English? / Can you speak English? |  | Asking questions, Présent
        A1 | Tu viens d'où ? / Tu es d'où ? | Where are you from? / Where do you come from? |  | Asking questions, Présent
        A1 | Qu'est-ce que tu fais dans la vie ? / Tu fais quoi dans la vie ? / Tu travailles dans quoi ? / Quel est ton métier ? / C'est quoi, ton métier ? | What do you do for a living? / What is your job? / What do you do? |  | Asking questions, Présent
        A1 | Qu'est-ce que tu aimes faire le week-end ? / Tu aimes faire quoi le week-end ? | What do you like to do on [weekends;the weekend]? / What do you like doing on [weekends;the weekend]? / What do you like doing at the weekend? |  | Asking questions, Présent
        A2 | Tu as déjà mangé ? / Tu as mangé ? | Have you eaten [already;yet;]? / Have you already eaten? / Did you eat [already;]? |  | Asking questions, Passé composé
        A2 | Qu'est-ce que tu as fait hier soir ? / Tu as fait quoi hier soir ? | What did you do last night? / What did you do yesterday evening? |  | Asking questions, Passé composé
        A2 | Tu veux venir avec nous ? / Tu veux nous accompagner ? / Ça te dit de venir avec nous ? | Do you want to come with us? / Would you like to come with us? |  | Asking questions, Object pronouns, Présent
        A1 | Mon frère est plus grand que moi. | My brother is taller than me. / My brother is taller than I am. / My brother is bigger than me. |  | Comparisons, Présent
        A1 | Le chat dort sur la chaise. | The cat is sleeping on the chair. / The cat sleeps on the chair. |  | Présent
        A1 | Nous avons deux enfants. / On a deux enfants. | We have [two;2] children. / We have [two;2] kids. |  | Présent
        A2 | Je me lève à sept heures tous les jours. / Tous les jours je me lève à sept heures. / Je me lève tous les jours à sept heures. / Je me lève à sept heures chaque jour. | I get up at [seven;7] [;o'clock] every day. / Every day I get up at [seven;7] [;o'clock]. |  | Reflexive verbs, Présent
        A2 | Hier, j'ai mangé avec mes amis. / J'ai mangé avec mes amis hier. / Hier, j'ai mangé avec mes amies. / J'ai mangé avec mes amies hier. | Yesterday I ate with my friends. / I ate with my friends yesterday. |  | Passé composé
        A2 | Quand j'étais petit, je jouais au foot. / Quand j'étais petite, je jouais au foot. / Quand j'étais petit, je jouais au football. / Quand j'étais petite, je jouais au football. / Quand j'étais enfant, je jouais au foot. / Quand j'étais enfant, je jouais au football. | When I was [little;young;small], I [used to play;played] [football;soccer]. |  | Imparfait, Connectors
        A2 | Elle s'est réveillée trop tard. | She woke up too late. |  | Passé composé, Reflexive verbs
        A2 | Tu dois te reposer. / Vous devez vous reposer. / Il faut te reposer. | You [must;have to;need to] rest. / You [must;have to;need to] get some rest. |  | Reflexive verbs, Présent
        B1 | J'habite ici depuis trois ans. / Je vis ici depuis trois ans. / Ça fait trois ans que j'habite ici. | I have [lived;been living] here for [three;3] years. |  | Prepositions: Time, Présent
        B1 | Si j'avais plus de temps, je lirais davantage. / Si j'avais plus de temps, je lirais plus. | If I had more time, I would read more. |  | If sentences, Conditionnel présent, Imparfait
        B1 | Il faut que je parte maintenant. / Je dois partir maintenant. / Il faut que j'y aille maintenant. | I [have to;must;need to] [leave;go] now. |  | Subjonctif présent
        B1 | Je me suis souvenu de son nom. / Je me suis souvenue de son nom. / Je me suis rappelé son nom. | I remembered [his;her] name. |  | Passé composé, Reflexive verbs
        B2 | Bien qu'il soit fatigué, il continue à travailler. / Bien qu'il soit fatigué, il continue de travailler. | Although he is tired, he [keeps working;continues to work;keeps on working;continues working]. / Even though he is tired, he [keeps working;continues to work;keeps on working;continues working]. |  | Subjonctif présent, Connectors
        B2 | Si j'avais su, je ne serais pas venu. / Si j'avais su, je ne serais pas venue. | If I had known, I would not have come. / Had I known, I would not have come. |  | If sentences, Conditionnel passé, Plus-que-parfait
        C1 | Il suffit que tu le dises pour qu'il vienne. / Il suffit que vous le disiez pour qu'il vienne. | You only have to say it for him to come. / You just have to say it for him to come. / You only need to say it for him to come. |  | Subjonctif présent, Object pronouns
        C1 | À peine était-il arrivé qu'il voulait déjà repartir. / Il était à peine arrivé qu'il voulait déjà repartir. | He had [barely;hardly;scarcely] arrived [when;before] he already wanted to leave [again;]. / [Barely;Hardly;Scarcely] had he arrived when he already wanted to leave [again;]. | After "à peine" at the start, the subject and verb change places. | Plus-que-parfait, Imparfait
        C1 | Où que tu ailles, je te retrouverai. / Où que vous alliez, je vous retrouverai. | Wherever you go, I will find you. |  | Subjonctif présent, Futur simple, Object pronouns
        C1 | Si seulement tu m'avais écouté ! / Si seulement tu m'avais écoutée ! / Si seulement vous m'aviez écouté ! / Si seulement vous m'aviez écoutée ! | If only you had listened to me! |  | Plus-que-parfait, Object pronouns, Connectors
        C1 | Je m'en serais voulu de ne pas t'avoir prévenu. / Je m'en serais voulu de ne pas t'avoir prévenue. / Je m'en serais voulu de ne pas vous avoir prévenu. / Je m'en serais voulu de ne pas vous avoir prévenus. | I would have [blamed myself;been angry with myself] for not [warning;telling] you. / I would have [blamed myself;been angry with myself] for not having [warned;told] you. | S'en vouloir: to blame oneself. | Conditionnel passé, Y and en, Reflexive verbs
        # Food and going out
        A1 | Je voudrais un café, s'il vous plaît. / J'aimerais un café, s'il vous plaît. | I would like a coffee, please. |  | Conditionnel présent
        A1 | Elle ne mange pas de viande. | She does not eat meat. / She is not eating meat. |  | Negation, Présent
        A1 | L'addition, s'il vous plaît. | The bill, please. / The check, please. / Can I have the bill, please. |  | Articles
        A2 | Nous allons dîner au restaurant ce soir. / Ce soir, nous allons dîner au restaurant. / On va dîner au restaurant ce soir. / Nous allons manger au restaurant ce soir. | We are going to [have dinner;eat;dine] at [the;a] restaurant [tonight;this evening]. / [Tonight;This evening] we are going to [have dinner;eat;dine] at [the;a] restaurant. |  | Futur proche
        A2 | Est-ce qu'il reste du pain ? / Il reste du pain ? / Reste-t-il du pain ? | Is there any bread left? / Is there bread left? / Is there some bread left? |  | Asking questions, Présent
        B1 | Le restaurant dont je t'ai parlé est fermé. / Le restaurant dont je vous ai parlé est fermé. | The restaurant [;that;which] I told you about is closed. / The restaurant I talked to you about is closed. |  | Relative pronouns, Passé composé
        # Travel
        A1 | Où est la gare ? / Où se trouve la gare ? | Where is the [;train;railway] station? |  | Question words, Présent
        A1 | Je vais à la plage en voiture. | I am going to the beach by car. / I go to the beach by car. |  | Présent
        A2 | Le train part dans dix minutes. | The train [leaves;is leaving] in [ten;10] minutes. |  | Présent, Prepositions: Time
        A2 | J'ai perdu mon passeport. | I [;have] lost my passport. |  | Passé composé
        A2 | Nous sommes allés en France l'été dernier. / Nous sommes allées en France l'été dernier. / On est allés en France l'été dernier. / L'été dernier, nous sommes allés en France. | We went to France last summer. / Last summer we went to France. |  | Passé composé, Verbs with être
        B1 | Il y avait tellement de monde que nous sommes partis. / Il y avait tellement de monde que nous sommes parties. / Il y avait tant de monde que nous sommes partis. / Il y avait tellement de monde qu'on est partis. | There were so many people [that;] we left. / It was so crowded [that;] we left. |  | Imparfait, Passé composé
        B1 | Quand tu arriveras, appelle-moi. / Appelle-moi quand tu arriveras. / Quand vous arriverez, appelez-moi. / Appelez-moi quand vous arriverez. | When you arrive, call me. / Call me when you arrive. / When you get there, call me. / Call me when you get there. | French uses the future after quand here. | Futur simple, Impératif, Connectors
        B2 | Le vol a été annulé à cause de la grève. | The flight [was;has been] cancelled because of the strike. / The flight [was;has been] canceled because of the strike. / The flight [was;has been] cancelled due to the strike. |  | Passé composé
        C1 | Quand bien même il pleuvrait, nous partirions. / Même s'il pleuvait, nous partirions. / Quand bien même il pleuvrait, on partirait. / Même s'il pleuvait, on partirait. | Even if it [rained;were raining;was raining], we would [leave;go]. |  | Conditionnel présent, Connectors
        C1 | Nous serions arrivés à temps si le train n'avait pas eu de retard. / Nous serions arrivées à temps si le train n'avait pas eu de retard. / On serait arrivés à temps si le train n'avait pas eu de retard. / Si le train n'avait pas eu de retard, nous serions arrivés à temps. | We would have arrived [on time;in time] if the train had not been [late;delayed]. |  | If sentences, Conditionnel passé, Plus-que-parfait
        C1 | Partons de bonne heure de peur que la route ne soit bloquée. / Partons tôt de peur que la route ne soit bloquée. / Partons de bonne heure de peur que la route soit bloquée. / Partons tôt de peur que la route soit bloquée. | Let's leave early [for fear that;in case] the road is blocked. / Let's leave early for fear that the road may be blocked. | The "ne" after "de peur que" is not a negation. | Subjonctif présent, Impératif, Connectors
        C1 | Une fois que vous aurez traversé le pont, tournez à gauche. / Une fois que tu auras traversé le pont, tourne à gauche. | Once you have crossed the bridge, turn left. / Once you've crossed the bridge, turn left. |  | Futur antérieur, Impératif
        # Work and study
        A1 | Je travaille du lundi au vendredi. / Je travaille de lundi à vendredi. | I work from Monday to Friday. / I work Monday to Friday. |  | Présent
        A2 | J'apprends le français depuis deux mois. | I have been learning French for [two;2] months. |  | Prepositions: Time, Présent
        A2 | Elle a commencé un nouveau travail. | She [;has] started a new job. / She began a new job. |  | Passé composé
        B1 | Je lui ai demandé de m'aider. | I asked [him;her] to help me. |  | Object pronouns, Passé composé
        B1 | Elle m'a dit qu'elle était en retard. | She told me [;that] she was late. |  | Passé composé, Imparfait, Object pronouns
        B2 | Il aurait dû prévenir ses collègues. / Il aurait dû avertir ses collègues. | He should have [warned;told;informed] his colleagues. / He should have [warned;told;informed] his coworkers. |  | Conditionnel passé
        B2 | J'aurai terminé le rapport avant demain. / J'aurai fini le rapport avant demain. | I will have finished the report [before;by] tomorrow. |  | Futur antérieur
        C1 | Il est grand temps que nous prenions une décision. / Il est grand temps qu'on prenne une décision. / Il est grand temps que nous prenions la décision. | It is high time we [made;make;took] a decision. / It is high time that we [made;make;took] a decision. |  | Subjonctif présent
        C1 | Elle travaille d'autant plus qu'elle veut réussir. | She works all the more because she wants to succeed. / She is working all the more because she wants to succeed. / She works all the harder because she wants to succeed. |  | Comparisons, Présent
        C1 | Faute de temps, je n'ai pas pu terminer le rapport. / Faute de temps, je n'ai pas pu finir le rapport. / Je n'ai pas pu terminer le rapport, faute de temps. | [For;Due to a;Through] lack of time, I [could not;was not able to;was unable to] finish the report. / I [could not;was not able to] finish the report [for;due to a] lack of time. |  | Passé composé, Negation
        C1 | Le projet auquel nous avons consacré deux ans vient d'être annulé. / Le projet auquel on a consacré deux ans vient d'être annulé. | The project [;that;which] we devoted two years to has just been [cancelled;canceled]. / The project to which we devoted two years has just been [cancelled;canceled]. |  | Relative pronouns, Passé récent, Passé composé
        C1 | Non seulement il est en retard, mais encore il se plaint. / Non seulement il est en retard, mais en plus il se plaint. / Non seulement il est en retard, mais il se plaint aussi. | Not only is he late, but he [also complains;is also complaining;complains too]. / Not only is he late, he also complains. |  | Connectors, Reflexive verbs, Présent
        C1 | Quelle que soit votre décision, nous la respecterons. / Quelle que soit ta décision, nous la respecterons. / Quelle que soit votre décision, on la respectera. | Whatever your decision [is;may be;], we will respect it. / Whatever you decide, we will respect it. |  | Subjonctif présent, Futur simple, Object pronouns
        # Opinions
        A2 | Je pense que tu as raison. / Je pense que vous avez raison. / Je crois que tu as raison. / Je crois que vous avez raison. | I think [;that] you are right. / I believe [;that] you are right. |  | Présent
        B1 | Je ne suis pas d'accord avec toi. / Je ne suis pas d'accord avec vous. | I [do not agree;disagree] with you. / I am not in agreement with you. |  | Negation, Stressed pronouns
        B1 | Ce qui m'intéresse, c'est l'histoire. | What interests me is history. / What I am interested in is history. |  | Relative pronouns, Présent
        B2 | Plus on attend, plus ce sera difficile. / Plus nous attendons, plus ce sera difficile. / Plus on attendra, plus ce sera difficile. | The longer we wait, the [harder;more difficult] it will be. / The more we wait, the [harder;more difficult] it will be. |  | Comparisons, Futur simple
        B2 | Je doute qu'il puisse le faire. / Je doute qu'il puisse faire cela. | I doubt [;that] he can do it. / I doubt he is able to do it. |  | Subjonctif présent
        C1 | Quoi qu'il en soit, la décision est prise. / Quoi qu'il en soit, la décision a été prise. | Be that as it may, the decision [has been;is] made. / In any case, the decision [has been;is] made. / Whatever the case may be, the decision [has been;is] made. |  | Subjonctif présent
        C1 | Encore faut-il qu'il accepte. | He still has to accept. / He still has to agree. / Provided, of course, that he accepts. |  | Subjonctif présent
        C1 | Il n'en reste pas moins que le problème persiste. | The fact remains that the problem persists. / Nevertheless, the problem persists. / Nonetheless, the problem persists. |  | Negation, Y and en
        C1 | Force est de constater que rien n'a changé. | [One;We] must admit that nothing has changed. / It must be [said;admitted;noted] that nothing has changed. / [One;We] [has to;have to] admit that nothing has changed. |  | Passé composé, Negation
        C1 | Ce n'est pas tant le prix que la qualité qui compte. / Ce n'est pas tant le prix que la qualité qui importe. | It is not so much the price as the quality that [matters;counts]. |  | Comparisons, Relative pronouns
        C1 | Loin de résoudre le problème, cette loi l'aggrave. / Loin de résoudre le problème, cette loi le rend pire. | Far from solving the problem, this law makes it worse. / Far from resolving the problem, this law makes it worse. |  | Object pronouns, Présent
        C1 | Il se peut qu'elle ait raison. / Il est possible qu'elle ait raison. / Il se pourrait qu'elle ait raison. | She may be right. / She might be right. / It may be that she is right. / It is possible that she is right. |  | Subjonctif présent
        C1 | On a beau lui expliquer, il ne comprend pas. / Nous avons beau lui expliquer, il ne comprend pas. | [However much;No matter how much] we explain it to him, he does not understand. / No matter how many times we explain it to him, he does not understand. | Avoir beau faire: to do something in vain. | Object pronouns, Negation, Présent
        C1 | À supposer que ce soit vrai, qu'est-ce que cela change ? / À supposer que ce soit vrai, qu'est-ce que ça change ? / En supposant que ce soit vrai, qu'est-ce que ça change ? | [Supposing;Assuming] [that;] it is true, what does [it;that] change? / [Supposing;Assuming] [that;] it is true, what difference does it make? |  | Subjonctif présent, Asking questions
        C1 | C'est un sujet sur lequel les avis divergent. / C'est un sujet sur lequel les opinions divergent. | It is a [subject;topic] on which opinions differ. / It is a [subject;topic] opinions differ on. / This is a [subject;topic] on which opinions differ. |  | Relative pronouns, Présent
        # People and feelings
        C1 | Elle s'est tue de crainte qu'il ne se fâche. / Elle s'est tue de peur qu'il ne se fâche. / Elle s'est tue de peur qu'il se fâche. | She [kept quiet;stayed silent;kept silent;fell silent] for fear [;that] he would get angry. / She [kept quiet;stayed silent;kept silent] in case he got angry. |  | Subjonctif présent, Passé composé, Reflexive verbs
        C1 | Il fait semblant de ne pas s'en soucier. / Il fait semblant de ne pas s'en inquiéter. | He pretends not to care about it. / He is pretending not to care about it. / He pretends not to care. / He is pretending not to care. |  | Y and en, Negation
        C1 | Je regrette que nous nous soyons disputés. / Je regrette que nous nous soyons disputées. / Je regrette que l'on se soit disputés. | I am sorry [;that] we [argued;had an argument;fought;quarrelled;quarreled]. / I regret that we [argued;had an argument;fought]. | Subjonctif passé: soyons + disputés. | Reflexive verbs
        C1 | C'est grâce à elle que j'ai repris confiance en moi. | It is thanks to her that I [regained;got back] my [self-confidence;confidence]. / It is thanks to her that I [regained;have regained] confidence in myself. / Thanks to her, I [regained;got back] my [self-confidence;confidence]. |  | Stressed pronouns, Passé composé
        """, section: .sentences, areSentences: true)
}
