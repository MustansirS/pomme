import Foundation

extension Exercise {
    /// The French to read aloud before an answer is given. `nil` when hearing it would give the answer away.
    public var questionToSay: String? {
        answerLanguage == .english ? Word.split(prompt).first : nil
    }

    /// The French to read aloud afterwards, as a whole phrase: "le chien" rather than "le".
    /// - Parameter verdict: a right answer is read back as given, when there were several to choose from.
    public func answerToSay(after verdict: Verdict? = nil) -> String {
        if let questionToSay { return questionToSay }
        guard prompt.contains("___"), !prompt.contains("→") else {
            // Verb forms are read with their pronoun, even if it was left out.
            guard id.hasPrefix("word/") || id.hasPrefix("sentence/") else { return accepted[0] }
            switch verdict {
            case let .correct(spelling, _): return spelling
            case let .wrong(answer, mistake) where mistake != .different || isSentence: return answer
            default: return accepted[0]
            }
        }
        // Some gaps are rightly left empty, and the user writes "rien" to say so.
        let filler = instruction.contains("\"rien\"") && accepted[0] == "rien" ? "" : accepted[0]
        return prompt
            .replacing(/\([^)]*\)/, with: "")
            .replacing("___", with: filler)
            .replacing(/' +/, with: "'")
            .replacing(/\ +/, with: " ")
            .replacing(/\ ([.,])/) { String($0.output.1) }
            .trimmingCharacters(in: .whitespaces)
    }
}
