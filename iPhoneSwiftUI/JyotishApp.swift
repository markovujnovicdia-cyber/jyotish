import SwiftUI
import UIKit

@main
struct JyotishApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}


/// Opaque, high-contrast colors for both iPhone and Mac Catalyst. Labels do
/// not depend on a pale tint, and chart layers also carry distinct N/T marks.
enum AppPalette {
    static let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.83, blue: 0.47, alpha: 1)
            : UIColor(red: 0.32, green: 0.15, blue: 0.02, alpha: 1)
    })
    static let onAccent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? .black : .white
    })
    static let natalPlanet = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.83, blue: 0.47, alpha: 1)
            : UIColor(red: 10.0 / 255, green: 58.0 / 255, blue: 128.0 / 255, alpha: 1)
    })
    static let transitPlanet = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.85, green: 0.72, blue: 1.00, alpha: 1)
            : UIColor(red: 166.0 / 255, green: 43.0 / 255, blue: 5.0 / 255, alpha: 1)
    })
    static let secondaryText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.90, green: 0.87, blue: 0.81, alpha: 1)
            : UIColor(red: 0.27, green: 0.23, blue: 0.18, alpha: 1)
    })
    static let outline = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.88, green: 0.85, blue: 0.79, alpha: 1)
            : UIColor(red: 0.32, green: 0.28, blue: 0.23, alpha: 1)
    })
    static let warning = accent
    static let error = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.72, blue: 0.72, alpha: 1)
            : UIColor(red: 0.65, green: 0.05, blue: 0.08, alpha: 1)
    })
}
