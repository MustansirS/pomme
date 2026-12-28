import Foundation

extension SessionType {
    /// The sessions the app starts with. All of them can be changed or deleted.
    public static var starters: [SessionType] {
        [
            SessionType(name: "Standard"),
            SessionType(name: "Quick 5") { $0.wordCount = 5 },
            SessionType(name: "Hard 20") { $0.wordCount = 20; $0.direction = .mixed; $0.checking.strictAccents = true },
            SessionType(name: "Practice") { $0.unlocksApps = false },
            SessionType(name: "Conjugations", section: .verbs),
            SessionType(name: "Infinitives", section: .verbs) { $0.verbs.practice = [.infinitives] },
            SessionType(name: "Participles", section: .verbs) { $0.verbs.practice = [.pastParticiples, .presentParticiples] },
            verbLinks,
            SessionType(name: "All about nouns", section: .nouns),
            SessionType(name: "Le or la?", section: .nouns) { $0.topics = [NounContent.genderTopic] },
            SessionType(name: "All prepositions", section: .prepositions),
            SessionType(name: "All adverbs", section: .adverbs),
            SessionType(name: "Cognates and faux amis", section: .cognates) { $0.direction = .frenchToEnglish },
            cognatesOnly,
            SessionType(name: "Faux amis only", section: .cognates) {
                $0.direction = .frenchToEnglish
                $0.topics = [CognateContent.falseFriendTopic]
            },
            SessionType(name: "All grammar", section: .grammar),
            deOrDu,
            SessionType(name: "Into French", section: .sentences) { $0.wordCount = 5 },
            SessionType(name: "Into English", section: .sentences) { $0.wordCount = 5; $0.direction = .frenchToEnglish },
            SessionType(name: "A bit of everything", section: .mixed) { $0.direction = .mixed },
            weakSpots,
        ]
    }

    public static var verbLinks: SessionType {
        SessionType(name: "À, de or nothing?", section: .verbs) { $0.verbs.practice = [.links] }
    }

    public static var cognatesOnly: SessionType {
        SessionType(name: "Cognates only", section: .cognates) {
            $0.direction = .frenchToEnglish
            $0.topics = [CognateContent.cognateTopic]
        }
    }

    /// Whether a word is a cognate or a false friend, if this session practises them.
    public func cognateKind(of exercise: Exercise) -> CognateKind? {
        guard section == .cognates || section == .mixed && mixedSections.contains(.cognates) else { return nil }
        return Catalog.cognateKind(ofExercise: exercise.id)
    }

    /// Whether the user already knows which of the two is coming, because the session has only one of them.
    public var tellsCognateKind: Bool { section == .cognates && topics?.count == 1 }

    /// Always the same session, so it can be started from the progress screen.
    public static var weakSpots: SessionType {
        SessionType(name: "My weak spots", section: .mixed) {
            $0.id = UUID(uuidString: "5B0C1F6E-7C1D-4E57-9A59-2F1D0C8E7A11")!
            $0.direction = .mixed
            $0.focus = .weakSpots
        }
    }
}
