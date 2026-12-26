//
//  AKLiquidGlassText.swift
//  AKLiquidGlassText
//
//  Created by Ashish Kakkad on 09/12/26.
//  Copyright © 2026 Ashish Kakkad. All rights reserved.
//
import SwiftUI

private struct AKLiquidGlassTextFontNameKey: EnvironmentKey {
    static let defaultValue: String? = nil
}

private extension EnvironmentValues {
    var akLiquidGlassTextFontName: String? {
        get { self[AKLiquidGlassTextFontNameKey.self] }
        set { self[AKLiquidGlassTextFontNameKey.self] = newValue }
    }
}

/// Controls the appearance and layout of ``AKLiquidGlassText``.
public struct AKLiquidGlassTextSettings {
    /// Uses clear glass instead of regular glass.
    public var clear: Bool
    /// Applies ``tint`` to the glass.
    public var tinted: Bool
    /// Tint color used when ``tinted`` is enabled.
    public var tint: Color
    /// Enables Apple's touch-responsive glass behavior.
    public var interactive: Bool
    /// Renders each character as a separate glass shape.
    public var splitLetters: Bool
    /// Horizontal spacing between separate characters.
    public var letterSpacing: Double
    /// Distance at which neighboring glass shapes blend together.
    public var containerSpacing: Double
    /// Vertical spacing between explicit text lines.
    public var lineSpacing: Double

    public init(
        clear: Bool = false,
        tinted: Bool = false,
        tint: Color = .cyan,
        interactive: Bool = true,
        splitLetters: Bool = false,
        letterSpacing: Double = 2,
        containerSpacing: Double = 24,
        lineSpacing: Double = 8
    ) {
        self.clear = clear
        self.tinted = tinted
        self.tint = tint
        self.interactive = interactive
        self.splitLetters = splitLetters
        self.letterSpacing = letterSpacing
        self.containerSpacing = containerSpacing
        self.lineSpacing = lineSpacing
    }
}

/// Displays text as a native SwiftUI Liquid Glass shape.
///
/// Place this view over content that should be visible through the glass. The view
/// scales its text to fit its available width. Requires iOS 26 or macOS 26 or later.
public struct AKLiquidGlassText: View {
    @Environment(\.akLiquidGlassTextFontName) private var fontName
    public let text: String
    public let fontSize: Double
    public var settings: AKLiquidGlassTextSettings

    public init(
        text: String,
        fontSize: Double = 120,
        settings: AKLiquidGlassTextSettings = .init()
    ) {
        self.text = text
        self.fontSize = fontSize
        self.settings = settings
    }

    /// Sets the PostScript font name used to build the glass text outline.
    /// If the font is unavailable, the system font is used instead.
    public func glassFont(_ postScriptName: String?) -> some View {
        environment(\.akLiquidGlassTextFontName, postScriptName)
    }

    private var glass: Glass {
        var glass: Glass = settings.clear ? .clear : .regular
        if settings.tinted { glass = glass.tint(settings.tint.opacity(0.45)) }
        if settings.interactive { glass = glass.interactive() }
        return glass
    }

    public var body: some View {
        GeometryReader { geo in
            let size = fittedFontSize(availableWidth: geo.size.width - 32)
            Group {
                if settings.splitLetters {
                    letters(fontSize: size)
                } else {
                    word(fontSize: size)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    /// Whole word as a single glass shape.
    private func word(fontSize: CGFloat) -> some View {
        let measured = TextShape.measure(
            text,
            fontSize: fontSize,
            fontName: fontName,
            lineSpacing: CGFloat(settings.lineSpacing)
        )
        return GlassEffectContainer {
            Color.clear
                .frame(width: max(measured.width, 1), height: measured.height)
                .glassEffect(
                    glass,
                    in: TextShape(
                        text: text,
                        fontSize: fontSize,
                        fontName: fontName,
                        lineSpacing: CGFloat(settings.lineSpacing)
                    )
                )
        }
    }

    /// Each letter gets its own glass shape, allowing nearby letters to blend.
    private func letters(fontSize: CGFloat) -> some View {
        let lines = text.components(separatedBy: .newlines)
        let lineHeight = TextShape.measure("Ag", fontSize: fontSize, fontName: fontName).height

        return GlassEffectContainer(spacing: CGFloat(settings.containerSpacing)) {
            VStack(spacing: CGFloat(settings.lineSpacing)) {
                ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                    HStack(spacing: CGFloat(settings.letterSpacing)) {
                        ForEach(Array(line.enumerated()), id: \.offset) { _, character in
                            let letter = String(character)
                            let measured = TextShape.measure(letter, fontSize: fontSize, fontName: fontName)

                            Color.clear
                                .frame(width: max(measured.width, 1), height: lineHeight)
                                .glassEffect(glass, in: TextShape(text: letter, fontSize: fontSize, fontName: fontName))
                        }
                    }
                    .frame(height: lineHeight)
                }
            }
            .animation(.bouncy, value: settings.letterSpacing)
        }
    }

    private func fittedFontSize(availableWidth: CGFloat) -> CGFloat {
        let base = CGFloat(fontSize)
        var width = TextShape.measure(
            text,
            fontSize: base,
            fontName: fontName,
            lineSpacing: CGFloat(settings.lineSpacing)
        ).width
        if settings.splitLetters {
            let lines = text.components(separatedBy: .newlines)
            let gapCount = lines.reduce(0) { $0 + max($1.count - 1, 0) }
            width += CGFloat(gapCount) * CGFloat(max(settings.letterSpacing, 0))
        }
        guard width > availableWidth, width > 0 else { return base }
        return max(base * availableWidth / width, 20)
    }
}
