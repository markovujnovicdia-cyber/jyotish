import SwiftUI
import UIKit

@main
struct JyotishApp: App {
    private let defaults: UserDefaults
    private let reviewDate: Date
    private let testTheme: ColorScheme?

    init() {
        let process = ProcessInfo.processInfo
        let uiTest = process.arguments.contains("-ui-testing-reset")
        let hostedTest = process.environment["XCTestConfigurationFilePath"] != nil
            || NSClassFromString("XCTestCase") != nil
        testTheme = uiTest ? (process.environment["JYOTISH_UI_THEME"] == "Dark" ? .dark : .light) : nil
        if uiTest || hostedTest {
            // Isolate both PersonStore and @AppStorage before creating any views.
            let suite = uiTest ? "JyotishUITests" : "JyotishHostedTests"
            guard let isolated = UserDefaults(suiteName: suite) else {
                preconditionFailure("Nije dostupna izdvojena testna pohrana.")
            }
            isolated.removePersistentDomain(forName: suite)
            defaults = isolated
        } else {
            defaults = .standard
        }
        if uiTest, let stamp = process.environment["JYOTISH_UI_REVIEW_DATE"],
           let date = ISO8601DateFormatter().date(from: stamp) {
            reviewDate = date
        } else {
            reviewDate = .now
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(defaults: defaults, reviewDate: reviewDate)
                .defaultAppStorage(defaults)
                .preferredColorScheme(testTheme)
        }
    }
}


/// Opaque, high-contrast colors for both iPhone and Mac Catalyst. Labels do
/// not depend on a pale tint, and chart layers also carry distinct N/T marks.
enum AppPalette {
    static let activeTab = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.52, green: 0.30, blue: 0.15, alpha: 1)
            : UIColor(red: 76.0 / 255, green: 41.0 / 255, blue: 14.0 / 255, alpha: 1)
    })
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
