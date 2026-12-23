import Foundation

/// One first attempt at an exercise, kept so that skills can be scored.
public struct AnswerRecord: Hashable, Sendable {
    public let exerciseID: String
    public let date: Date
    public let correct: Bool

    public init(exerciseID: String, date: Date, correct: Bool) {
        self.exerciseID = exerciseID
        self.date = date
        self.correct = correct
    }
}

/// How well the user knows one skill, such as "Imparfait" or "Regular -ir verbs".
public struct SkillScore: Hashable, Identifiable, Sendable {
    public enum Standing: Sendable { case weak, learning, strong, unknown }

    public let skill: String
    /// From 0 to 1, where recent answers count more.
    public let score: Double
    public let answers: Int
    public var id: String { skill }

    /// Too few answers say nothing either way.
    public var standing: Standing {
        if answers < 5 { return .unknown }
        if score < 0.7 { return .weak }
        return score >= 0.88 && answers >= 10 ? .strong : .learning
    }
}

public struct SkillReport: Sendable {
    /// Each further answer makes the earlier ones count this much less.
    static let fading = 0.9
    /// Every skill starts from a mild assumption, so one answer cannot swing it.
    static let startingScore = 0.75, startingWeight = 2.0
    /// A sentence uses several skills at once, so it says less about each.
    static let sentenceWeight = 0.5

    public let scores: [String: SkillScore]

    public init(answers: [AnswerRecord] = []) {
        self.init(answers: answers, skills: Catalog.skills(forExercise:))
    }

    init(answers: [AnswerRecord], skills: (String) -> [String]) {
        var tally: [String: (right: Double, weight: Double, count: Int)] = [:]
        for answer in answers.sorted(by: { $0.date < $1.date }) {
            let weight = answer.exerciseID.hasPrefix("sentence/") ? Self.sentenceWeight : 1
            for skill in skills(answer.exerciseID) {
                var t = tally[skill] ?? (0, 0, 0)
                t.right = t.right * Self.fading + (answer.correct ? weight : 0)
                t.weight = t.weight * Self.fading + weight
                t.count += 1
                tally[skill] = t
            }
        }
        scores = Dictionary(uniqueKeysWithValues: tally.map { skill, t in
            let score = (t.right + Self.startingScore * Self.startingWeight) / (t.weight + Self.startingWeight)
            return (skill, SkillScore(skill: skill, score: score, answers: t.count))
        })
    }

    public func standing(_ skill: String) -> SkillScore.Standing { scores[skill]?.standing ?? .unknown }

    /// Weakest first.
    public func skills(_ standing: SkillScore.Standing) -> [SkillScore] {
        scores.values.filter { $0.standing == standing }.sorted { ($0.score, $0.skill) < ($1.score, $1.skill) }
    }
}
