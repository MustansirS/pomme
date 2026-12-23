import Foundation

/// The themed vocabulary. Bracketed notes are hints, not part of the answer.
enum VocabularyContent {
    struct Topic {
        let name: String
        let level: Level
        let text: String
    }

    static let entries: [Entry] = (topics + MoreVocabulary.topics).flatMap { topic in
        PasteParser.parse(topic.text).compactMap(\.word).map {
            Entry(id: "word/\($0.french[0])", section: .vocabulary, topic: topic.name, level: topic.level,
                  content: .translation(french: $0.french, english: $0.english, isSentence: false))
        }
    }

    static let topics: [Topic] = [
        Topic(name: "Greetings and basics", level: .a1, text: """
            bonjour = hello / good morning
            bonsoir = good evening
            au revoir = goodbye
            merci = thank you / thanks
            s'il vous plaît = please (formal)
            oui = yes
            non = no
            pardon = sorry / pardon
            peut-être = maybe / perhaps
            aujourd'hui = today
            demain = tomorrow
            hier = yesterday
            maintenant = now
            toujours = always
            jamais = never
            souvent = often
            ici = here
            avec = with
            sans = without
            très = very
            """),
        Topic(name: "People and family", level: .a1, text: """
            l'homme = man
            la femme = woman / wife
            l'enfant = child
            le garçon = boy
            la fille = girl / daughter
            le bébé = baby
            la mère = mother
            le père = father
            le frère = brother
            la sœur = sister
            le fils = son
            le mari = husband
            la grand-mère = grandmother
            le grand-père = grandfather
            l'oncle = uncle
            la tante = aunt
            l'ami = friend (male)
            le voisin = neighbour (male) / neighbor (male)
            """),
        Topic(name: "Home", level: .a1, text: """
            la maison = house / home
            la chambre = bedroom
            la cuisine = kitchen
            la salle de bain = bathroom
            le jardin = garden
            la porte = door
            la fenêtre = window
            la clé / la clef = key
            la table = table
            la chaise = chair
            le lit = bed
            le miroir = mirror
            la lampe = lamp
            l'escalier = stairs / staircase
            le toit = roof
            le mur = wall
            le couteau = knife
            la fourchette = fork
            la cuillère / la cuiller = spoon
            l'assiette = plate
            """),
        Topic(name: "Food and drink", level: .a1, text: """
            le pain = bread
            le beurre = butter
            le fromage = cheese
            le lait = milk
            l'œuf = egg
            la viande = meat
            le poulet = chicken
            le poisson = fish
            le riz = rice
            la pomme = apple
            la pomme de terre = potato
            la fraise = strawberry
            le citron = lemon
            le légume = vegetable
            le sel = salt
            le sucre = sugar
            l'eau = water
            le café = coffee
            le thé = tea
            le vin = wine
            la bière = beer
            le petit-déjeuner / le petit déjeuner = breakfast
            """),
        Topic(name: "Town and travel", level: .a1, text: """
            la ville = city / town
            la rue = street
            la voiture = car / automobile
            le vélo = bike / bicycle
            le train = train
            l'avion = plane / airplane / aeroplane
            le bateau = boat
            la gare = train station / station
            l'aéroport = airport
            l'hôtel = hotel
            l'hôpital = hospital
            l'école = school
            l'église = church
            la banque = bank
            le magasin = shop / store
            la boulangerie = bakery
            le marché = market
            la bibliothèque = library
            le pont = bridge
            le billet = ticket
            la valise = suitcase
            """),
        Topic(name: "Nature and animals", level: .a2, text: """
            le soleil = sun
            la lune = moon
            l'étoile = star
            le ciel = sky
            la pluie = rain
            la neige = snow
            le vent = wind
            la mer = sea
            la plage = beach
            la montagne = mountain
            la forêt = forest
            l'arbre = tree
            la fleur = flower
            le chien = dog
            le chat = cat
            le cheval = horse
            la vache = cow
            l'oiseau = bird
            le lapin = rabbit
            le mouton = sheep
            """),
        Topic(name: "Body and health", level: .a2, text: """
            la tête = head
            les cheveux = hair
            l'œil = eye
            l'oreille = ear
            le nez = nose
            la bouche = mouth
            la dent = tooth
            le bras = arm
            la main = hand
            la jambe = leg
            le pied = foot
            le dos = back (body)
            le cœur = heart
            le médecin = doctor
            """),
        Topic(name: "Time and numbers", level: .a1, text: """
            le jour = day
            la nuit = night
            le matin = morning
            le soir = evening
            la semaine = week
            le mois = month
            l'heure = hour
            lundi = Monday
            samedi = Saturday
            dimanche = Sunday
            l'été = summer
            l'hiver = winter
            deux = two
            cinq = five
            sept = seven
            dix = ten
            vingt = twenty
            cent = hundred / one hundred
            """),
        Topic(name: "Describing things", level: .a1, text: """
            grand = big / tall / large
            petit = small / little / short
            bon = good
            mauvais = bad
            nouveau = new
            vieux = old
            jeune = young
            beau = beautiful / handsome
            chaud = hot / warm
            froid = cold
            facile = easy
            difficile = difficult / hard
            heureux = happy
            triste = sad
            fatigué = tired
            rapide = fast / quick
            cher = expensive / dear
            rouge = red
            bleu = blue
            vert = green
            jaune = yellow
            noir = black
            blanc = white
            """),
        Topic(name: "Clothes and shopping", level: .a2, text: """
            la chemise = shirt
            le pantalon = trousers / pants
            la robe = dress
            la jupe = skirt
            le manteau = coat
            les chaussures = shoes
            le chapeau = hat
            la ceinture = belt
            les lunettes = glasses
            la taille = size (clothes) / waist
            le prix = price
            les soldes = sales (reduced prices)
            la monnaie = change (coins)
            le reçu = receipt
            gratuit = free (no cost)
            bon marché = cheap / inexpensive
            """),
        Topic(name: "School and work", level: .a2, text: """
            le travail = work / job
            le bureau = office / desk
            la réunion = meeting
            le collègue = colleague (male) / coworker (male)
            le patron = boss (male)
            le métier = profession / trade
            l'entreprise = company / business
            le salaire = salary
            le devoir = homework / duty
            la leçon = lesson
            l'élève = pupil
            les vacances = holidays / vacation
            l'emploi du temps = timetable / schedule
            la note = grade / mark
            """),
        Topic(name: "Feelings", level: .a2, text: """
            content = pleased / glad
            en colère = angry
            inquiet = worried
            fier = proud
            déçu = disappointed
            surpris = surprised
            seul = alone / lonely
            calme = calm
            timide = shy
            la peur = fear
            la joie = joy
            l'amour = love
            """),
        Topic(name: "Environment", level: .b1, text: """
            le réchauffement climatique = global warming
            la pollution = pollution
            les déchets = waste / rubbish / garbage
            le recyclage = recycling
            l'énergie renouvelable = renewable energy
            la sécheresse = drought
            l'inondation = flood
            l'espèce menacée = endangered species
            durable = sustainable / lasting
            gaspiller = to waste
            polluer = to pollute
            sauvegarder = to safeguard / to save (a file)
            """),
        Topic(name: "Media and technology", level: .b1, text: """
            l'écran = screen
            le clavier = keyboard
            le logiciel = software
            le mot de passe = password
            le réseau social = social network
            télécharger = to download
            le journal = newspaper / diary
            les informations = news / information
            l'émission = programme (TV) / show (TV)
            la publicité = advertising / advertisement
            en ligne = online
            la panne = breakdown (machine)
            """),
        Topic(name: "Relationships and character", level: .b1, text: """
            l'amitié = friendship
            la confiance = trust / confidence
            la dispute = argument (quarrel) / quarrel
            le mensonge = lie (untruth)
            le conseil = advice / piece of advice
            fidèle = faithful / loyal
            têtu = stubborn
            bavard = talkative / chatty
            égoïste = selfish
            généreux = generous
            s'entendre bien = to get on well / to get along well
            le comportement = behaviour / behavior
            """),
        Topic(name: "Society and politics", level: .b2, text: """
            le chômage = unemployment
            la grève = strike (work stoppage)
            l'impôt = tax
            la loi = law
            le droit de vote = right to vote
            l'inégalité = inequality
            la citoyenneté = citizenship
            le pouvoir d'achat = purchasing power
            la manifestation = demonstration / protest
            le sondage = opinion poll / survey
            le défi = challenge
            l'enjeu = what is at stake / issue
            """),
        Topic(name: "Ideas and arguments", level: .b2, text: """
            le point de vue = point of view
            la preuve = proof / evidence
            l'hypothèse = hypothesis
            le lien = link / connection
            souligner = to underline / to emphasise / to emphasize
            nier = to deny
            prétendre = to claim
            remettre en question = to call into question / to question
            l'inconvénient = disadvantage / drawback
            bouleverser = to turn upside down / to shatter
            davantage = more (formal)
            néanmoins = nevertheless
            """),
        Topic(name: "Shades of meaning", level: .c1, text: """
            l'aboutissement = culmination / outcome
            l'engouement = craze / enthusiasm
            la désinvolture = casualness / offhandedness
            le dépaysement = change of scenery
            épineux = thorny
            éphémère = ephemeral / short-lived
            désuet = outdated / old-fashioned
            la mise en abyme = story within a story
            pallier = to compensate for / to make up for
            étayer = to back up (an argument) / to support (an argument)
            d'emblée = from the outset / straight away
            à bon escient = wisely / advisedly
            """),
    ]
}
