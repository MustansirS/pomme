import XCTest
@testable import FrenchGateCore

final class SpokenTests: XCTestCase {
    func testSoundsTheSame() {
        for (heard, expected) in [
            ("ils parle", "Ils parlent."), ("tu parle", "tu parles"), ("j' écris", "j'écris"), ("j'écrit", "j'écris"), ("elle est allé", "Elle est allée."),
            ("ou est la gare", "Où est la gare ?"), ("nous avons manger", "Nous avons mangé."), ("vous parlé", "vous parlez"), ("les cheveu", "les cheveux"),
            ("est ce que tu aime lire", "Est-ce que tu aimes lire ?"), ("c'est bon", "ses bon"), ("ils parlaient", "il parlait"), ("ils ont", "Ils ont."),
            ("je mange du pin", "Je mange du pain."), ("vingt", "vin")] {
            XCTAssertTrue(Spoken.matches(heard, expected), "\(heard): \(Spoken.sound(heard)), \(expected): \(Spoken.sound(expected))")
        }
    }

    func testSoundsDifferent() {
        for (heard, expected) in [
            ("la livre", "le livre"), ("les livres", "le livre"), ("un", "une"), ("petit", "petite"), ("ils sont", "ils ont"), ("il parle", "il parlait"),
            ("nous parlons", "nous parlions"), ("je parle", "j'ai parlé"), ("elle aime le café", "Elle n'aime pas le café."), ("poisson", "poison"),
            ("vent", "vont"), ("dessert", "désert"), ("tu", "tout"), ("je veux", "je vais"), ("souvent", "sous"), ("grand", "grande"), ("l'ami", "les amis"),
            ("je suis allé au marché", "Je vais au marché."), ("un chien", "un chat")] {
            XCTAssertFalse(Spoken.matches(heard, expected), "\(heard): \(Spoken.sound(heard))")
        }
    }

    /// Saying everything as asked must score 20 of 20, and saying nothing 0.
    func testLines() {
        XCTAssertEqual(Spoken.lines.count, 20)
        XCTAssertEqual(Spoken.lines.filter(\.isTrick).count, 4)
        for line in Spoken.lines {
            XCTAssertTrue(line.isUnderstood(line.say), line.say)
            XCTAssertFalse(line.isUnderstood(" "), line.say)
        }
        XCTAssertFalse(Spoken.lines.first(where: \.isTrick)!.isUnderstood("le livre"), "a trick that slips through")
    }

    /// No word may lose all its sound, or anything would match it.
    func testEveryWordHasASound() {
        for word in Catalog.wordsToSort.flatMap({ Spoken.words($0.answers(in: .french)[0]) }) { XCTAssertFalse(Spoken.sound(word).isEmpty, word) }
    }
}
