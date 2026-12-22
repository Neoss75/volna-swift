import SwiftUI
import Translation

/// Lyrics in place of the cover. Synchronised lines follow the song; a tap on a line jumps there.
struct LyricsView: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var ui: UIState
    @State private var lyrics: Lyrics?
    @State private var lines: [LyricLine]?
    @State private var searching = false
    @State private var editing = false
    /// The translation of each line by its number, made on the phone by iOS; nil = not shown.
    @State private var translated: [Int: String]?
    @State private var translating: TranslationSession.Configuration?
    @State private var busy = false

    #if DEBUG
    /// Screenshots: these lines instead of iOS's translation, shown at once.
    static var fakeTranslation: [String]?
    #endif

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(tr(lyrics?.source ?? "текст песни").uppercased())
                    .font(.mono(10))
                    .kerning(0.6)
                    .foregroundStyle(Theme.muted)
                Spacer()
                if player.current != nil {
                    Menu {
                        Button(tr("Найти в интернете"), systemImage: "magnifyingglass") { find() }
                        Button(lyrics == nil ? tr("Вставить текст") : tr("Изменить текст"), systemImage: "pencil") { editing = true }
                        if lyrics != nil {
                            if translated == nil {
                                Button(tr("Перевести"), systemImage: "translate") { translate() }
                            } else {
                                Button(tr("Скрыть перевод"), systemImage: "translate") { translated = nil }
                            }
                            if let t = player.current {
                                Button(tr("Поделиться карточкой"), systemImage: "square.and.arrow.up") {
                                    ui.sharing = ShareRequest(track: t.id, quote: currentLine)
                                }
                            }
                            Button(tr("Удалить текст"), systemImage: "trash", role: .destructive) { remove() }
                        }
                    } label: {
                        Image(systemName: "ellipsis").foregroundStyle(Theme.muted).frame(width: 36, height: 36)
                    }
                    .accessibilityLabel(tr("Действия с текстом"))
                }
                Button { settings.v.lyricsOn = false } label: {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted).frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("Закрыть текст"))
            }
            .padding(.leading, 16)
            .padding(.trailing, 6)
            content
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glassCard(18)
        .task(id: player.current?.id) { reload() }
        .onReceive(NotificationCenter.default.publisher(for: .lyricsChanged)) { n in
            if (n.object as? UUID) == player.current?.id { reload() }
        }
        .translationTask(translating) { session in await run(session) }
        .overlay(alignment: .top) {
            if busy { ProgressView(tr("Перевожу…")).padding(10).glassEffect(.regular, in: .capsule).padding(.top, 44) }
        }
        .sheet(isPresented: $editing, onDismiss: reload) {
            if let t = player.current { LyricsEditor(id: t.id, text: lyrics?.text ?? "") }
        }
    }

    @ViewBuilder private var content: some View {
        if player.current == nil {
            empty(tr("Сначала выберите песню."))
        } else if let lines {
            SyncedLyrics(lines: lines, translated: translated)
        } else if let lyrics {
            ScrollView {
                if let translated {
                    // line by line, the translation under each
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(plainLines(lyrics)) { l in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l.text).font(.system(size: 16)).foregroundStyle(Theme.fg)
                                if let t = translated[l.id] { Text(t).font(.system(size: 14)).foregroundStyle(settings.accent) }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                } else {
                    Text(LyricsParser.plain(lyrics.text))
                        .font(.system(size: 16))
                        .lineSpacing(6)
                        .foregroundStyle(Theme.fg)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                }
            }
        } else if searching {
            Spacer()
            ProgressView(tr("Ищу текст на lrclib.net…"))
            Spacer()
        } else {
            VStack(spacing: 14) {
                Spacer()
                Text(tr("Текста для этой песни пока нет.")).foregroundStyle(Theme.muted)
                HStack {
                    Button(tr("Найти в интернете")) { find() }
                        .buttonStyle(.glassProminent)
                        .foregroundStyle(Theme.accentInk)
                    Button(tr("Вставить текст")) { editing = true }
                        .buttonStyle(.glass)
                }
                Text(tr("Поиск отправит название, исполнителя и длительность песни на сайт lrclib.net. Ещё можно добавить вместе с песней файл .lrc с тем же именем."))
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .padding(.horizontal, 20)
        }
    }

    private func empty(_ s: String) -> some View {
        VStack {
            Spacer()
            Text(s).foregroundStyle(Theme.muted)
            Spacer()
        }
    }

    private func reload() {
        lyrics = player.current.flatMap { LyricsStore.load($0.id) }
        lines = lyrics.flatMap { LyricsParser.lines($0.text) }
        translated = nil
        translating = nil
        #if DEBUG
        if Self.fakeTranslation != nil, lyrics != nil { translate() }
        #endif
    }

    /// The line being sung now, for the card (read when tapped, so the menu does not redraw with the clock);
    /// the first line of plain lyrics.
    private var currentLine: String? {
        if let lines { return lines.last { $0.time <= player.position + 0.2 && !$0.text.isEmpty }?.text ?? lines.first { !$0.text.isEmpty }?.text }
        return lyrics.map(plainLines)?.first { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }?.text
    }

    private func plainLines(_ l: Lyrics) -> [LyricLine] {
        LyricsParser.plain(l.text).components(separatedBy: "\n").enumerated().map { LyricLine(id: $0.offset, time: 0, text: $0.element) }
    }

    /// The lines as they are shown: synchronised or plain.
    private var shownLines: [LyricLine] { lines ?? lyrics.map(plainLines) ?? [] }

    /// Into the language of the app, on the phone: iOS may first offer to download the language.
    private func translate() {
        #if DEBUG
        if let fake = Self.fakeTranslation {
            let text = shownLines.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
            translated = Dictionary(uniqueKeysWithValues: zip(text.map(\.id), fake))
            return
        }
        #endif
        let target = Locale.Language(identifier: Lang.current.rawValue)
        if translating == nil {
            translating = TranslationSession.Configuration(source: nil, target: target)
        } else {
            translating?.invalidate()
        }
    }

    private func run(_ session: TranslationSession) async {
        let text = shownLines.filter { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !text.isEmpty else { return }
        busy = true
        defer { busy = false }
        do {
            let requests = text.map { TranslationSession.Request(sourceText: $0.text, clientIdentifier: String($0.id)) }
            let answers = try await session.translations(from: requests)
            var out: [Int: String] = [:]
            for a in answers {
                guard let id = a.clientIdentifier.flatMap(Int.init), a.targetText != a.sourceText else { continue }
                out[id] = a.targetText
            }
            if out.isEmpty { toast(tr("Текст уже на языке приложения")) } else { translated = out }
        } catch {
            toast(tr("Не удалось перевести текст"))
        }
    }

    private func find() {
        guard let t = player.current else { return }
        searching = true
        Task {
            defer { searching = false }
            do {
                if let l = try await LyricsSearch.find(t) {
                    LyricsStore.save(l, id: t.id)
                    reload()
                    toast(l.source.contains("синхр") ? tr("Найден текст с синхронизацией") : tr("Найден текст"))
                } else {
                    toast(tr("Текст не найден. Его можно вставить вручную"))
                }
            } catch {
                toast(tr("Не удалось связаться с lrclib.net. Проверьте интернет"))
            }
        }
    }

    private func remove() {
        guard let t = player.current else { return }
        LyricsStore.delete(t.id)
        reload()
        toast(tr("Текст удалён"))
    }
}

extension LyricsView {
    /// The line sung at `time` (the first line of plain lyrics), for the card from the bottom menu; nil without lyrics.
    static func line(of id: UUID, at time: Double) -> String? {
        guard let l = LyricsStore.load(id) else { return nil }
        if let lines = LyricsParser.lines(l.text) {
            return lines.last { $0.time <= time + 0.2 && !$0.text.isEmpty }?.text ?? lines.first { !$0.text.isEmpty }?.text
        }
        return LyricsParser.plain(l.text).components(separatedBy: "\n").first { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }
}

/// Synchronised lyrics: the only part that follows the clock, so the menu above does not redraw (and flicker) many times a second.
private struct SyncedLyrics: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var clock: PlaybackClock
    @EnvironmentObject private var ui: UIState
    let lines: [LyricLine]
    let translated: [Int: String]?
    @State private var touched = Date.distantPast

    var body: some View {
        let now = lines.last { $0.time <= clock.time + 0.2 }?.id ?? -1
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(lines) { l in
                        Button { player.seek(to: max(0, l.time)) } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l.text.isEmpty ? "♪" : l.text)
                                    .font(.display(l.text.isEmpty ? 14 : 19, .semibold))
                                    .foregroundStyle(l.id == now ? Theme.fg : Theme.muted)
                                if let t = translated?[l.id] {
                                    Text(t).font(.system(size: 15)).foregroundStyle(l.id == now ? settings.accent : Theme.muted)
                                }
                            }
                            .opacity(l.id == now ? 1 : 0.5)
                            .scaleEffect(l.id == now ? 1.03 : 1, anchor: .leading)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 7)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if !l.text.isEmpty, let t = player.current {
                                Button(tr("Поделиться этой строкой"), systemImage: "square.and.arrow.up") {
                                    ui.sharing = ShareRequest(track: t.id, quote: l.text)
                                }
                            }
                        }
                        .id(l.id)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .animation(.easeOut(duration: 0.25), value: now)
            }
            .simultaneousGesture(DragGesture().onChanged { _ in touched = Date() })
            .onChange(of: now) { _, id in
                guard id >= 0, Date().timeIntervalSince(touched) > 4 else { return }
                withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(id, anchor: .center) }
            }
            .onAppear { if now >= 0 { proxy.scrollTo(now, anchor: .center) } }
        }
    }
}

struct LyricsEditor: View {
    @Environment(\.dismiss) private var dismiss
    let id: UUID
    @State var text: String

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .font(.system(size: 16))
                .padding(.horizontal, 12)
                .scrollContentBackground(.hidden)
                .background(Theme.surface)
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(tr("Вставьте текст. Строки вида [01:23.45] будут подсвечиваться в такт песне."))
                            .foregroundStyle(Theme.muted)
                            .padding(.horizontal, 18)
                            .padding(.top, 8)
                            .allowsHitTesting(false)
                    }
                }
                .navigationTitle(tr("Текст песни"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button(tr("Отмена")) { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(tr("Сохранить")) {
                            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !t.isEmpty { LyricsStore.save(Lyrics(text: t, source: "добавлен вручную"), id: id) }
                            dismiss()
                        }
                    }
                }
        }
    }
}
