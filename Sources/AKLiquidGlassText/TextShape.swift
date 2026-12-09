//
//  TextShape.swift
//  AKLiquidGlassText
//
//  Created by Ashish Kakkad on 09/12/26.
//  Copyright © 2026 Ashish Kakkad. All rights reserved.
//
import SwiftUI
import CoreText
#if canImport(UIKit)
import UIKit
#endif

internal enum GlassFont {
    /// Uses the requested installed font, falling back to the system font.
    static func make(size: CGFloat, postScriptName: String?) -> CTFont {
        if let postScriptName, !postScriptName.isEmpty {
            let custom = CTFontCreateWithName(postScriptName as CFString, size, nil)
            if CTFontCopyPostScriptName(custom) as String == postScriptName {
                return custom
            }
        }

        #if canImport(UIKit)
        let base = UIFont.systemFont(ofSize: size, weight: .black)
        let rounded = base.fontDescriptor.withDesign(.rounded).map {
            UIFont(descriptor: $0, size: size)
        } ?? base
        return CTFontCreateWithName(rounded.fontName as CFString, size, nil)
        #else
        return CTFontCreateUIFontForLanguage(.system, size, nil)
            ?? CTFontCreateWithName("Helvetica" as CFString, size, nil)
        #endif
    }
}

internal struct TextShape: Shape {
    var text: String
    var fontSize: CGFloat
    var fontName: String? = nil

    /// Typographic size of the text (width x ascent+descent).
    static func measure(_ text: String, fontSize: CGFloat, fontName: String?) -> CGSize {
        let line = makeLine(text, fontSize: fontSize, fontName: fontName)
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        let width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading)
        return CGSize(width: ceil(CGFloat(width)), height: ceil(ascent + descent))
    }

    private static func makeLine(_ text: String, fontSize: CGFloat, fontName: String?) -> CTLine {
        let font = GlassFont.make(size: fontSize, postScriptName: fontName)
        let attributed = NSMutableAttributedString(string: text)
        attributed.addAttribute(NSAttributedString.Key(kCTFontAttributeName as String), value: font, range: NSRange(location: 0, length: attributed.length))
        return CTLineCreateWithAttributedString(attributed)
    }

    func path(in rect: CGRect) -> Path {
        let line = Self.makeLine(text, fontSize: fontSize, fontName: fontName)
        var ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))

        let outline = CGMutablePath()
        let runs = (CTLineGetGlyphRuns(line) as? [CTRun]) ?? []
        for run in runs {
            let attributes = CTRunGetAttributes(run) as NSDictionary
            guard let fontValue = attributes[kCTFontAttributeName as String] else { continue }
            let runFont = fontValue as! CTFont

            let count = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: count)
            var positions = [CGPoint](repeating: .zero, count: count)
            CTRunGetGlyphs(run, CFRange(location: 0, length: count), &glyphs)
            CTRunGetPositions(run, CFRange(location: 0, length: count), &positions)

            for index in 0..<count {
                guard let glyphPath = CTFontCreatePathForGlyph(runFont, glyphs[index], nil) else { continue }
                outline.addPath(glyphPath,
                                transform: CGAffineTransform(translationX: positions[index].x,
                                                             y: positions[index].y))
            }
        }

        // Core Text is y-up with the baseline at 0. Flip and centre inside `rect`.
        let originX = rect.midX - width / 2
        let baselineY = rect.midY + (ascent - descent) / 2
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: originX, ty: baselineY)
        return Path(outline).applying(flip)
    }
}
