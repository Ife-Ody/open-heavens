import SwiftUI

/// Book → chapter → verse. The books are an accordion: tapping one opens its chapters in place,
/// and a chapter leads to its verses (or straight to the reader when verse selection is off).
struct BookChapterPicker: View {
    /// Opens with the current book's chapters showing rather than the plain list of books.
    let expandsCurrentBook: Bool

    @Environment(BibleState.self) private var bible
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @State private var expandedBook: BibleStore.Book?
    @State private var path: [Route] = []
    @State private var hasAppeared = false

    private enum Route: Hashable {
        case verses(BibleStore.Book, chapter: Int)
        case recents
    }

    private var books: [BibleStore.Book] {
        switch settings.bookOrder {
        case .traditional: return bible.store?.books ?? []
        case .alphabetical: return bible.store?.booksAlphabetically ?? []
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            bookList
                .background(Theme.background)
                .pickerTitle("Books")
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { dismiss() } label: { Image(systemName: "xmark") }
                            .accessibilityLabel("Close")
                    }
                    ToolbarItem(placement: .topBarTrailing) { optionsMenu }
                }
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .verses(let book, let chapter):
                        VerseGrid(book: book, chapter: chapter) { verse in
                            bible.show(book: book, chapter: chapter, at: verse)
                            dismiss()
                        }
                    case .recents:
                        RecentsList(select: openRecent)
                    }
                }
        }
        .tint(Theme.foreground)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.background)
        .followsAppearance()
    }

    // MARK: Options

    private var optionsMenu: some View {
        @Bindable var settings = settings
        return Menu {
            Section {
                Button { path.append(.recents) } label: {
                    Label("Recents", systemImage: "clock.arrow.circlepath")
                }
                .disabled(bible.recents.isEmpty)
            }
            // Inside a menu, a menu-style picker is a submenu with its current value as the subtitle.
            Picker(selection: $settings.bookOrder) {
                ForEach(BookOrder.allCases) { order in
                    Text(order.title).tag(order)
                }
            } label: {
                Label("Book Order", systemImage: "arrow.up.arrow.down.square")
            }
            .pickerStyle(.menu)
            Picker(selection: $settings.verseSelection) {
                Text("On").tag(true)
                Text("Off").tag(false)
            } label: {
                Label("Verse Selection", systemImage: "list.number")
            }
            .pickerStyle(.menu)
        } label: {
            Image(systemName: "ellipsis")
        }
        .accessibilityLabel("Options")
    }

    // MARK: Books

    private var bookList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                // Not lazy: scrolling to a book needs every row's real position, and there are only 66.
                VStack(spacing: 0) {
                    ForEach(books) { book in
                        VStack(spacing: 0) {
                            bookRow(book)
                            if book == expandedBook {
                                chapterGrid(book)
                                    .transition(.opacity)
                            }
                        }
                        .id(book.number)
                    }
                }
                .padding(.vertical, 8)
            }
            .onAppear {
                // Also runs when coming back from a pushed screen; the list keeps its place then.
                guard !hasAppeared else { return }
                hasAppeared = true
                if expandsCurrentBook { expandedBook = bible.book }
                proxy.scrollTo(bible.book.number, anchor: expandsCurrentBook ? .top : .center)
            }
            .onChange(of: expandedBook) { _, book in
                // Closing a book above the tapped one pulls the list up, so bring the tapped one back.
                guard let book else { return }
                withAnimation(Motion.state) { proxy.scrollTo(book.number, anchor: .top) }
            }
            .onChange(of: settings.bookOrder) { _, _ in
                proxy.scrollTo((expandedBook ?? bible.book).number, anchor: expandedBook == nil ? .center : .top)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if expandedBook == nil && !bible.recents.isEmpty {
                recentsBar
            }
        }
        .sensoryFeedback(.selection, trigger: expandedBook)
    }

    private func bookRow(_ book: BibleStore.Book) -> some View {
        let isExpanded = book == expandedBook
        return Button {
            withAnimation(Motion.state) { expandedBook = isExpanded ? nil : book }
        } label: {
            Text(book.name)
                .font(.inter(17, weight: .medium))
                .foregroundStyle(Theme.foreground)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .frame(minHeight: 48)
        }
        .buttonStyle(PickerRowStyle(isHighlighted: book == bible.book && !isExpanded))
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
        .accessibilityAddTraits(book == bible.book ? .isSelected : [])
    }

    private func chapterGrid(_ book: BibleStore.Book) -> some View {
        NumberGrid(
            numbers: Array(1...max(book.chapters, 1)),
            selected: book == bible.book ? bible.chapter : nil,
            label: "Chapter"
        ) { chapter in
            if settings.verseSelection {
                path.append(.verses(book, chapter: chapter))
            } else {
                bible.show(book: book, chapter: chapter)
                dismiss()
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 20)
    }

    // MARK: Recents

    private func openRecent(_ recent: BibleState.Recent) {
        bible.open(recent)
        dismiss()
    }

    private var recentsBar: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(Theme.border).frame(height: 1)
            Button { path.append(.recents) } label: {
                HStack(spacing: 8) {
                    Text("Recents")
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                }
                .font(.inter(15, weight: .semibold))
                .foregroundStyle(Theme.foreground)
                .padding(.horizontal, 16)
                .frame(height: 48)
                .contentShape(Rectangle())
            }
            .buttonStyle(LinkButtonStyle())

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(bible.recents) { recent in
                        Button { openRecent(recent) } label: {
                            RecentLabel(recent: recent)
                                .frame(width: 168, alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(TileButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 12)
        }
        .background(Theme.background)
    }
}

// MARK: - Pushed screens

private struct VerseGrid: View {
    let book: BibleStore.Book
    let chapter: Int
    let select: (Int) -> Void

    @Environment(BibleState.self) private var bible
    @Environment(AppSettings.self) private var settings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("\(book.name) \(chapter)")
                    .font(.inter(22, weight: .bold))
                    .foregroundStyle(Theme.foreground)
                    .accessibilityAddTraits(.isHeader)
                NumberGrid(
                    numbers: bible.store?.verseNumbers(version: settings.bibleVersion, book: book, chapter: chapter) ?? [],
                    selected: nil,
                    label: "Verse",
                    select: select
                )
            }
            .padding(16)
        }
        .background(Theme.background)
        .pickerTitle("Select Verse")
    }
}

private struct RecentsList: View {
    let select: (BibleState.Recent) -> Void

    @Environment(BibleState.self) private var bible

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(bible.recents) { recent in
                    Button { select(recent) } label: {
                        RecentLabel(recent: recent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(PickerRowStyle())
                }
            }
            .padding(.vertical, 8)
        }
        .background(Theme.background)
        .pickerTitle("Recents")
    }
}

// MARK: - Pieces

/// "2 Samuel 6:12" over "King James Version".
private struct RecentLabel: View {
    let recent: BibleState.Recent

    @Environment(BibleState.self) private var bible

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(bible.title(of: recent))
                .font(.inter(15, weight: .medium))
                .foregroundStyle(Theme.foreground)
            Text(bible.store?.version(code: recent.version)?.name ?? recent.version.uppercased())
                .font(.inter(12))
                .foregroundStyle(Theme.mutedForeground)
        }
        .lineLimit(1)
    }
}

/// Five columns of numbered tiles, for chapters and verses.
private struct NumberGrid: View {
    let numbers: [Int]
    let selected: Int?
    /// What a number is, for VoiceOver: "Chapter" or "Verse".
    let label: String
    let select: (Int) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 5)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 5) {
            ForEach(numbers, id: \.self) { number in
                Button { select(number) } label: {
                    Text("\(number)")
                        .font(.inter(15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                }
                .buttonStyle(TileButtonStyle(isSelected: number == selected))
                .accessibilityLabel("\(label) \(number)")
                .accessibilityAddTraits(number == selected ? .isSelected : [])
            }
        }
    }
}

/// A filled rounded tile; the selected one is inverted.
private struct TileButtonStyle: ButtonStyle {
    var isSelected = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        configuration.label
            .foregroundStyle(isSelected ? Theme.background : Theme.foreground)
            .background(isSelected ? Theme.foreground : Theme.tile, in: shape)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(shape)
            .pressScale(configuration.isPressed)
    }
}

/// Full-width rows: instant background highlight on touch-down.
private struct PickerRowStyle: ButtonStyle {
    var isHighlighted = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(configuration.isPressed || isHighlighted ? Theme.tile : .clear)
            .contentShape(Rectangle())
    }
}

private extension View {
    /// An inline navigation title set in Inter; the plain title still names the back button.
    func pickerTitle(_ title: String) -> some View {
        navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(.inter(17, weight: .semibold))
                        .foregroundStyle(Theme.foreground)
                }
            }
    }
}
