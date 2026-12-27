import SwiftUI

enum Appearance: String, CaseIterable, Identifiable {
    case light
    case dark
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// How the Bible picker lists the books.
enum BookOrder: String, CaseIterable, Identifiable {
    case traditional
    case alphabetical

    var id: String { rawValue }

    var title: String {
        switch self {
        case .traditional: return "Traditional"
        case .alphabetical: return "Alphabetical"
        }
    }
}

/// User preferences, persisted in UserDefaults. Mirrors the web app's settings context
/// (font size 12–32px in steps of 2, default 24px; theme light/dark/system; Bible version).
@Observable
final class AppSettings {
    static let minFontSize: Double = 12
    static let maxFontSize: Double = 32
    static let fontSizeStep: Double = 2
    static let defaultFontSize: Double = 24

    var fontSize: Double {
        didSet { defaults.set(fontSize, forKey: Keys.fontSize) }
    }

    var appearance: Appearance {
        didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) }
    }

    var bibleVersion: String {
        didSet { defaults.set(bibleVersion, forKey: Keys.bibleVersion) }
    }

    var bookOrder: BookOrder {
        didSet { defaults.set(bookOrder.rawValue, forKey: Keys.bookOrder) }
    }

    /// Whether the Bible picker asks for a verse after the chapter.
    var verseSelection: Bool {
        didSet { defaults.set(verseSelection, forKey: Keys.verseSelection) }
    }

    private let defaults: UserDefaults

    private enum Keys {
        static let fontSize = "settings.fontSize"
        static let appearance = "settings.appearance"
        static let bibleVersion = "settings.bibleVersion"
        static let bookOrder = "settings.bookOrder"
        static let verseSelection = "settings.verseSelection"
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.double(forKey: Keys.fontSize)
        // Snap to the web's 2px steps between 12 and 32.
        let snapped = (stored / Self.fontSizeStep).rounded() * Self.fontSizeStep
        fontSize = stored == 0 ? Self.defaultFontSize : min(max(snapped, Self.minFontSize), Self.maxFontSize)
        appearance = Appearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        bibleVersion = defaults.string(forKey: Keys.bibleVersion) ?? "kjv"
        bookOrder = BookOrder(rawValue: defaults.string(forKey: Keys.bookOrder) ?? "") ?? .traditional
        verseSelection = defaults.object(forKey: Keys.verseSelection) as? Bool ?? true
    }

    func increaseFontSize() {
        fontSize = min(Self.maxFontSize, fontSize + Self.fontSizeStep)
    }

    func decreaseFontSize() {
        fontSize = max(Self.minFontSize, fontSize - Self.fontSizeStep)
    }
}
