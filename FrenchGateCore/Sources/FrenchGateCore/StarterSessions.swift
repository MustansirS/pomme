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
            SessionType(name: "All about nouns", section: .nouns),
            SessionType(name: "Le or la?", section: .nouns) { $0.topics = [NounContent.genderTopic] },
            SessionType(name: "All prepositions", section: .prepositions),
            SessionType(name: "All adverbs", section: .adverbs),
            SessionType(name: "Cognates and faux amis", section: .cognates) { $0.direction = .frenchToEnglish },
            SessionType(name: "Faux amis only", section: .cognates) {
                $0.direction = .frenchToEnglish
                $0.topics = [CognateContent.falseFriendTopic]
            },
            SessionType(name: "All grammar", section: .grammar),
            SessionType(name: "Into French", section: .sentences) { $0.wordCount = 5 },
            SessionType(name: "Into English", section: .sentences) { $0.wordCount = 5; $0.direction = .frenchToEnglish },
            SessionType(name: "A bit of everything", section: .mixed) { $0.direction = .mixed },
            weakSpots,
        ]
    }

    /// Always the same session, so it can be started from the progress screen.
    public static var weakSpots: SessionType {
        SessionType(name: "My weak spots", section: .mixed) {
            $0.id = UUID(uuidString: "5B0C1F6E-7C1D-4E57-9A59-2F1D0C8E7A11")!
            $0.direction = .mixed
            $0.focus = .weakSpots
        }
    }
}
