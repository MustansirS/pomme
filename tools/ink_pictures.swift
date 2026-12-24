// Makes the pictures for the Transhumans theme from Pablo Stanley's free drawings (CC0, https://www.transhumans.xyz):
// paints chosen white areas in one flat colour, trims and shrinks each drawing, and makes the app icons.
// Usage: swift tools/ink_pictures.swift FOLDER_WITH_PNGS [ANDROID_RES_FOLDER]     (run from the project's folder)
import AppKit

struct Picture {
    let file, name, catalog: String
    let color: Int
    /// A point in each area to paint, on a 1000 × 1000 grid.
    let areas: [(Int, Int)]
}

let cast = "FrenchGate/Ink.xcassets", mascots = "FrenchGate/Mascots.xcassets"
let pictures = [
    Picture(file: "chilly", name: "lookout", catalog: cast, color: 0xFFC928, areas: [(512, 449), (391, 549)]),
    Picture(file: "growth", name: "reader", catalog: cast, color: 0x86A8FF, areas: [(434, 563), (260, 884), (145, 869)]),
    Picture(file: "pacheco", name: "courier", catalog: cast, color: 0xFFC928, areas: [(322, 256), (249, 459)]),
    Picture(file: "groceries", name: "shopper", catalog: cast, color: 0xFF9A4D, areas: [(424, 437), (541, 933), (417, 226)]),
    Picture(file: "plants", name: "gardener", catalog: cast, color: 0x6CCB7A,
            areas: [(434, 366), (490, 441), (640, 132), (603, 143), (580, 166), (604, 204), (714, 200), (632, 335), (636, 374), (620, 412), (677, 462), (709, 462), (508, 226), (578, 395)]),
    Picture(file: "coffee", name: "sprinter", catalog: cast, color: 0xFF7FAE, areas: [(510, 378), (494, 470), (576, 300), (363, 429)]),
    Picture(file: "mask", name: "masked", catalog: cast, color: 0xB08CFF, areas: [(514, 99), (340, 335), (394, 359), (419, 260)]),
    Picture(file: "puppy", name: "friend", catalog: cast, color: 0x5CCDBB, areas: [(433, 565)]),
    Picture(file: "experiments", name: "tinkerers", catalog: cast, color: 0xC9E265, areas: [(271, 555), (284, 678), (442, 640), (446, 684), (575, 590), (573, 571)]),
    Picture(file: "entertainment", name: "caller", catalog: cast, color: 0x62CDF2, areas: [(374, 351), (363, 469), (368, 551), (636, 372), (602, 423), (625, 540), (319, 232)]),
    Picture(file: "roboto", name: "robo", catalog: mascots, color: 0xF4593A, areas: [(446, 328), (309, 465), (576, 113), (366, 829)]),
    Picture(file: "new-beginnings", name: "armchair", catalog: mascots, color: 0xF4593A, areas: [(630, 535), (439, 720), (277, 670)]),
]

guard CommandLine.arguments.count > 1 else { fatalError("Usage: ink_pictures.swift FOLDER_WITH_PNGS [ANDROID_RES_FOLDER]") }
let source = URL(fileURLWithPath: CommandLine.arguments[1])
let android = CommandLine.arguments.count > 2 ? URL(fileURLWithPath: CommandLine.arguments[2]).appendingPathComponent("drawable-nodpi") : nil

func canvas(_ width: Int, _ height: Int, isOpaque: Bool = false) -> CGContext {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: (isOpaque ? CGImageAlphaInfo.noneSkipLast : .premultipliedLast).rawValue)!
    context.interpolationQuality = .high
    return context
}

func load(_ file: String) -> CGImage {
    guard let image = NSImage(contentsOf: source.appendingPathComponent(file + ".png"))?.cgImage(forProposedRect: nil, context: nil, hints: nil) else { fatalError("Cannot read \(file)") }
    return image
}

func save(_ context: CGContext, _ place: URL) throws {
    try NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!.write(to: place)
}

/// Fills each area like a paint bucket, then trims the empty edges.
func painted(_ picture: Picture) -> CGImage {
    let n = 1000, context = canvas(n, n)
    context.draw(load(picture.file), in: CGRect(x: 0, y: 0, width: n, height: n))
    let pixels = context.data!.bindMemory(to: UInt8.self, capacity: n * n * 4)
    func isWhite(_ i: Int) -> Bool { pixels[i * 4 + 3] > 200 && pixels[i * 4] > 170 }
    var paint = [Bool](repeating: false, count: n * n)
    for area in picture.areas {
        // Starts from the nearest white spot, as the point may be on a line.
        var start: Int?, nearest = Int.max
        for dy in -14...14 { for dx in -14...14 {
            let x = area.0 + dx, y = area.1 + dy
            if (0..<n).contains(x), (0..<n).contains(y), isWhite(y * n + x), dx * dx + dy * dy < nearest { (nearest, start) = (dx * dx + dy * dy, y * n + x) }
        } }
        guard let start else { fatalError("\(picture.file): nothing to paint at \(area)") }
        var stack = [start]
        paint[start] = true
        while let spot = stack.popLast() {
            let x = spot % n, y = spot / n
            for (nx, ny) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)] where nx >= 0 && ny >= 0 && nx < n && ny < n && !paint[ny * n + nx] && isWhite(ny * n + nx) {
                paint[ny * n + nx] = true
                stack.append(ny * n + nx)
            }
        }
    }
    // Two pixels further, under the soft edges of the lines.
    for _ in 0..<2 {
        var wider = paint
        for y in 1..<n - 1 { for x in 1..<n - 1 where paint[y * n + x] { for step in [-1, 1, -n, n] where pixels[(y * n + x + step) * 4 + 3] > 200 { wider[y * n + x + step] = true } } }
        paint = wider
    }
    let color = [picture.color >> 16 & 255, picture.color >> 8 & 255, picture.color & 255]
    for i in 0..<n * n where paint[i] { for channel in 0..<3 { pixels[i * 4 + channel] = UInt8(Int(pixels[i * 4 + channel]) * color[channel] / 255) } }
    var box = (left: n, top: n, right: 0, bottom: 0)
    for i in 0..<n * n where pixels[i * 4 + 3] > 24 { box = (min(box.left, i % n), min(box.top, i / n), max(box.right, i % n), max(box.bottom, i / n)) }
    return context.makeImage()!.cropping(to: CGRect(x: box.left, y: box.top, width: box.right - box.left + 1, height: box.bottom - box.top + 1))!
}

/// The astronaut before a yellow sun. `zoom` leaves room for launchers that cut icons to a circle.
func icon(_ side: Int, zoom: Double) -> CGContext {
    let context = canvas(side, side, isOpaque: true), s = Double(side)
    context.setFillColor(CGColor(red: 0.957, green: 0.349, blue: 0.227, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: s, height: s))
    context.setFillColor(CGColor(red: 1, green: 0.788, blue: 0.157, alpha: 1))
    let sun = s * 0.80 * zoom
    context.fillEllipse(in: CGRect(x: (s - sun) / 2, y: (s - sun) / 2, width: sun, height: sun))
    let astronaut = s * 1.02 * zoom
    // Stands on the lower edge, which cuts the drawing off.
    context.draw(load("astro"), in: CGRect(x: (s - astronaut) / 2, y: zoom < 1 ? s * 0.02 : -s * 0.06, width: astronaut, height: astronaut))
    return context
}

let files = FileManager.default
for picture in pictures {
    let image = painted(picture), longest = 540.0, scale = longest / Double(max(image.width, image.height))
    let small = canvas(Int((Double(image.width) * scale).rounded()), Int((Double(image.height) * scale).rounded()))
    small.draw(image, in: CGRect(x: 0, y: 0, width: small.width, height: small.height))
    let folder = URL(fileURLWithPath: picture.catalog).appendingPathComponent(picture.name + ".imageset")
    try files.createDirectory(at: folder, withIntermediateDirectories: true)
    try save(small, folder.appendingPathComponent(picture.name + ".png"))
    try #"{"images":[{"filename":"\#(picture.name).png","idiom":"universal"}],"info":{"author":"xcode","version":1}}"#
        .write(to: folder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
    if let android { try save(small, android.appendingPathComponent(picture.name + ".png")) }
    print(picture.name, small.width, "×", small.height)
}
try #"{"info":{"author":"xcode","version":1}}"#.write(toFile: cast + "/Contents.json", atomically: true, encoding: .utf8)
let iconFolder = URL(fileURLWithPath: "FrenchGate/Assets.xcassets/AppIcon-Transhumans.appiconset")
try files.createDirectory(at: iconFolder, withIntermediateDirectories: true)
try save(icon(1024, zoom: 1), iconFolder.appendingPathComponent("icon.png"))
try #"{"images":[{"filename":"icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}"#
    .write(to: iconFolder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
if let android { try save(icon(432, zoom: 0.74), android.appendingPathComponent("icon_transhumans.png")) }
