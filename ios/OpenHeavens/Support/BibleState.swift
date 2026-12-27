import Foundation
import Observation

/// App-wide Bible navigation state, like the web's BibleProvider context: the current
/// book/chapter/verse selection, shared by the Bible tab and the Bible sheet that opens
/// when a scripture reference is tapped.
@MainActor
@Observable
final class BibleState {
    /// A passage opened from the picker, the search or a scripture reference.
    struct Recent: Codable, Hashable, Identifiable {
        let book: Int
        let chapter: Int
        /// The passage shown on its own (a reference such as "John 3:16-18"), if any.
        let verses: [Int]
        /// The verse the full chapter was opened at, if any.
        let verse: Int?
        let version: String

        /// One entry per chapter: reopening a chapter moves it to the front.
        var id: String { "\(book)-\(chapter)" }
    }

    static let maxRecents = 20
    private static let recentsKey = "bible.recents"

    let store: BibleStore?
    private let settings: AppSettings
    private let defaults: UserDefaults

    var isSheetPresented = false
    var book: BibleStore.Book
    var chapter: Int
    var selectedVerses: [Int] = []
    /// The verse to scroll to within the full chapter, when one was picked.
    private(set) var targetVerse: Int?
    /// Changes on every navigation, including one to the passage already showing, so the
    /// reader knows when to scroll.
    private(set) var navigationCount = 0
    /// Most recent first.
    private(set) var recents: [Recent]

    init(store: BibleStore?, settings: AppSettings, defaults: UserDefaults = .standard) {
        self.store = store
        self.settings = settings
        self.defaults = defaults
        recents = defaults.data(forKey: Self.recentsKey)
            .flatMap { try? JSONDecoder().decode([Recent].self, from: $0) } ?? []
        book = store?.books.first ?? BibleStore.Book(number: 1, name: "Genesis", testament: "OT", chapters: 50)
        chapter = 1
    }

    var maxChapter: Int { book.chapters }

    /// Shows a chapter: only `verses` when given, otherwise all of it, scrolled to `verse`.
    func show(book: BibleStore.Book, chapter: Int, verses: [Int] = [], at verse: Int? = nil) {
        self.book = book
        move(to: min(max(chapter, 1), book.chapters), verses: verses, at: verse)
        remember(Recent(book: book.number, chapter: self.chapter, verses: verses, verse: verse, version: settings.bibleVersion))
    }

    private func move(to chapter: Int, verses: [Int] = [], at verse: Int? = nil) {
        self.chapter = chapter
        selectedVerses = verses
        targetVerse = verse
        navigationCount += 1
    }

    func previousChapter() {
        guard chapter > 1 else { return }
        move(to: chapter - 1)
    }

    func nextChapter() {
        guard chapter < maxChapter else { return }
        move(to: chapter + 1)
    }

    func showFullChapter() {
        selectedVerses = []
    }

    /// Opens the Bible sheet at a reference such as "John 3:16-18" (the web's BibleReference click).
    @discardableResult
    func open(reference: String) -> Bool {
        guard let parsed = BibleReferences.parse(reference),
              let book = store?.book(named: parsed.book) else { return false }
        show(book: book, chapter: parsed.startChapter, verses: parsed.verseSelection)
        isSheetPresented = true
        return true
    }

    func verses(version: String) -> [BibleStore.Verse] {
        store?.verses(version: version, book: book, chapter: chapter, selection: selectedVerses) ?? []
    }

    // MARK: Recents

    private func remember(_ recent: Recent) {
        recents = Array(([recent] + recents.filter { $0.id != recent.id }).prefix(Self.maxRecents))
        defaults.set(try? JSONEncoder().encode(recents), forKey: Self.recentsKey)
    }

    /// Goes back to a recent passage, in the version it was opened in.
    func open(_ recent: Recent) {
        guard let book = store?.book(number: recent.book) else { return }
        settings.bibleVersion = recent.version
        show(book: book, chapter: recent.chapter, verses: recent.verses, at: recent.verse)
    }

    /// "2 Samuel 6:12", "John 3:16-18" or "Psalms 23".
    func title(of recent: Recent) -> String {
        let chapter = "\(store?.book(number: recent.book)?.name ?? "") \(recent.chapter)"
        let verses = recent.verses.isEmpty ? recent.verse.map { [$0] } ?? [] : recent.verses
        return verses.isEmpty ? chapter : "\(chapter):\(Self.ranges(verses))"
    }

    /// [16, 17, 18, 20] -> "16-18, 20"
    nonisolated static func ranges(_ verses: [Int]) -> String {
        var ranges: [ClosedRange<Int>] = []
        for verse in Set(verses).sorted() {
            if let last = ranges.last, last.upperBound + 1 == verse {
                ranges[ranges.count - 1] = last.lowerBound...verse
            } else {
                ranges.append(verse...verse)
            }
        }
        return ranges
            .map { $0.count == 1 ? "\($0.lowerBound)" : "\($0.lowerBound)-\($0.upperBound)" }
            .joined(separator: ", ")
    }

    // MARK: Reference links inside rich text

    nonisolated static let linkScheme = "openheavens"

    nonisolated static func url(for reference: String) -> URL? {
        var components = URLComponents()
        components.scheme = linkScheme
        components.host = "bible"
        components.queryItems = [URLQueryItem(name: "ref", value: reference)]
        return components.url
    }

    nonisolated static func reference(from url: URL) -> String? {
        guard url.scheme == linkScheme, url.host == "bible" else { return nil }
        return URLComponents(url: url, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "ref" }?.value
    }
}
