import SwiftUI

/// Which station the sheet is for; none = a new one.
struct StationSheet: Identifiable, Equatable {
    var station: UUID?
    var id: String { station?.uuidString ?? "new" }
}

// MARK: - The list of stations

struct RadioPanel: View {
    @EnvironmentObject private var stations: Stations
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var ui: UIState
    @State private var query = ""
    @State private var confirm = false
    @State private var confirmCheck = false
    @State private var confirmLogos = false
    @State private var confirmDead = false
    /// The group being renamed, and its new name.
    @State private var renaming: String?
    @State private var newName = ""

    private var search: String { query.trimmingCharacters(in: .whitespaces) }

    private var sections: [Stations.Section] {
        let all = stations.sections
        guard !search.isEmpty else { return all }
        return all.map { Stations.Section(title: $0.title, group: $0.group, stations: $0.stations.filter { ($0.name + " " + ($0.group ?? "")).localizedCaseInsensitiveContains(search) }) }
            .filter { !$0.stations.isEmpty }
    }

    var body: some View {
        let sections = sections, ids = sections.flatMap(\.stations).map(\.id)
        VStack(spacing: 0) {
            if stations.all.isEmpty {
                Spacer()
                Image(systemName: "dot.radiowaves.left.and.right").font(.system(size: 44)).foregroundStyle(settings.accent)
                Text(tr("Станций пока нет. Выберите страну или жанр в каталоге, добавьте список .m3u или .pls из «Файлов» или вставьте ссылку."))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                    .padding(24)
                Button(tr("Каталог станций"), systemImage: "globe") { ui.catalog = true }
                    .font(.system(size: 15, weight: .semibold))
                    .buttonStyle(.glassProminent)
                    .tint(settings.accent)
                    .padding(.bottom, 10)
                HStack(spacing: 10) {
                    Button(tr("Список"), systemImage: "plus") { ui.add(.stations) }
                    Button(tr("Ссылка"), systemImage: "link") { ui.stationSheet = StationSheet() }
                }
                .font(.system(size: 15, weight: .semibold))
                .buttonStyle(.glass)
                Spacer()
            } else {
                field
                if ids.isEmpty {
                    Spacer()
                    Text(tr("Ничего не найдено")).foregroundStyle(Theme.muted)
                    Spacer()
                } else {
                    list(sections, ids)
                }
                if let c = stations.check { checkRow(c) }
                footer(ids)
            }
        }
        .alert(tr("Переименовать группу"), isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField(tr("Название группы"), text: $newName)
            Button(tr("Отмена"), role: .cancel) { renaming = nil }
            Button(tr("Сохранить")) {
                if let old = renaming { stations.renameGroup(old, to: newName) }
                renaming = nil
            }
            .disabled(!stations.canRename(renaming ?? "", to: newName))
        } message: {
            Text(tr("Название не должно совпадать с другой группой"))
        }
    }

    private var field: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                TextField(tr("Поиск станции…"), text: $query)
                    .font(.system(size: 15))
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                if !query.isEmpty {
                    Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(tr("Очистить поиск"))
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .glassCard(12)
            Menu {
                Picker(tr("Сортировка"), selection: Binding(get: { stations.sort }, set: { stations.sort = $0 })) {
                    ForEach(RadioSort.allCases) { Text($0.name).tag($0) }
                }
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(stations.sort == .added ? Theme.muted : settings.accent)
                    .frame(width: 40, height: 40)
                    .glassCard(12)
            }
            .accessibilityLabel(tr("Сортировка: {}", stations.sort.name))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func list(_ sections: [Stations.Section], _ ids: [UUID]) -> some View {
        let groups = stations.groupNames
        return ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sections, id: \.key) { s in
                        // while searching every group is open: what is found must be seen
                        let folded = search.isEmpty && stations.folded.contains(s.key)
                        if let title = s.title { header(s, title, folded: folded) }
                        if !folded {
                            ForEach(s.stations) { st in
                                StationRow(station: st, groups: groups) {
                                    // found by the search or not, the next one is next in the whole list
                                    player.play(st, from: stations.ordered.map(\.id))
                                } open: {
                                    // the logo goes to the player: the station plays there
                                    if player.radio?.id != st.id || !player.isPlaying { player.play(st, from: stations.ordered.map(\.id)) }
                                    ui.panel = nil
                                }
                                .id(st.id)
                                Divider().overlay(Theme.line)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollDismissesKeyboard(.immediately)
            .onAppear { if let id = player.radio?.id { proxy.scrollTo(id, anchor: .center) } }
        }
    }

    /// The title of a group: a tap folds it, "…" renames it.
    private func header(_ s: Stations.Section, _ title: String, folded: Bool) -> some View {
        HStack(spacing: 6) {
            Button { withAnimation(.easeOut(duration: 0.2)) { stations.fold(s.key) } } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .rotationEffect(.degrees(folded ? 0 : 90))
                        .foregroundStyle(Theme.muted)
                    Text(title).font(.display(14, .semibold)).foregroundStyle(Theme.fg)
                    Text("\(s.stations.count)").font(.mono(11)).foregroundStyle(Theme.muted)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(folded ? tr("Развернуть группу {}", title) : tr("Свернуть группу {}", title))
            if let g = s.group, !g.isEmpty {
                Menu {
                    Button(tr("Переименовать группу"), systemImage: "pencil") {
                        newName = g
                        renaming = g
                    }
                    Button(tr("Убрать группу"), systemImage: "folder.badge.minus") {
                        stations.move(Set(s.stations.map(\.id)), to: nil)
                    }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 14)).foregroundStyle(Theme.muted).frame(width: 34, height: 30).contentShape(Rectangle())
                }
                .accessibilityLabel(tr("Действия с группой"))
            }
        }
        .padding(.top, 14)
        .padding(.bottom, 4)
    }

    private func minutes(_ n: Int) -> Int {
        max(1, Int((Double(n) * StationProbe.patience / Double(StationProbe.atOnce) / 60).rounded(.up)))
    }

    private func title(_ c: Stations.Check) -> String {
        if c.running { return tr("Проверено {} из {}", "\(c.done)", "\(c.total)") }
        if c.alive == 0 { return tr("Ни одна станция не ответила. Есть ли интернет?") }
        return tr("Проверка закончена: {} из {}", "\(c.done)", "\(c.total)")
    }

    private func checkRow(_ c: Stations.Check) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if c.running {
                ProgressView(value: Double(c.done), total: Double(max(1, c.total)))
            }
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title(c))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.fg)
                    Text(tr("отвечают: {} · молчат: {} · не тот формат: {}", "\(c.alive)", "\(c.dead.count)", "\(c.unsupported)"))
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 6)
                if c.running {
                    Button(tr("Стоп")) { stations.endCheck() }.buttonStyle(.glass)
                } else {
                    if !stations.removable.isEmpty {
                        Button(tr("Убрать ({})", "\(stations.removable.count)")) { confirmDead = true }.buttonStyle(.glass).tint(Theme.danger)
                    }
                    Button { stations.check = nil } label: { Image(systemName: "xmark").foregroundStyle(Theme.muted) }
                        .buttonStyle(.plain)
                        .frame(width: 30, height: 36)
                        .accessibilityLabel(tr("Закрыть"))
                }
            }
            .font(.system(size: 14, weight: .semibold))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .overlay(alignment: .top) { Divider().overlay(Theme.line) }
    }

    private func footer(_ ids: [UUID]) -> some View {
        HStack {
            Text(plural(ids.count, tr("станция"), tr("станции"), tr("станций"))).font(.system(size: 13)).foregroundStyle(Theme.muted)
            Spacer()
            Button(tr("Проверить")) { confirmCheck = true }
                .buttonStyle(.glass)
                .disabled(ids.isEmpty || stations.check?.running == true)
            if let r = stations.logoRun {
                Button(tr("Логотипы {}/{} · стоп", "\(r.done)", "\(r.total)")) { stations.cancelLogoRefresh() }
                    .buttonStyle(.glass)
            } else {
                Button(tr("Логотипы")) { confirmLogos = true }
                    .buttonStyle(.glass)
                    .disabled(ids.isEmpty)
            }
            Button(ids.count == stations.all.count ? tr("Удалить все") : tr("Удалить ({})", "\(ids.count)")) { confirm = true }
                .buttonStyle(.glass)
                .tint(Theme.danger)
                .disabled(ids.isEmpty)
        }
        .font(.system(size: 14, weight: .semibold))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .overlay(alignment: .top) { Divider().overlay(Theme.line) }
        .confirmationDialog(tr("Убрать станции из плеера: {}?", "\(ids.count)"), isPresented: $confirm, titleVisibility: .visible) {
            Button(tr("Убрать станции"), role: .destructive) { stations.remove(Set(ids)) }
        }
        .confirmationDialog(tr("Проверить, какие станции отвечают, и узнать их формат: {}? Займёт до {} мин и скачает до {} МБ, лучше по Wi-Fi. Не закрывайте плеер.", "\(ids.count)", "\(minutes(ids.count))", "\(max(1, ids.count / 20))"),
                            isPresented: $confirmCheck, titleVisibility: .visible) {
            Button(tr("Проверить станции")) { stations.startCheck(ids.compactMap { stations.station($0) }) }
        }
        .confirmationDialog(tr("Найти логотипы получше для станций: {}? Займёт несколько минут и скачает немного данных, лучше по Wi-Fi. Не закрывайте плеер.", "\(ids.count)"),
                            isPresented: $confirmLogos, titleVisibility: .visible) {
            Button(tr("Найти логотипы")) { stations.refreshLogos(ids) }
        }
        .confirmationDialog(tr("Убрать из плеера неответившие станции: {}? Они могли не ответить и из-за вашей сети. Избранные останутся.", "\(stations.removable.count)"),
                            isPresented: $confirmDead, titleVisibility: .visible) {
            Button(tr("Убрать станции"), role: .destructive) { stations.removeDead() }
        }
    }
}

private struct StationRow: View {
    @EnvironmentObject private var stations: Stations
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var ui: UIState
    let station: Station
    /// The named groups, to move the station into one.
    let groups: [String]
    let play: () -> Void
    let open: () -> Void
    @State private var newGroup = false
    @State private var groupName = ""

    var body: some View {
        let on = player.radio?.id == station.id, fav = station.favourite == true
        HStack(spacing: 12) {
            Button(action: open) {
                StationLogo(station: station, corner: 10, letter: 18).frame(width: 46, height: 46)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("Открыть в плеере"))
            Button(action: play) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(station.name).font(.system(size: 15, weight: .semibold)).foregroundStyle(on ? settings.accent : Theme.fg)
                        StationSubtitle(station: station, on: on)
                            .font(.system(size: 13)).foregroundStyle(stations.problems[station.id] != nil && !on ? Theme.danger : Theme.muted)
                        if let f = station.facts { Text(f.text).font(.mono(11)).foregroundStyle(Theme.muted).minimumScaleFactor(0.8) }
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button { stations.toggleFavourite(station.id) } label: {
                Image(systemName: fav ? "heart.fill" : "heart").font(.system(size: 18)).foregroundStyle(fav ? Theme.danger : Theme.muted).frame(width: 34, height: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(fav ? tr("Убрать из избранного") : tr("Добавить в избранное"))
            Menu {
                Button(tr("Изменить…"), systemImage: "pencil") { ui.stationSheet = StationSheet(station: station.id) }
                Button(station.logo == nil ? tr("Найти логотип") : tr("Найти логотип получше"), systemImage: "photo") {
                    stations.findLogo(station.id, site: nil, manual: true)
                }
                Menu {
                    ForEach(groups.filter { $0 != station.group }, id: \.self) { g in
                        Button(g) { stations.move([station.id], to: g) }
                    }
                    Button(tr("Новая группа…"), systemImage: "plus") {
                        groupName = ""
                        newGroup = true
                    }
                    if station.group != nil {
                        Button(tr("Без группы"), systemImage: "minus.circle") { stations.move([station.id], to: nil) }
                    }
                } label: {
                    Label(tr("Перенести в группу"), systemImage: "folder")
                }
                Button(tr("Удалить из плеера"), systemImage: "trash", role: .destructive) { stations.remove([station.id]) }
            } label: {
                Image(systemName: "ellipsis").font(.system(size: 16)).foregroundStyle(Theme.muted).frame(width: 34, height: 40).contentShape(Rectangle())
            }
            .accessibilityLabel(tr("Изменить станцию"))
        }
        .padding(.vertical, 8)
        .alert(tr("Новая группа"), isPresented: $newGroup) {
            TextField(tr("Название группы"), text: $groupName)
            Button(tr("Отмена"), role: .cancel) {}
            Button(tr("Перенести")) { stations.move([station.id], to: groupName) }
        } message: {
            Text(tr("Станция «{}» перейдёт в новую группу.", station.name))
        }
    }
}

/// Only the playing row follows the radio's state. The radio publishes the buffer many times a second; a row that
/// listened to it would be redrawn that often, and its open "…" menu would flicker in time with the music.
private struct StationSubtitle: View {
    @EnvironmentObject private var stations: Stations
    let station: Station
    let on: Bool

    var body: some View {
        if on { Playing() } else { Text(stations.problems[station.id] ?? station.host) }
    }

    private struct Playing: View {
        @EnvironmentObject private var player: Player
        @EnvironmentObject private var live: Radio
        @EnvironmentObject private var stations: Stations

        var body: some View {
            if player.isPlaying { Text(live.title.isEmpty ? RadioText.state(live, playing: true) : live.title) }
            else { Text(stations.problems[player.radio?.id ?? UUID()] ?? player.radio?.host ?? "") }
        }
    }
}

// MARK: - New station

struct StationEditor: View {
    @EnvironmentObject private var stations: Stations
    @Environment(\.dismiss) private var dismiss
    let station: Station?
    @State private var link: String
    @State private var name: String

    init(station: Station?) {
        self.station = station
        _link = State(initialValue: station?.url ?? "")
        _name = State(initialValue: station?.name ?? "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(tr("Ссылка"), text: $link, axis: .vertical)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .lineLimit(1...4)
                    TextField(tr("Название"), text: $name)
                    if station == nil {
                        PasteButton(payloadType: String.self) { list in
                            let text = list.first ?? ""
                            Task { @MainActor in link = text.trimmingCharacters(in: .whitespacesAndNewlines) }
                        }
                    }
                } footer: {
                    if station == nil {
                        Text(tr("Подходит ссылка на поток (MP3, AAC, HLS) или на целый список .m3u или .pls. Название можно не писать."))
                    }
                }
                if stations.loading {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text(tr("Открываю ссылку…")).foregroundStyle(Theme.muted)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .glassPanel()
            .navigationTitle(station == nil ? tr("Новая станция") : tr("Изменить станцию"))
            .navigationBarTitleDisplayMode(.inline)
            .overlay(alignment: .bottom) { ToastView().padding(.bottom, 12) }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(tr("Отмена")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("Сохранить")) { save() }
                        .disabled(stations.loading || link.trimmingCharacters(in: .whitespaces).isEmpty || station != nil && tidy(name).isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func tidy(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func save() {
        guard let station else {
            Task { if await stations.add(link: tidy(link), name: tidy(name)) { dismiss() } }
            return
        }
        guard let url = StationList.link(link) else { return toast(tr("Это не похоже на ссылку")) }
        stations.edit(station.id, name: tidy(name), url: url)
        dismiss()
    }
}

// MARK: - On the main screen

@MainActor
enum RadioText {
    static func state(_ live: Radio, playing: Bool) -> String {
        guard playing else { return tr("На паузе") }
        switch live.state {
        case .idle: return tr("На паузе")
        case .connecting: return tr("Подключаюсь…")
        case .buffering: return tr("Заполняю буфер: {} из {} с", "\(live.storedSeconds)", "\(Int(live.target.rounded()))")
        case .waiting: return tr("Связь пропала, подключаюсь снова…")
        case .playing: return tr("Прямой эфир")
        }
    }

    static func format(_ i: StreamInfo) -> String {
        guard i.rate > 0 else { return "" }
        return [i.kind, OutputInfo.khz(i.rate), i.kbps.map { tr("{} кбит/с", "\(Int($0.rounded()))") } ?? "", i.facts.perHour.map(StationFacts.traffic) ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

struct RadioTitle: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var live: Radio
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var stations: Stations
    @EnvironmentObject private var extras: RadioExtras
    @EnvironmentObject private var ui: UIState
    let station: Station
    let compact: Bool

    var body: some View {
        let song = live.artistAndSong, fav = station.favourite == true
        #if DEBUG
        let _ = RenderCount.title += 1
        #endif
        VStack(alignment: .leading, spacing: 4) {
            #if DEBUG
            if RenderCount.shown {
                // for the touch test: how often the title and the Shazam button were drawn
                Text("\(RenderCount.title) \(RenderCount.shazam)").font(.system(size: 6)).opacity(0.02)
                    .accessibilityIdentifier("renders")
            }
            #endif
            HStack(alignment: .top, spacing: 8) {
                Text(song?.title ?? station.name)
                    .font(.display(compact ? 18 : 21, .semibold))
                    .foregroundStyle(Theme.fg)
                    .lineLimit(compact ? 1 : 2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if settings.v.recordButton || live.recorder.on {
                    RecordButton(recorder: live.recorder)
                }
                // the radio is handed over unobserved: its buffer changes many times a second and the open menu blinked with it
                RecognizeButton(live: live, recognizer: live.recognizer, recent: live.recent, station: station.name, on: live.playingNode != nil)
                // the card of the song on the air (or of the station, while the song is not known)
                if settings.v.shareButton {
                    Button {
                        ui.sharing = ShareRequest(radio: RadioShare(title: song?.title ?? station.name, artist: song?.artist ?? "",
                                                                    station: station, cover: song == nil ? nil : extras.cover))
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 20))
                            .foregroundStyle(Theme.muted)
                            .frame(width: 34, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(tr("Поделиться карточкой"))
                }
                Button { stations.toggleFavourite(station.id) } label: {
                    Image(systemName: fav ? "heart.fill" : "heart")
                        .font(.system(size: 22))
                        .foregroundStyle(fav ? Theme.danger : Theme.muted)
                        .frame(width: 34, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(fav ? tr("Убрать из избранного") : tr("Добавить в избранное"))
            }
            HStack(spacing: 10) {
                Text(song == nil ? station.group ?? station.host : [song?.artist ?? "", station.name].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.system(size: 16))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                if compact {
                    Spacer(minLength: 0)
                    OutputBadges()
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                let f = RadioText.format(live.info)
                Text(f.isEmpty ? station.host : f)
                if let (n, of) = player.radioPlace { Text(tr("{} из {}", "\(n)", "\(of)")) }
            }
            .font(.mono(11))
            .kerning(0.3)
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
            .padding(.top, 2)
        }
    }
}

/// "What is this song?": Shazam listens to the station for a few seconds.
private struct RecognizeButton: View {
    @EnvironmentObject private var settings: Settings
    let live: Radio
    @ObservedObject var recognizer: SongRecognizer
    @ObservedObject var recent: RecentSongs
    let station: String
    let on: Bool
    @State private var asking = false

    var body: some View {
        #if DEBUG
        let _ = RenderCount.shazam += 1
        #endif
        let busy = recognizer.state == .listening || recent.looking
        // a tap: Shazam on what plays now; a long press: a small menu with «What was just playing?».
        // Our own popover with a solid background, not a system menu: the glass of a system menu tunes its text
        // to the moving picture of the music underneath, and the open menu blinked with the beat.
        Group {
            if busy {
                ProgressView().tint(settings.accent)
            } else {
                Image(systemName: "shazam.logo").font(.system(size: 22))
                    .foregroundStyle(recognizer.state == .idle ? Theme.muted : Theme.danger)
            }
        }
        .frame(width: 34, height: 28)
        .contentShape(Rectangle())
        .opacity(on || busy ? 1 : 0.4)
        .onTapGesture { if on, !busy { recognizer.recognize(live, station: station) } }
        .onLongPressGesture(minimumDuration: 0.4) { if on, !busy { asking = true } }
        .sensoryFeedback(.impact(weight: .medium), trigger: asking) { _, new in new }
        // the menu itself is drawn by the player screen over everything (ShazamMenuLayer): a system popover put its own
        // glass frame and arrow around our solid background, and the corners and the arrow did not match
        .anchorPreference(key: ShazamMenuKey.self, value: .bounds) { a in
            guard asking else { return nil }
            return ShazamMenuRequest(anchor: a,
                                     now: { afterMenu { recognizer.recognize(live, station: station) } },
                                     before: { afterMenu { recent.find(live, station: station) } },
                                     close: { asking = false })
        }
        .accessibilityElement()
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(tr("Распознать песню"))
        .accessibilityAction { if on, !busy { recognizer.recognize(live, station: station) } }
        .accessibilityAction(named: tr("Что только что играло?")) { if on, !busy { recent.find(live, station: station) } }
        .sheet(item: $recent.answer) { RecentView(answer: $0) }
        .onAppear { if Self.demoMenu { asking = true } }
    }

    /// The menu goes away first, then the answer comes in a sheet.
    private func afterMenu(_ action: @escaping () -> Void) {
        asking = false
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            action()
        }
    }

    /// For the screenshot: the menu open from the start.
    private static let demoMenu = ProcessInfo.processInfo.arguments.contains("-demo") && ProcessInfo.processInfo.arguments.contains("-shazam-menu")
}

/// The open Shazam menu: where its button is and what its two lines do.
struct ShazamMenuRequest {
    let anchor: Anchor<CGRect>
    let now: () -> Void
    let before: () -> Void
    let close: () -> Void
}

struct ShazamMenuKey: PreferenceKey {
    static var defaultValue: ShazamMenuRequest? { nil }
    static func reduce(value: inout ShazamMenuRequest?, nextValue: () -> ShazamMenuRequest?) { value = value ?? nextValue() }
}

/// The Shazam menu over the whole player screen: a solid card with rounded corners and a small arrow
/// of the same colour pointing at the button; a tap anywhere else closes it.
struct ShazamMenuLayer: View {
    let request: ShazamMenuRequest?

    var body: some View {
        GeometryReader { geo in
            if let r = request {
                let b = geo[r.anchor]
                let width = min(280, geo.size.width - 24)
                let x = min(max(b.midX - width * 0.75, 12), geo.size.width - width - 12)
                ZStack(alignment: .topLeading) {
                    Color.black.opacity(0.001)
                        .ignoresSafeArea()
                        .onTapGesture { r.close() }
                        .accessibilityHidden(true)
                    ShazamMenuCard(request: r, arrowX: b.midX - x)
                        .frame(width: width)
                        .offset(x: x, y: b.maxY + 4)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.15), value: request != nil)
    }
}

private struct ShazamMenuCard: View {
    let request: ShazamMenuRequest
    let arrowX: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ShazamChoice(title: tr("Что сейчас играет?"), symbol: "shazam.logo", action: request.now)
            Rectangle().fill(Theme.line).frame(height: 0.5).padding(.leading, 52)
            ShazamChoice(title: tr("Что только что играло?"), symbol: "clock.arrow.circlepath", action: request.before)
        }
        .padding(.vertical, 4)
        .padding(.top, 9)
        .background {
            MenuBubble(arrowX: arrowX)
                .fill(Theme.raise)
                .overlay { MenuBubble(arrowX: arrowX).stroke(Theme.line, lineWidth: 0.5) }
                .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
        }
    }
}

/// A rounded card with a little arrow on top, drawn as one shape so the fill and the edge match everywhere.
private struct MenuBubble: Shape {
    let arrowX: CGFloat

    func path(in rect: CGRect) -> Path {
        let arrow: CGFloat = 9, half: CGFloat = 10, radius: CGFloat = 18
        let top = rect.minY + arrow
        let x = min(max(arrowX, rect.minX + radius + half), rect.maxX - radius - half)
        var p = Path()
        p.move(to: CGPoint(x: rect.minX + radius, y: top))
        p.addLine(to: CGPoint(x: x - half, y: top))
        p.addQuadCurve(to: CGPoint(x: x, y: rect.minY), control: CGPoint(x: x - 3, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: x + half, y: top), control: CGPoint(x: x + 3, y: rect.minY))
        p.addArc(tangent1End: CGPoint(x: rect.maxX, y: top), tangent2End: CGPoint(x: rect.maxX, y: rect.maxY), radius: radius)
        p.addArc(tangent1End: CGPoint(x: rect.maxX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: rect.maxY), radius: radius)
        p.addArc(tangent1End: CGPoint(x: rect.minX, y: rect.maxY), tangent2End: CGPoint(x: rect.minX, y: top), radius: radius)
        p.addArc(tangent1End: CGPoint(x: rect.minX, y: top), tangent2End: CGPoint(x: rect.maxX, y: top), radius: radius)
        p.closeSubpath()
        return p
    }
}

/// A line of the Shazam menu: a symbol and a question, the whole line is tappable.
private struct ShazamChoice: View {
    @EnvironmentObject private var settings: Settings
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.system(size: 19)).foregroundStyle(settings.accent).frame(width: 24).accessibilityHidden(true)
                Text(title).font(.system(size: 17)).foregroundStyle(Theme.fg)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Records the station into «Files» → «Volna» → «Radio», a file for every song. Sits next to Shazam and the heart, in their look.
private struct RecordButton: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var live: Radio
    @ObservedObject var recorder: RadioRecorder

    var body: some View {
        Button(action: toggle) {
            Image(systemName: recorder.on ? "record.circle.fill" : "record.circle")
                .font(.system(size: 22))
                .foregroundStyle(recorder.on ? Theme.danger : Theme.muted)
                .symbolEffect(.pulse, isActive: recorder.on)
                .frame(width: 34, height: 28)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!recorder.on && live.state != .playing)
        .accessibilityLabel(recorder.on ? tr("Остановить запись") : tr("Записать эфир"))
        .accessibilityIdentifier("recordRadio")
    }

    private func toggle() {
        if recorder.on {
            recorder.stop()
            toast(tr("Запись остановлена. Песни — в «Папках» → «Записи радио»"))
        } else {
            recorder.start(station: player.radio?.name ?? "", title: live.title)
            toast(tr("Пишу эфир: каждая песня — отдельным файлом"))
        }
    }
}

/// How long the broadcast has been recorded; nothing while it is not.
private struct RecordingTime: View {
    @ObservedObject var recorder: RadioRecorder

    var body: some View {
        if let since = recorder.since {
            TimelineView(.periodic(from: since, by: 1)) { c in
                HStack(spacing: 6) {
                    Circle().fill(Theme.danger).frame(width: 7, height: 7)
                    Text(tr("Идёт запись")).font(.system(size: 12, weight: .semibold))
                    Text(formatTime(c.date.timeIntervalSince(since))).font(.mono(12).monospacedDigit())
                }
                .foregroundStyle(Theme.danger)
                .lineLimit(1)
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// In place of the wave: a live broadcast cannot be wound.
struct LiveBlock: View {
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var live: Radio
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var clock: PlaybackClock

    var body: some View {
        let on = player.isPlaying && live.state == .playing
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                if player.isPlaying, !on {
                    ProgressView().controlSize(.small)
                } else {
                    Circle().fill(on ? Theme.danger : Theme.muted).frame(width: 8, height: 8)
                }
                Text(RadioText.state(live, playing: player.isPlaying))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(on ? Theme.fg : Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .accessibilityElement(children: .combine)
            HStack {
                Text(player.isPlaying ? formatTime(clock.time) : " ").foregroundStyle(Theme.muted)
                Spacer()
                Menu {
                    Picker(tr("Радио: буфер"), selection: $settings.v.radioBuffer) {
                        ForEach(Settings.radioBuffers, id: \.self) { Text(tr("{} с", "\(Int($0))")).tag($0) }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(on ? tr("буфер {} с", "\(live.storedSeconds)") : tr("буфер"))
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 9, weight: .semibold))
                    }
                    .foregroundStyle(Theme.muted)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel(tr("Радио: буфер"))
            }
            .font(.mono(12).monospacedDigit())
            // in the very middle of the screen, whatever the widths at the sides
            .overlay { RecordingTime(recorder: live.recorder) }
        }
    }
}

#if DEBUG
/// How many times the radio title and the Shazam button were drawn, for the touch test (launch argument `-renders`).
enum RenderCount {
    static var title = 0
    static var shazam = 0
    static let shown = ProcessInfo.processInfo.arguments.contains("-renders")
}
#endif
