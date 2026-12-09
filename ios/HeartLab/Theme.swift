import SwiftUI

enum T {
    static let bg = Color(uiColor: UIColor(red: 0.965, green: 0.969, blue: 0.984, alpha: 1))
    static let card = Color.white
    static let ink = Color(uiColor: UIColor(red: 0.09, green: 0.12, blue: 0.18, alpha: 1))
    static let ink2 = Color(uiColor: UIColor(red: 0.42, green: 0.47, blue: 0.56, alpha: 1))
    static let ink3 = Color(uiColor: UIColor(red: 0.62, green: 0.67, blue: 0.74, alpha: 1))
    static let line = Color(uiColor: UIColor(red: 0.91, green: 0.93, blue: 0.96, alpha: 1))

    static let blue = Color(uiColor: UIColor(red: 0.13, green: 0.48, blue: 0.94, alpha: 1))
    static let blueSoft = Color(uiColor: UIColor(red: 0.89, green: 0.94, blue: 1.0, alpha: 1))
    static let teal = Color(uiColor: UIColor(red: 0.05, green: 0.72, blue: 0.67, alpha: 1))
    static let green = Color(uiColor: UIColor(red: 0.16, green: 0.72, blue: 0.44, alpha: 1))
    static let greenSoft = Color(uiColor: UIColor(red: 0.87, green: 0.96, blue: 0.91, alpha: 1))
    static let red = Color(uiColor: UIColor(red: 0.93, green: 0.27, blue: 0.24, alpha: 1))
    static let redSoft = Color(uiColor: UIColor(red: 1.0, green: 0.90, blue: 0.89, alpha: 1))
    static let amber = Color(uiColor: UIColor(red: 0.95, green: 0.66, blue: 0.16, alpha: 1))
    static let amberSoft = Color(uiColor: UIColor(red: 1.0, green: 0.95, blue: 0.84, alpha: 1))
    static let magenta = Color(uiColor: UIColor(red: 0.72, green: 0.28, blue: 0.70, alpha: 1))
    static let magentaSoft = Color(uiColor: UIColor(red: 0.96, green: 0.89, blue: 0.96, alpha: 1))
    static let purple = Color(uiColor: UIColor(red: 0.45, green: 0.36, blue: 0.84, alpha: 1))
    static let purpleSoft = Color(uiColor: UIColor(red: 0.92, green: 0.90, blue: 0.99, alpha: 1))

    static let ecgRed = Color(uiColor: UIColor(red: 0.86, green: 0.20, blue: 0.17, alpha: 1))
    static let gridLine = Color(uiColor: UIColor(red: 0.93, green: 0.95, blue: 0.97, alpha: 1))
    static let gridMajor = Color(uiColor: UIColor(red: 0.88, green: 0.91, blue: 0.95, alpha: 1))

    static let cardR: CGFloat = 20
    static let shadowColor = Color(uiColor: UIColor(red: 0.16, green: 0.24, blue: 0.40, alpha: 0.07))

    static let gradBlue = LinearGradient(colors: [Color(uiColor: UIColor(red: 0.20, green: 0.55, blue: 0.98, alpha: 1)), Color(uiColor: UIColor(red: 0.11, green: 0.38, blue: 0.86, alpha: 1))], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let gradAmber = LinearGradient(colors: [Color(uiColor: UIColor(red: 0.98, green: 0.75, blue: 0.28, alpha: 1)), Color(uiColor: UIColor(red: 0.93, green: 0.58, blue: 0.12, alpha: 1))], startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct CardMod: ViewModifier {
    var padding: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(T.card)
            .clipShape(RoundedRectangle(cornerRadius: T.cardR, style: .continuous))
            .shadow(color: T.shadowColor, radius: 10, x: 0, y: 3)
    }
}

extension View {
    func cardStyle(_ padding: CGFloat = 16) -> some View { modifier(CardMod(padding: padding)) }
}
