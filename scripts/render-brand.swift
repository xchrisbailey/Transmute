#!/usr/bin/env swift
// Renders Brand/wordmark-{mocha,latte,bedrock-light,bedrock-dark}.svg, outlined from Geist ExtraBold,
// and the product page's social card and icons in site/assets.
//
// The app icon is Apps/Shared/AppIcon.icon, an Icon Composer document; its master is
// the two SVG layers in Brand/icon. This script renders the icon's previews from them, and the
// page's icons and social card from the light preview.
// Usage: swift scripts/render-brand.swift   (from the repo root)

import AppKit
import CoreText

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let brand = root.appending(path: "Brand")

struct Theme {
    let name, title: String
    let letters, fill, ring, dot, underscore: NSColor
}

func hex(_ value: UInt32) -> NSColor {
    NSColor(
        srgbRed: CGFloat((value >> 16) & 0xFF) / 255,
        green: CGFloat((value >> 8) & 0xFF) / 255,
        blue: CGFloat(value & 0xFF) / 255,
        alpha: 1
    )
}

// Bedrock colours come from the site's copy of the pinned Bedrock design.css, so the
// wordmarks and the social card can't drift from the tokens the page uses.
let bedrockCSS = try! String(contentsOf: root.appending(path: "site/assets/bedrock/design.css"), encoding: .utf8)
func bedrock(_ token: String) -> NSColor {
    let key = "--bedrock-\(token): #"
    guard let range = bedrockCSS.range(of: key) else { fatalError("No \(token) in design.css") }
    let digits = bedrockCSS[range.upperBound...].prefix(6)
    guard digits.count == 6, let value = UInt32(digits, radix: 16) else { fatalError("\(token) isn't a hex colour") }
    return hex(value)
}

let mocha = Theme(
    name: "mocha", title: "Mocha", letters: hex(0xCDD6F4), fill: hex(0xCBA6F7),
    ring: hex(0xF5C2E7), dot: hex(0xB4BEFE), underscore: hex(0xFAB387))
let latte = Theme(
    name: "latte", title: "Latte", letters: hex(0x4C4F69), fill: hex(0x8839EF),
    ring: hex(0xEA76CB), dot: hex(0x7287FD), underscore: hex(0xFE640B))
// Letters `text`, the u and the dot `primary`, the ring and the underscore `accent`.
let bedrockLight = Theme(
    name: "bedrock-light", title: "Bedrock light", letters: bedrock("graphite-900"), fill: bedrock("indigo-600"),
    ring: bedrock("coral-500"), dot: bedrock("indigo-600"), underscore: bedrock("coral-500"))
let bedrockDark = Theme(
    name: "bedrock-dark", title: "Bedrock dark", letters: bedrock("graphite-50"), fill: bedrock("indigo-400"),
    ring: bedrock("coral-400"), dot: bedrock("indigo-400"), underscore: bedrock("coral-400"))

func svgPath(_ path: CGPath) -> String {
    var d = ""
    func f(_ v: CGFloat) -> String { String(format: "%.2f", v) }
    path.applyWithBlock { element in
        let p = element.pointee.points
        switch element.pointee.type {
        case .moveToPoint: d += "M\(f(p[0].x)) \(f(p[0].y))"
        case .addLineToPoint: d += "L\(f(p[0].x)) \(f(p[0].y))"
        case .addQuadCurveToPoint: d += "Q\(f(p[0].x)) \(f(p[0].y)) \(f(p[1].x)) \(f(p[1].y))"
        case .addCurveToPoint: d += "C\(f(p[0].x)) \(f(p[0].y)) \(f(p[1].x)) \(f(p[1].y)) \(f(p[2].x)) \(f(p[2].y))"
        case .closeSubpath: d += "Z"
        @unknown default: break
        }
    }
    return d
}

func registerFont(_ name: String) {
    let url = root.appending(path: "Resources/Fonts/\(name).otf")
    CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
}
registerFont("Geist-ExtraBold")
registerFont("Geist-Regular")
registerFont("GeistMono-Bold")

let fontSize: CGFloat = 100
let font = CTFontCreateWithName("Geist-ExtraBold" as CFString, fontSize, nil)
let mono = CTFontCreateWithName("GeistMono-Bold" as CFString, fontSize, nil)
let tracking = -0.045 * fontSize
let ascent = CTFontGetAscent(font)

struct Glyph { let char: Character; let path: CGPath; let box: CGRect }
var glyphs: [Glyph] = []
var penX: CGFloat = 0
for char in "transmute" {
    var unichar = Array(String(char).utf16)
    var glyph = CGGlyph()
    CTFontGetGlyphsForCharacters(font, &unichar, &glyph, 1)
    var advance = CGSize()
    CTFontGetAdvancesForGlyphs(font, .horizontal, &glyph, &advance, 1)
    // Flip into SVG space: y grows down, baseline at `ascent`.
    var transform = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: penX, ty: ascent)
    let path = CTFontCreatePathForGlyph(font, glyph, &transform)!
    glyphs.append(Glyph(char: char, path: path, box: path.boundingBoxOfPath))
    penX += advance.width + tracking
}

var underscoreGlyph = CGGlyph()
var underscoreChar = Array("_".utf16)
CTFontGetGlyphsForCharacters(mono, &underscoreChar, &underscoreGlyph, 1)
var underscoreTransform = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: penX + fontSize * 0.04, ty: ascent)
let underscore = CTFontCreatePathForGlyph(mono, underscoreGlyph, &underscoreTransform)!
let width = Int((underscore.boundingBoxOfPath.maxX + fontSize * 0.06).rounded(.up))
let height = Int((ascent + CTFontGetDescent(font)).rounded(.up))
let viewTop = -Int(fontSize * 0.3)

let u = glyphs.first { $0.char == "u" }!
let lastE = glyphs.last!
let fillTop = u.box.maxY - u.box.height / 3
let fillClip = CGRect(x: CGFloat(Int(u.box.minX) - 1), y: fillTop, width: CGFloat(Int(u.box.width) + 2), height: CGFloat(Int(u.box.height)))
let ringX = lastE.box.midX + fontSize * 0.12
let ringY = lastE.box.minY - fontSize * 0.16
let ringRadius = fontSize * 0.07
let ringWidth = fontSize * 0.035
let dotCenter = CGPoint(x: ringX + fontSize * 0.13, y: ringY - fontSize * 0.14)
let dotRadius = fontSize * 0.04

func css(_ color: NSColor) -> String {
    let c = color.usingColorSpace(.sRGB)!
    return String(format: "#%02x%02x%02x", Int(c.redComponent * 255), Int(c.greenComponent * 255), Int(c.blueComponent * 255))
}

for theme in [mocha, latte, bedrockLight, bedrockDark] {
    let letters = glyphs.map { svgPath($0.path) }.joined()
    let svg = """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 \(viewTop) \(width) \(height - viewTop)">
          <title>transmute wordmark (\(theme.title))</title>
          <defs>
            <clipPath id="u-fill"><rect x="\(Int(u.box.minX) - 1)" y="\(String(format: "%.2f", fillTop))" width="\(Int(u.box.width) + 2)" height="\(Int(u.box.height))"/></clipPath>
          </defs>
          <path d="\(letters)" fill="\(css(theme.letters))"/>
          <path d="\(svgPath(u.path))" fill="\(css(theme.fill))" clip-path="url(#u-fill)"/>
          <circle cx="\(String(format: "%.2f", ringX))" cy="\(String(format: "%.2f", ringY))" r="\(String(format: "%.2f", ringRadius))" fill="none" stroke="\(css(theme.ring))" stroke-width="\(String(format: "%.2f", ringWidth))"/>
          <circle cx="\(String(format: "%.2f", dotCenter.x))" cy="\(String(format: "%.2f", dotCenter.y))" r="\(String(format: "%.2f", dotRadius))" fill="\(css(theme.dot))"/>
          <path d="\(svgPath(underscore))" fill="\(css(theme.underscore))"/>
        </svg>

        """
    try! svg.write(to: brand.appending(path: "wordmark-\(theme.name).svg"), atomically: true, encoding: .utf8)
}

// The icon's previews: its layers on the bundle's default and dark fills, square and unmasked,
// before Icon Composer adds Liquid Glass and the platform's mask.
func renderIconPreview(fill: NSColor, to name: String) {
    let side = 1024
    let canvas = CGRect(x: 0, y: 0, width: side, height: side)
    let context = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(fill.cgColor)
    context.fill(canvas)
    context.interpolationQuality = .high
    // Back to front, as the bundle's groups stack: the bell, then the pour over it.
    for layer in ["bell", "pour"] {
        let svg = NSImage(contentsOf: brand.appending(path: "icon/\(layer).svg"))!
        var rect = canvas
        context.draw(svg.cgImage(forProposedRect: &rect, context: nil, hints: nil)!, in: canvas)
    }
    let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
    try! png.write(to: brand.appending(path: "icon/\(name)"))
}
// The same fills as Apps/Shared/AppIcon.icon/icon.json.
renderIconPreview(fill: bedrock("indigo-600"), to: "preview-light.png")
renderIconPreview(fill: bedrock("indigo-800"), to: "preview-dark.png")

// The social card: 1200×630, the light Bedrock look, headline left and the app icon right.
func renderSocialCard() {
    let size = CGSize(width: 1200, height: 630)
    let context = CGContext(
        data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(bedrock("paper-50").cgColor)
    context.fill(CGRect(origin: .zero, size: size))

    // The wordmark's paths are in SVG space (y down), so flip them into the context.
    let scale: CGFloat = 0.46
    let origin = CGPoint(x: 58, y: 52)
    context.saveGState()
    context.translateBy(x: origin.x, y: size.height - origin.y)
    context.scaleBy(x: scale, y: -scale)
    context.translateBy(x: 0, y: CGFloat(-viewTop))
    context.setFillColor(bedrockLight.letters.cgColor)
    for glyph in glyphs {
        context.addPath(glyph.path)
    }
    context.fillPath()
    context.saveGState()
    context.clip(to: fillClip)
    context.setFillColor(bedrockLight.fill.cgColor)
    context.addPath(u.path)
    context.fillPath()
    context.restoreGState()
    context.setStrokeColor(bedrockLight.ring.cgColor)
    context.setLineWidth(ringWidth)
    context.strokeEllipse(in: CGRect(x: ringX - ringRadius, y: ringY - ringRadius, width: ringRadius * 2, height: ringRadius * 2))
    context.setFillColor(bedrockLight.dot.cgColor)
    context.fillEllipse(in: CGRect(x: dotCenter.x - dotRadius, y: dotCenter.y - dotRadius, width: dotRadius * 2, height: dotRadius * 2))
    context.setFillColor(bedrockLight.underscore.cgColor)
    context.addPath(underscore)
    context.fillPath()
    context.restoreGState()

    func draw(_ text: String, font name: String, size fontSize: CGFloat, tracking: CGFloat, color: NSColor, baseline: CGFloat) {
        let font = CTFontCreateWithName(name as CFString, fontSize, nil)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color.cgColor, .kern: tracking * fontSize]
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        context.textPosition = CGPoint(x: 56, y: size.height - baseline)
        CTLineDraw(line, context)
    }
    draw("Make strength", font: "Geist-ExtraBold", size: 96, tracking: -0.045, color: bedrock("graphite-900"), baseline: 262)
    draw("a practice.", font: "Geist-ExtraBold", size: 96, tracking: -0.045, color: bedrock("graphite-900"), baseline: 362)
    // `text-muted` in the light appearance.
    draw("Native workout planner and logger.", font: "Geist-Regular", size: 30, tracking: 0, color: bedrock("slate-700"), baseline: 470)
    draw("iPhone, Apple Watch and Mac.", font: "Geist-Regular", size: 30, tracking: 0, color: bedrock("slate-700"), baseline: 512)

    // The icon as it sits on a Home Screen: the light preview in a rounded square.
    let icon = NSImage(contentsOf: brand.appending(path: "icon/preview-light.png"))!
    var iconRect = CGRect(x: 0, y: 0, width: 1024, height: 1024)
    let iconImage = icon.cgImage(forProposedRect: &iconRect, context: nil, hints: nil)!
    let frame = CGRect(x: 744, y: (size.height - 380) / 2, width: 380, height: 380)
    context.saveGState()
    context.addPath(CGPath(roundedRect: frame, cornerWidth: 86, cornerHeight: 86, transform: nil))
    context.clip()
    context.interpolationQuality = .high
    context.draw(iconImage, in: frame)
    context.restoreGState()

    let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
    try! png.write(to: root.appending(path: "site/static/assets/social.png"))
}
renderSocialCard()

// The favicon and Apple touch icon: the square light preview, scaled down as 8-bit PNGs. Square
// because iOS masks the touch icon itself, and small because the page loads the favicon on every visit.
func renderSiteIcon(_ side: Int, to name: String) {
    let preview = NSImage(contentsOf: brand.appending(path: "icon/preview-light.png"))!
    var rect = CGRect(x: 0, y: 0, width: 1024, height: 1024)
    let image = preview.cgImage(forProposedRect: &rect, context: nil, hints: nil)!
    let context = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
    let png = NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
    try! png.write(to: root.appending(path: "site/assets/\(name)"))
}
renderSiteIcon(64, to: "icon-64.png")
renderSiteIcon(180, to: "apple-touch-icon.png")

print("Rendered wordmarks, the icon previews, the social card and the page's icons.")
