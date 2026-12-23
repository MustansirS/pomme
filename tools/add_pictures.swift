// Prepares downloaded pictures for the app: removes stray specks, trims the empty edges, shrinks them,
// adds a faint shadow so that white clothes show on light screens, and puts them in an asset catalog.
// Usage: swift tools/add_pictures.swift SOURCE_FOLDER CATALOG "file name=name in app=longest side" ...
// Add "=fill" to an item to paint small holes inside it white, for white clothes that were cut out too eagerly.
import AppKit

let arguments = CommandLine.arguments
guard arguments.count > 3 else { fatalError("Usage: add_pictures.swift SOURCE_FOLDER CATALOG \"file=name=size\" ...") }
let source = URL(fileURLWithPath: arguments[1]), catalog = URL(fileURLWithPath: arguments[2])

func canvas(_ width: Int, _ height: Int) -> CGContext {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .high
    return context
}

/// Paints white behind see-through spots that are small and closed in on all sides.
func fillHoles(_ pixels: UnsafeMutablePointer<UInt8>, _ w: Int, _ h: Int, smallerThan limit: Int) {
    var seen = [Bool](repeating: false, count: w * h)
    for start in 0..<(w * h) where !seen[start] && pixels[start * 4 + 3] < 250 {
        var stack = [start], spots: [Int] = []
        seen[start] = true
        while let spot = stack.popLast() {
            spots.append(spot)
            let x = spot % w, y = spot / w
            for (nx, ny) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)] where nx >= 0 && ny >= 0 && nx < w && ny < h {
                let next = ny * w + nx
                if !seen[next], pixels[next * 4 + 3] < 250 { seen[next] = true; stack.append(next) }
            }
        }
        guard spots.count < limit else { continue }
        for spot in spots {
            let missing = 255 - pixels[spot * 4 + 3]
            for channel in 0..<4 { pixels[spot * 4 + channel] = UInt8(min(255, Int(pixels[spot * 4 + channel]) + Int(missing))) }
        }
    }
}

/// Clears every separate blob smaller than 0.3% of the picture's largest one, and returns what is left, trimmed.
func cleaned(_ image: CGImage, fillsHoles: Bool) -> CGImage {
    let side = 1500.0, scale = min(1, side / Double(max(image.width, image.height)))
    let w = Int(Double(image.width) * scale), h = Int(Double(image.height) * scale), context = canvas(w, h)
    context.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    let pixels = context.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
    var label = [Int32](repeating: 0, count: w * h), areas = [0]
    for start in 0..<(w * h) where label[start] == 0 && pixels[start * 4 + 3] > 24 {
        let id = Int32(areas.count)
        var stack = [start], area = 0
        label[start] = id
        while let spot = stack.popLast() {
            area += 1
            let x = spot % w, y = spot / w
            for (nx, ny) in [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)] where nx >= 0 && ny >= 0 && nx < w && ny < h {
                let next = ny * w + nx
                if label[next] == 0, pixels[next * 4 + 3] > 24 { label[next] = id; stack.append(next) }
            }
        }
        areas.append(area)
    }
    let smallest = max(areas.max()! * 3 / 1000, 1)
    if fillsHoles { fillHoles(pixels, w, h, smallerThan: smallest) }
    var box = (left: w, top: h, right: 0, bottom: 0)
    for i in 0..<(w * h) {
        if pixels[i * 4 + 3] <= 24 || label[i] > 0 && areas[Int(label[i])] < smallest {
            for channel in 0..<4 { pixels[i * 4 + channel] = 0 }
        } else {
            box = (min(box.left, i % w), min(box.top, i / w), max(box.right, i % w), max(box.bottom, i / w))
        }
    }
    return context.makeImage()!.cropping(to: CGRect(x: box.left, y: box.top, width: box.right - box.left + 1, height: box.bottom - box.top + 1))!
}

for item in arguments[3...] {
    let parts = item.split(separator: "=").map(String.init)
    let (file, name, longest) = (parts[0], parts[1], Double(parts[2])!)
    guard let data = NSImage(contentsOf: source.appendingPathComponent(file + ".png")),
          let whole = data.representations.first.flatMap({ ($0 as? NSBitmapImageRep)?.cgImage }) else { fatalError("Cannot read \(file)") }
    let picture = cleaned(whole, fillsHoles: parts.count > 3)
    let margin = (longest * 0.02).rounded(.up), scale = (longest - 2 * margin) / Double(max(picture.width, picture.height))
    let size = CGSize(width: (Double(picture.width) * scale).rounded(), height: (Double(picture.height) * scale).rounded())
    let context = canvas(Int(size.width + 2 * margin), Int(size.height + 2 * margin))
    context.setShadow(offset: .zero, blur: margin * 1.2, color: CGColor(red: 0.12, green: 0.22, blue: 0.38, alpha: 0.55))
    context.draw(picture, in: CGRect(origin: CGPoint(x: margin, y: margin), size: size))
    let folder = catalog.appendingPathComponent(name + ".imageset")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name + ".png"))
    try #"{"images":[{"filename":"\#(name).png","idiom":"universal"}],"info":{"author":"xcode","version":1}}"#
        .write(to: folder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
    print(name, context.width, "×", context.height)
}
let info = catalog.appendingPathComponent("Contents.json")
if !FileManager.default.fileExists(atPath: info.path) {
    try #"{"info":{"author":"xcode","version":1}}"#.write(to: info, atomically: true, encoding: .utf8)
}
