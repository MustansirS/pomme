import Foundation

enum PrepositionContent {
    static let entries = ContentParser.drills("""
        # Place :: Fill in the preposition
        A1 | Le chat est ___ la table. (on) | The cat is on the table. | sur
        A1 | Le chien est ___ la table. (under) | The dog is under the table. | sous
        A1 | Les clés sont ___ le sac. (in) | The keys are in the bag. | dans
        A1 | La voiture est ___ la maison. (in front of) | The car is in front of the house. | devant
        A1 | Le jardin est ___ la maison. (behind) | The garden is behind the house. | derrière
        A1 | La banque est ___ l'hôtel et la gare. (between) | The bank is between the hotel and the station. | entre
        A1 | Je suis ___ Marie. (at the home of) | I am at Marie's place. | chez
        A2 | L'école est ___ du parc. (next to) | The school is next to the park. | à côté
        A2 | Il habite ___ de la gare. (near) | He lives near the station. | près
        A2 | Nous habitons ___ du centre. (far) | We live far from the centre. | loin
        A2 | La pharmacie est ___ de la banque. (opposite) | The pharmacy is opposite the bank. | en face
        B1 | L'avion passe ___ des nuages. (above) | The plane passes above the clouds. | au-dessus / au dessus
        B1 | Il a marché ___ la forêt. (through) | He walked through the forest. | à travers
        B1 | Nous marchons ___ de la rivière. (along) | We are walking along the river. | le long
        # Cities and countries :: Fill in the preposition
        A1 | J'habite ___ Paris. | I live in Paris. | !à | Cities take à.
        A1 | Elle habite ___ France. | She lives in France. | en | Feminine countries take en.
        A1 | Il travaille ___ Canada. | He works in Canada. | au | Masculine countries take au.
        A1 | Nous allons ___ Espagne. | We are going to Spain. | en | Feminine countries take en.
        A2 | Ils vivent ___ États-Unis. | They live in the United States. | aux | Plural countries take aux.
        A2 | Je vais ___ Japon. | I am going to Japan. | au | Masculine countries take au.
        A2 | Elle vient ___ Portugal. | She comes from Portugal. | du | From a masculine country: du.
        A2 | Il vient ___ Italie. | He comes from Italy. | d' | From a feminine country: de or d'.
        A2 | Je viens ___ Suisse. | I come from Switzerland. | de | From a feminine country: de or d'.
        B1 | Nous arrivons ___ Pays-Bas. (from) | We are arriving from the Netherlands. | des | From a plural country: des.
        B1 | Il est né ___ Iran. (in) | He was born in Iran. | en | Masculine countries starting with a vowel take en.
        # À and de with le, la, les :: Fill in the blank
        A1 | Je vais ___ cinéma. (to the) | I am going to the cinema. | au | à + le = au
        A1 | Elle va ___ plage. (to the) | She is going to the beach. | à la | à + la stays à la
        A1 | Nous allons ___ école. (to the) | We are going to school. | à l' | Before a vowel: à l'
        A1 | Il parle ___ enfants. (to the) | He is speaking to the children. | aux | à + les = aux
        A1 | Je reviens ___ marché. (from the) | I am coming back from the market. | du | de + le = du
        A1 | C'est la porte ___ chambre. (of the) | It is the door of the bedroom. | de la | de + la stays de la
        A2 | Le prix ___ billets est élevé. (of the) | The price of the tickets is high. | des | de + les = des
        A2 | Il sort ___ hôtel. (from the) | He is coming out of the hotel. | de l' | Before a vowel: de l'
        A2 | Tu joues ___ tennis ? | Do you play tennis? | au | Jouer à a sport.
        A2 | Elle joue ___ guitare. | She plays the guitar. | de la | Jouer de an instrument.
        # Time :: Fill in the preposition
        A1 | Le train part ___ huit heures. (at) | The train leaves at eight o'clock. | !à
        A1 | Je travaille ___ lundi à vendredi. (from) | I work from Monday to Friday. | de / du
        A1 | Je prends un café ___ le travail. (before) | I have a coffee before work. | avant
        A1 | Nous sortons ___ le dîner. (after) | We go out after dinner. | après
        A2 | J'habite ici ___ cinq ans. (for, and still do) | I have lived here for five years. | depuis | Depuis with the present: it is still true.
        A2 | Il a dormi ___ dix heures. (for) | He slept for ten hours. | pendant | Pendant: a finished length of time.
        A2 | Je pars en vacances ___ deux jours. (in, from now) | I leave on holiday in two days. | dans | Dans: how long from now.
        B1 | J'ai lu ce livre ___ deux heures. (within) | I read this book in two hours. | en | En: how long something takes.
        B1 | Elle part à Londres ___ un an. (intended length) | She is leaving for London for a year. | pour | Pour: a planned length of time.
        B1 | Je t'attends ___ midi. (until) | I will wait for you until noon. | jusqu'à
        B2 | Je serai là ___ lundi. (from Monday onwards) | I will be there from Monday onwards. | dès / à partir de
        # Everyday uses :: Fill in the preposition
        A1 | Un café ___ sucre, s'il vous plaît. (without) | A coffee without sugar, please. | sans
        A1 | Je viens ___ ma sœur. (with) | I am coming with my sister. | avec
        A1 | C'est un cadeau ___ toi. (for) | It is a present for you. | pour
        A1 | Je vais au travail ___ bus. (by) | I go to work by bus. | en | En for vehicles you get inside.
        A2 | Je vais à l'école ___ pied. (on) | I go to school on foot. | !à
        A2 | Il est ___ colère. | He is angry. | en
        B1 | Il a réussi ___ toi. (thanks to) | He succeeded thanks to you. | grâce à
        B1 | Le match est annulé ___ la pluie. (because of) | The match is cancelled because of the rain. | à cause de
        B1 | Tout le monde est venu ___ Paul. (except) | Everyone came except Paul. | sauf
        B2 | ___ la pluie, nous sommes sortis. (despite) | Despite the rain, we went out. | malgré
        B2 | ___ de partir, il a pleuré. (instead) | Instead of leaving, he cried. | au lieu
        B2 | Il a agi ___ son père. (contrary to) | He acted contrary to his father. | contrairement à
        C1 | ___ de vos résultats, nous acceptons. (in view of) | In view of your results, we accept. | compte tenu / au vu
        C1 | Il a parlé ___ de tous. (on behalf of) | He spoke on behalf of everyone. | au nom
        # Verbs with à or de :: À, de, or nothing? Write "rien" for nothing
        A2 | Il commence ___ pleuvoir. | It is starting to rain. | !à | commencer à
        A2 | J'ai fini ___ travailler. | I have finished working. | de | finir de
        A2 | Tu veux ___ manger ? | Do you want to eat? | rien | vouloir takes the infinitive directly.
        A2 | J'ai besoin ___ dormir. | I need to sleep. | de | avoir besoin de
        B1 | Elle apprend ___ conduire. | She is learning to drive. | !à | apprendre à
        B1 | Il a oublié ___ fermer la porte. | He forgot to close the door. | de | oublier de
        B1 | Nous avons réussi ___ entrer. | We managed to get in. | !à | réussir à
        B1 | Je pense ___ toi. | I am thinking of you. | !à | penser à: to have in mind
        B1 | Elle rêve ___ voyager. | She dreams of travelling. | de | rêver de
        B1 | J'espère ___ te revoir. | I hope to see you again. | rien | espérer takes the infinitive directly.
        B2 | Il a refusé ___ répondre. | He refused to answer. | de | refuser de
        B2 | Je tiens ___ vous remercier. | I am keen to thank you. | !à | tenir à
        B2 | Elle a renoncé ___ partir. | She gave up on leaving. | !à | renoncer à
        B2 | Il se méfie ___ tout le monde. | He is wary of everyone. | de | se méfier de
        C1 | Cela consiste ___ tout vérifier. | It consists of checking everything. | !à | consister à
        """, section: .prepositions)
}

enum AdverbContent {
    static let entries = ContentParser.translations("""
        # Common adverbs
        A1 | bien | well
        A1 | mal | badly
        A1 | beaucoup | a lot / much / many
        A1 | peu | little / not much
        A1 | trop | too much / too / too many
        A1 | assez | enough / quite
        A1 | aussi | also / too (as well) / as well
        A1 | vite | quickly / fast
        A1 | parfois / quelquefois | sometimes
        A1 | là-bas | over there
        A2 | déjà | already
        A2 | encore | still / again / yet
        A2 | bientôt | soon
        A2 | tôt | early
        A2 | tard | late
        A2 | presque | almost / nearly
        A2 | surtout | especially / above all
        A2 | ensemble | together
        A2 | d'habitude | usually
        A2 | partout | everywhere
        A2 | enfin | finally / at last
        A2 | plutôt | rather
        B1 | ailleurs | elsewhere / somewhere else
        B1 | autrefois / jadis | in the past / formerly
        B1 | désormais / dorénavant | from now on
        B1 | auparavant | beforehand / previously
        B1 | environ | about (roughly) / approximately / around
        B1 | sans doute | probably / no doubt | Sans doute usually means "probably". For certainty, say sans aucun doute.
        B1 | soudain / tout à coup | suddenly
        B2 | d'ailleurs | besides / by the way
        B2 | notamment | in particular / notably
        B2 | quasiment | practically / almost entirely
        B2 | volontiers | gladly / willingly
        B2 | tant | so much / so many
        C1 | dûment | duly
        C1 | sciemment | knowingly
        C1 | naguère | not long ago
        """, section: .adverbs) + ContentParser.drills("""
        # Forming adverbs :: Turn the adjective into an adverb
        A2 | lent → ___ | slow → slowly | lentement | Feminine form + ment: lente, lentement.
        A2 | facile → ___ | easy → easily | facilement
        A2 | heureux → ___ | happy → happily, luckily | heureusement | heureuse, heureusement
        A2 | rapide → ___ | quick → quickly | rapidement
        A2 | vrai → ___ | true → truly, really | vraiment | After a vowel, add ment to the masculine.
        A2 | seul → ___ | only → only | seulement
        B1 | doux → ___ | soft → softly, gently | doucement | douce, doucement
        B1 | sérieux → ___ | serious → seriously | sérieusement
        B1 | récent → ___ | recent → recently | récemment | -ent becomes -emment.
        B1 | constant → ___ | constant → constantly | constamment | -ant becomes -amment.
        B1 | évident → ___ | obvious → obviously | évidemment
        B1 | gentil → ___ | kind → kindly | gentiment | Irregular.
        B1 | bon → ___ | good → well | bien | Irregular.
        B1 | mauvais → ___ | bad → badly | mal | Irregular.
        B1 | poli → ___ | polite → politely | poliment
        B2 | précis → ___ | precise → precisely | précisément | Irregular: é before ment.
        B2 | énorme → ___ | enormous → enormously | énormément | Irregular: é before ment.
        B2 | profond → ___ | deep → deeply | profondément | Irregular: é before ment.
        B2 | bref → ___ | brief → briefly | brièvement | Irregular.
        C1 | gai → ___ | cheerful → cheerfully | gaiement / gaîment
        C1 | assidu → ___ | diligent → diligently | assidûment / assidument
        # Placement :: Rewrite the sentence with the adverb in brackets
        A1 | Je mange. (bien) | I eat well. | Je mange bien.
        A1 | Il travaille. (beaucoup) | He works a lot. | Il travaille beaucoup.
        A2 | J'ai mangé. (bien) | I ate well. | J'ai bien mangé. | Short adverbs go between the auxiliary and the participle.
        A2 | Elle a fini. (déjà) | She has already finished. | Elle a déjà fini.
        A2 | Nous avons dormi. (mal) | We slept badly. | Nous avons mal dormi.
        B1 | Il a parlé. (lentement) | He spoke slowly. | Il a parlé lentement. | Longer -ment adverbs usually follow the participle.
        B1 | Je vais partir. (bientôt) | I am going to leave soon. | Je vais bientôt partir. / Je vais partir bientôt.
        B1 | Tu as compris ? (vraiment) | Did you really understand? | Tu as vraiment compris ?
        """, section: .adverbs)
}

/// Whether a French word means what it looks like in English.
public enum CognateKind: Sendable {
    case cognate, falseFriend
}

enum CognateContent {
    static let cognateTopic = "Cognates"
    static let falseFriendTopic = "Faux amis"

    static let entries = ContentParser.translations("""
        # Cognates
        A1 | la table | table
        A1 | l'animal | animal
        A1 | le restaurant | restaurant
        A1 | important | important
        A1 | la musique | music
        A1 | la famille | family
        A1 | différent | different
        A1 | l'hôtel | hotel
        A1 | possible | possible
        A1 | le problème | problem
        A2 | la nation | nation
        A2 | dangereux | dangerous | -eux in French is often -ous in English.
        A2 | la liberté | liberty / freedom | -té in French is often -ty in English.
        A2 | la qualité | quality | -té in French is often -ty in English.
        A2 | délicieux | delicious
        A2 | nécessaire | necessary | -aire in French is often -ary in English.
        A2 | l'université | university
        A2 | la forêt | forest | The circumflex often marks a lost s.
        A2 | l'île | island / isle | The circumflex often marks a lost s.
        A2 | visiter | to visit
        B1 | le développement | development
        B1 | la responsabilité | responsibility
        B1 | encourager | to encourage
        B1 | l'environnement | environment
        B1 | analyser | to analyse / to analyze
        B1 | étrange | strange | Initial é often matches an English s.
        B1 | l'épice | spice | Initial é often matches an English s.
        B2 | la conséquence | consequence
        B2 | rigoureux | rigorous
        B2 | l'efficacité | efficiency / effectiveness
        B2 | simultanément | simultaneously
        C1 | exhaustif | exhaustive
        C1 | corroborer | to corroborate
        # Faux amis
        A1 | la librairie | bookshop / bookstore | Not "library", which is la bibliothèque.
        A1 | le collège | middle school / secondary school | Not "college", which is l'université.
        A1 | la journée | day (the whole day) | Not "journey", which is le voyage.
        A1 | la monnaie | change (coins) / currency | Not "money", which is l'argent.
        A1 | rester | to stay | Not "to rest", which is se reposer.
        A1 | grand | big / tall | Not "grand", which is grandiose.
        A2 | actuellement | currently / at the moment / at present | Not "actually", which is en fait.
        A2 | assister à | to attend | Not "to assist", which is aider.
        A2 | la cave | cellar | Not "cave", which is la grotte.
        A2 | la chance | luck | Not "chance" in the sense of an opportunity, which is l'occasion.
        A2 | demander | to ask / to ask for | Not "to demand", which is exiger.
        A2 | attendre | to wait / to wait for | Not "to attend", which is assister à.
        A2 | blessé | injured / wounded / hurt | Not "blessed", which is béni.
        A2 | la location | rental / renting | Not "location", which is l'endroit.
        A2 | sympathique | nice / friendly / likeable | Not "sympathetic", which is compatissant.
        A2 | la lecture | reading | Not "lecture", which is la conférence or le cours.
        A2 | passer un examen | to take an exam / to sit an exam | Not "to pass an exam", which is réussir un examen.
        B1 | éventuellement | possibly | Not "eventually", which is finalement.
        B1 | sensible | sensitive | Not "sensible", which is raisonnable.
        B1 | décevoir | to disappoint | Not "to deceive", which is tromper.
        B1 | la déception | disappointment | Not "deception", which is la tromperie.
        B1 | le préservatif | condom | Not "preservative", which is le conservateur.
        B1 | large | wide / broad | Not "large", which is grand.
        B1 | l'histoire | story / history | One French word for both.
        B1 | la formation | training | Often not "formation".
        B1 | quitter | to leave (a person or place) / to leave | Not "to quit" a habit, which is arrêter.
        B1 | supporter | to put up with / to bear / to stand | Not usually "to support", which is soutenir.
        B2 | prétendre | to claim | Not "to pretend", which is faire semblant.
        B2 | achever | to finish / to complete | Not "to achieve", which is accomplir or réussir.
        B2 | l'issue | exit / way out / outcome | Not usually "issue", which is le problème.
        B2 | ignorer | to not know / to be unaware of | Usually not "to ignore", which is ne pas tenir compte de.
        B2 | le préjudice | harm / damage | Not "prejudice", which is le préjugé.
        B2 | la phrase | sentence | Not "phrase", which is l'expression.
        B2 | l'agenda | diary (for appointments) / planner | Not a meeting's agenda, which is l'ordre du jour.
        B2 | le stage | internship / training course | Not a theatre stage, which is la scène.
        C1 | versatile | fickle / changeable | Not "versatile", which is polyvalent.
        C1 | l'évidence | obviousness / obvious fact | Not legal "evidence", which is la preuve.
        C1 | le procès | trial | Not "process", which is le processus.
        C1 | résumer | to summarise / to summarize / to sum up | Not "to resume", which is reprendre.
        """, section: .cognates)
}
