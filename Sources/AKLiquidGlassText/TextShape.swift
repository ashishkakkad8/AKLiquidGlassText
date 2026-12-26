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
    var lineSpacing: CGFloat = 0

    /// Typographic size of all lines, using the widest line as the shape width.
    static func measure(
        _ text: String,
        fontSize: CGFloat,
        fontName: String?,
        lineSpacing: CGFloat = 0
    ) -> CGSize {
        let lines = makeLines(text, fontSize: fontSize, fontName: fontName)
        let widths = lines.map { line -> CGFloat in
            CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
        }
        let font = GlassFont.make(size: fontSize, postScriptName: fontName)
        let lineHeight = CGFloat(CTFontGetAscent(font) + CTFontGetDescent(font) + CTFontGetLeading(font))
        let totalHeight = lineHeight * CGFloat(lines.count) + lineSpacing * CGFloat(max(lines.count - 1, 0))

        return CGSize(
            width: ceil(widths.max() ?? 0),
            height: ceil(max(lineHeight, totalHeight))
        )
    }

    private static func makeLines(_ text: String, fontSize: CGFloat, fontName: String?) -> [CTLine] {
        let font = GlassFont.make(size: fontSize, postScriptName: fontName)
        return text.components(separatedBy: .newlines).map { line in
            let attributed = NSMutableAttributedString(string: line)
            if !line.isEmpty {
                attributed.addAttribute(
                    NSAttributedString.Key(kCTFontAttributeName as String),
                    value: font,
                    range: NSRange(location: 0, length: attributed.length)
                )
            }
            return CTLineCreateWithAttributedString(attributed)
        }
    }

    func path(in rect: CGRect) -> Path {
        let lines = Self.makeLines(text, fontSize: fontSize, fontName: fontName)
        let font = GlassFont.make(size: fontSize, postScriptName: fontName)
        let ascent = CGFloat(CTFontGetAscent(font))
        let descent = CGFloat(CTFontGetDescent(font))
        let leading = CGFloat(CTFontGetLeading(font))
        let lineHeight = ascent + descent + leading
        let lineAdvance = lineHeight + lineSpacing
        let totalHeight = lineHeight * CGFloat(lines.count)
            + lineSpacing * CGFloat(max(lines.count - 1, 0))
        let firstBaselineOffset = CGFloat(max(lines.count - 1, 0)) * lineAdvance
        let flipTranslationY = rect.midY - totalHeight / 2 + ascent + firstBaselineOffset

        let outline = CGMutablePath()
        for (lineIndex, line) in lines.enumerated() {
            let lineWidth = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
            let originX = rect.midX - lineWidth / 2
            let baselineOffset = CGFloat(lines.count - lineIndex - 1) * lineAdvance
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
                    outline.addPath(
                        glyphPath,
                        transform: CGAffineTransform(
                            translationX: originX + positions[index].x,
                            y: baselineOffset + positions[index].y
                        )
                    )
                }
            }
        }

        // Core Text uses a y-up coordinate system; flip and center the lines in the drawing rect.
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: flipTranslationY)
        return Path(outline).applying(flip)
    }
}
