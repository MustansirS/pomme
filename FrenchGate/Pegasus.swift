import SwiftUI

/// Pictures from an asset catalog, placed in the same 100 × 100 square as the drawings.
enum PictureArt {
    /// Fits the picture inside `box`, standing on its lower edge.
    static func draw(_ name: String, _ context: GraphicsContext, in box: CGRect) {
        let picture = context.resolve(Image(name))
        guard picture.size.width > 0, picture.size.height > 0 else { return }
        let scale = min(box.width / picture.size.width, box.height / picture.size.height)
        let size = CGSize(width: picture.size.width * scale, height: picture.size.height * scale)
        context.draw(picture, in: CGRect(x: box.midX - size.width / 2, y: box.maxY - size.height, width: size.width, height: size.height))
    }
}

/// The mascot of Greek Myths. While Pegasus is away, Athena's owl dozes in its place.
enum PegasusArt {
    static func drawSitting(_ context: GraphicsContext, wake: Double, sparkle: Double = 0, breath: Double = 0) {
        if wake < 1 {
            var owl = context
            owl.opacity = 1 - max(wake, 0)
            owl.translateBy(x: 50, y: 99)
            owl.scaleBy(x: 1 - 0.008 * breath, y: 1 + 0.015 * breath)
            PictureArt.draw("owl", owl, in: CGRect(x: -40, y: -72, width: 80, height: 72))
        }
        guard wake > 0 else { return }
        var horse = context
        horse.opacity = min(wake, 1)
        for (i, spot) in [(10.0, 62.0, 6.0), (22, 80, 4.5), (6, 34, 4), (90, 72, 5), (82, 90, 4), (94, 12, 4.5)].enumerated() where sparkle > 0 {
            let r = spot.2 * sparkle * (0.8 + 0.2 * breath * (i.isMultiple(of: 2) ? 1 : -1))
            horse.fill(star(spot.0, spot.1, r), with: .color(Color(red: 0.93, green: 0.68, blue: 0.22)))
        }
        // It lands from the upper left as it wakes.
        horse.translateBy(x: 50 - 14 * (1 - wake), y: 50 - 14 * (1 - wake) + 1.2 * breath)
        horse.rotate(by: .degrees(1.2 * breath - 5 * sparkle))
        PictureArt.draw("pegasus", horse, in: CGRect(x: -45, y: -47, width: 90, height: 94))
    }

    /// Gallops through the air: up on its hind legs, then down.
    static func drawFlying(_ context: GraphicsContext, beat: Double) {
        var horse = context
        horse.translateBy(x: 50, y: 48 - 4 * beat)
        horse.rotate(by: .degrees(-7 * beat))
        PictureArt.draw("pegasus", horse, in: CGRect(x: -50, y: -52, width: 100, height: 104))
    }

    private static func star(_ x: Double, _ y: Double, _ r: Double) -> Path {
        Path { p in
            let middle = CGPoint(x: x, y: y)
            p.move(to: CGPoint(x: x, y: y - r))
            for tip in [CGPoint(x: x + r, y: y), CGPoint(x: x, y: y + r), CGPoint(x: x - r, y: y), CGPoint(x: x, y: y - r)] {
                p.addQuadCurve(to: tip, control: middle)
            }
        }
    }
}
