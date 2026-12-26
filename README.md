# AKLiquidGlassText

A SwiftUI package that renders text outlines with Apple’s native Liquid Glass effect across iOS and macOS. It supports regular or clear glass, tint, interactive glass, and independently rendered letters that can blend together.

![AKLiquidGlassText preview](AKLiquidGlassText.png)

## Requirements

- iOS 26 or macOS 26 or later
- Xcode 26 or later
- Swift 6

## Add the package

In Xcode, choose **File → Add Package Dependencies…** and enter the URL of this repository. To use the package from a local checkout, add the `AKLiquidGlassText` folder as a local package.

Then import it:

```swift
import AKLiquidGlassText
```

## Use

```swift
import AKLiquidGlassText
import SwiftUI

struct ContentView: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            AKLiquidGlassText(
                text: "Hello",
                fontSize: 128,
                settings: .init(
                    tinted: true,
                    tint: .cyan,
                    splitLetters: true,
                    letterSpacing: -4,
                    containerSpacing: 28
                )
            )
        }
        .glassFont("AvenirNext-Heavy")
    }
}
```

`AKLiquidGlassText` fits the requested font size to its available width. Set `splitLetters` to `true` to give each character its own glass shape; adjust `letterSpacing` and `containerSpacing` to change how the shapes meet and blend. This view uses Apple's SwiftUI `glassEffect` APIs, so it requires iOS 26 or macOS 26 or later. The system font is used by default (rounded and heavy on iOS). Set a custom font by its PostScript name with `.glassFont("AvenirNext-Heavy")`; if that font is not installed or registered in the app, the system font is used.

### Multiline text

Use newline characters (`\n`) to render explicit lines. This works with the whole-word glass shape and with `splitLetters`; `lineSpacing` controls vertical space between lines.

```swift
AKLiquidGlassText(
    text: "Liquid\nGlass",
    fontSize: 100,
    settings: .init(clear: true, lineSpacing: 12)
)
```

## License

MIT. See [LICENSE](LICENSE).
