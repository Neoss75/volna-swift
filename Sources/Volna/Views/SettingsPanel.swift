import AppIntents
import AVFoundation
import SwiftUI
import UniformTypeIdentifiers

/// Pages of the settings, grouped on the first screen by what they are about.
enum SettingsPage: String, Hashable, CaseIterable {
    case path, headphones, sound, eq, loudness, playback
    case theme, viz
    case library, wifi, covers, lyrics, listenBrainz
    case alarm, siri, language, stats, backup, whatsNew, help, about

    var title: String {
        switch self {
        case .path: tr("Путь звука и Hi-res")
        case .headphones: tr("Вывод звука")
        case .sound: tr("Обработка звука")
        case .eq: tr("Эквалайзер")
        case .loudness: tr("Выравнивание громкости")
        case .playback: tr("Воспроизведение")
        case .theme: tr("Оформление")
        case .viz: tr("Визуализация")
        case .library: tr("Библиотека и файлы")
        case .wifi: tr("Передача по Wi-Fi")
        case .covers: tr("Обложки")
        case .lyrics: tr("Тексты песен")
        case .listenBrainz: "ListenBrainz"
        case .alarm: tr("Будильник")
        case .siri: tr("Siri и команды")
        case .language: tr("Язык")
        case .stats: tr("Статистика")
        case .backup: tr("Резервная копия")
        case .whatsNew: tr("Что нового")
        case .help: tr("Справка")
        case .about: tr("О приложении")
        }
    }

    var icon: String {
        switch self {
        case .path: "point.topleft.down.to.point.bottomright.curvepath"
        case .headphones: "headphones"
        case .sound: "waveform"
        case .eq: "slider.vertical.3"
        case .loudness: "speaker.wave.2"
        case .playback: "play.circle"
        case .theme: "paintpalette"
        case .viz: "chart.bar.fill"
        case .library: "folder"
        case .wifi: "wifi"
        case .covers: "photo"
        case .lyrics: "text.bubble"
        case .listenBrainz: "paperplane"
        case .alarm: "alarm"
        case .siri: "mic"
        case .language: "globe"
        case .stats: "chart.xyaxis.line"
        case .backup: "externaldrive"
        case .whatsNew: "sparkles"
        case .help: "questionmark.circle"
        case .about: "info.circle"
        }
    }

    static let groups: [(title: String, pages: [SettingsPage])] = [
        ("Аудио", [.path, .headphones, .eq, .sound, .loudness, .playback]),
        ("Графика", [.theme, .viz]),
        ("Музыка", [.library, .wifi, .covers, .lyrics, .listenBrainz]),
        ("Прочее", [.alarm, .siri, .language, .stats, .backup, .whatsNew, .help, .about]),
    ]
}

struct SettingsPanel: View {
    @EnvironmentObject private var ui: UIState

    var body: some View {
        NavigationStack(path: $ui.settingsPath) {
            SettingsRoot()
                .navigationTitle(tr("Настройки"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { closeButton }
                .navigationDestination(for: SettingsPage.self) { page in
                    SettingsPageView(page: page)
                        .navigationTitle(page.title)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { closeButton }
                }
        }
    }

    private var closeButton: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button { ui.panel = nil } label: { Image(systemName: "xmark").foregroundStyle(Theme.fg) }
                .accessibilityLabel(tr("Закрыть"))
        }
    }
}

private struct SettingsRoot: View {
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var headphones: Headphones
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var stats: Stats
    @EnvironmentObject private var scrobbler: ListenBrainz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ForEach(SettingsPage.groups, id: \.title) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(tr(group.title)).font(.display(14, .semibold)).foregroundStyle(Theme.fg).padding(.leading, 4)
                        VStack(spacing: 0) {
                            ForEach(group.pages, id: \.self) { page in
                                NavigationLink(value: page) { row(page) }.buttonStyle(.plain)
                                if page != group.pages.last { Divider().overlay(Theme.line).padding(.leading, 58) }
                            }
                        }
                        .glassCard(18)
                    }
                }
            }
            .padding(16)
        }
        .glassPanel()
    }

    private func row(_ page: SettingsPage) -> some View {
        HStack(spacing: 12) {
            Image(systemName: page.icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(settings.accent)
                .frame(width: 32, height: 32)
                .background(settings.accent.opacity(0.15), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(page.title).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.fg)
                Text(summary(page)).font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            .lineLimit(1)
            Spacer(minLength: 6)
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }

    /// What is set now, so there is no need to open the page to find out.
    private func summary(_ page: SettingsPage) -> String {
        let v = settings.v
        switch page {
        case .eq:
            return v.eqOn ? (settings.preset.map { tr($0.name) } ?? tr("Свой")) : tr("Выключен")
        case .headphones:
            // what is connected now, and the profile when one is working
            let out = SoundPath.Output.now().name
            return headphones.active.map { out + " · " + $0.name } ?? out
        case .sound:
            var p: [String] = []
            if v.bass > 0 { p.append(tr("бас +") + String(format: "%g", v.bass) + tr(" дБ")) }
            if v.treble != 0 { p.append(tr("высокие ") + formatDb(v.treble)) }
            if v.width != 100 { p.append(tr("ширина ") + FXFormat.width(v.width)) }
            if let c = Crossfeed(rawValue: v.crossfeed), c != .off, !v.mono { p.append(tr("кроссфид") + " " + c.name.midSentence) }
            if let r = ReverbRoom(rawValue: v.reverb) { p.append(r.name.midSentence) }
            if v.balance != 0 { p.append(FXFormat.balance(v.balance)) }
            if v.mono { p.append(tr("моно")) }
            p.append(v.limiter ? tr("лимитер включён") : tr("лимитер выключен"))
            return p.joined(separator: " · ")
        case .loudness:
            return v.normalize ? tr("Включено") : tr("Выключено")
        case .playback:
            var p = [v.crossfade > 0 ? tr("кроссфейд {} с", "\(Int(v.crossfade))") : v.gapless ? tr("без пауз") : tr("без кроссфейда")]
            if v.rate != 1 { p.append(FXFormat.rate(v.rate)) }
            if v.semitones != 0 { p.append(tr("тональность {}", FXFormat.semitones(v.semitones))) }
            if player.sleepAt != nil || player.sleepAfterTrack { p.append(tr("таймер сна")) }
            return p.joined(separator: " · ")
        case .path:
            let o = SoundPath.Output.now()
            return o.name + " · " + OutputInfo.khz(o.rate) + (v.direct ? " · " + tr("Прямой вывод").midSentence : "")
        case .alarm:
            return AlarmPage.summary(v)
        case .theme:
            let mode = ["dark": tr("Тёмная"), "light": tr("Светлая")][v.themeMode] ?? tr("Как в системе")
            let look = ButtonLook.of(v.buttons)
            return mode + " · " + tr(Accent.all.first { $0.id == v.accent }?.name ?? "") + (look == .classic ? "" : " · " + look.name.midSentence)
        case .viz:
            return v.viz == .off ? v.viz.name : v.viz.name + " · " + v.vizPalette.name.midSentence
        case .library:
            return plural(library.tracks.count, tr("песня"), tr("песни"), tr("песен")) + " · " + plural(library.playlists.count, tr("плейлист"), tr("плейлиста"), tr("плейлистов"))
        case .wifi:
            return tr("Музыка с компьютера через браузер")
        case .covers:
            return v.onlineArt ? tr("Поиск в iTunes включён") : tr("Поиск выключен")
        case .lyrics:
            return v.lyricsOn ? tr("Показан вместо обложки") : tr("Открывается кнопкой на главном экране")
        case .listenBrainz:
            return scrobbler.user.map { tr("Подключено: {}", $0) } ?? tr("История прослушиваний, выключено")
        case .siri:
            return tr("Включи избранное в Волне")
        case .language:
            return v.language == "system" ? tr("Как в системе") : Lang.current.name
        case .stats:
            return stats.data.total < 1 ? tr("Пока ничего не прослушано") : tr("Всего ") + formatSpan(stats.data.total)
        case .backup:
            return library.waiting.isEmpty ? tr("Всё, кроме музыки и обложек") : tr("Ждут своих файлов: ") + plural(library.waiting.count, tr("песня"), tr("песни"), tr("песен"))
        case .whatsNew:
            return tr("Версия ") + (WhatsNew.releases.first?.version ?? "")
        case .help:
            return tr("Что умеет Волна и где это найти.")
        case .about:
            return tr("Волна ") + AppInfo.version
        }
    }
}

enum AppInfo {
    static var version: String {
        let i = Bundle.main.infoDictionary
        return "\(i?["CFBundleShortVersionString"] as? String ?? "") (\(i?["CFBundleVersion"] as? String ?? ""))"
    }
}

enum FXFormat {
    static func balance(_ v: Double) -> String { v == 0 ? tr("центр") : (v < 0 ? tr("Л ") : tr("П ")) + "\(Int(abs(v)))%" }
    static func rate(_ v: Double) -> String { String(format: "%.2f×", v) }
    static func semitones(_ v: Double) -> String { v == 0 ? tr("обычная") : String(format: "%+d", Int(v)) }
    static func width(_ v: Double) -> String { v == 0 ? tr("моно") : v == 100 ? tr("обычная") : "\(Int(v))%" }
}

/// A titled block inside a settings page.
struct Block<Content: View>: View {
    let title: String?
    @ViewBuilder let content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title { Text(title).font(.display(14, .semibold)).foregroundStyle(Theme.fg) }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .glassCard(18)
    }
}

private struct SettingsPageView: View {
    let page: SettingsPage

    var body: some View {
        Group {
            switch page {
            case .eq: EQPanel()
            case .stats: StatsPanel()
            default:
                ScrollView {
                    VStack(spacing: 14) {
                        switch page {
                        case .path: SoundPathPage()
                        case .headphones: HeadphonesPage()
                        case .sound: SoundPage()
                        case .loudness: LoudnessPage()
                        case .playback: PlaybackPage()
                        case .theme: ThemePage()
                        case .viz: VizPage()
                        case .library: LibraryPage()
                        case .wifi: WifiPage()
                        case .covers: CoversPage()
                        case .lyrics: LyricsPage()
                        case .listenBrainz: ListenBrainzPage()
                        case .alarm: AlarmPage()
                        case .siri: SiriPage()
                        case .language: LanguagePage()
                        case .backup: BackupPage()
                        case .whatsNew: WhatsNewPage()
                        case .help: HelpPage()
                        default: AboutPage()
                        }
                    }
                    .padding(16)
                }
            }
        }
        .glassPanel()
    }
}

// MARK: - Аудио

private struct SoundPage: View {
    @EnvironmentObject private var settings: Settings

    var body: some View {
        Block(tr("Тембр")) {
            SliderRow(label: tr("Усиление баса"), value: $settings.v.bass, range: 0...12, step: 0.5, format: formatDb)
            SliderRow(label: tr("Высокие"), value: $settings.v.treble, range: -9...9, step: 0.5, format: formatDb)
            NavigationLink(value: SettingsPage.eq) { Text(tr("Открыть эквалайзер")) }.buttonStyle(.glass)
        }
        Block(tr("Стерео")) {
            SliderRow(label: tr("Баланс"), value: $settings.v.balance, range: -100...100, step: 5, format: FXFormat.balance)
            SliderRow(label: tr("Ширина стерео"), value: $settings.v.width, range: 0...200, step: 10, format: FXFormat.width)
                .disabled(settings.v.mono)
            Hint(tr("Больше 100% — звук шире, инструменты расходятся по сторонам. Меньше — уже, 0% — почти моно."))
            SwitchRow(label: tr("Моно"), on: $settings.v.mono)
            Hint(tr("Оба наушника играют одно и то же: удобно с одним наушником или когда одно ухо слышит хуже."))
        }
        Block(tr("Кроссфид для наушников")) {
            Flow {
                ForEach(Crossfeed.allCases) { c in
                    Chip(text: c.name, on: settings.v.crossfeed == c.rawValue) { settings.v.crossfeed = c.rawValue }
                }
            }
            .disabled(settings.v.mono)
            Hint(tr("Каждое ухо слышит и другой канал, тише и мягче, как от колонок в комнате. Голова меньше устаёт от старых записей, где инструменты разведены строго влево и вправо."))
        }
        Block(tr("Реверберация")) {
            Picker(tr("Помещение"), selection: $settings.v.reverb) {
                Text(tr("Выключена")).tag("off")
                ForEach(ReverbRoom.allCases) { Text($0.name).tag($0.rawValue) }
            }
            .pickerStyle(.menu)
            if settings.v.reverb != "off" {
                SliderRow(label: tr("Сила эха"), value: $settings.v.reverbMix, range: 5...60, step: 5) { "\(Int($0))%" }
            }
            Hint(tr("Добавляет эхо помещения: от маленькой комнаты до собора."))
        }
        Block(tr("Защита от искажений")) {
            SwitchRow(label: tr("Лимитер"), on: $settings.v.limiter)
            Hint(tr("Убирает хрип, когда бас или эквалайзер сильно подняты."))
        }
        Button(tr("Сбросить обработку")) {
            settings.v.bass = 0
            settings.v.treble = 0
            settings.v.width = 100
            settings.v.crossfeed = 0
            settings.v.reverb = "off"
            settings.v.reverbMix = 20
            settings.v.balance = 0
            settings.v.mono = false
            settings.v.limiter = true
        }
        .buttonStyle(.glass)
    }
}

private struct LoudnessPage: View {
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var analyzer: Analyzer

    var body: some View {
        Block {
            SwitchRow(label: tr("Выравнивать громкость между песнями"), on: $settings.v.normalize)
            Hint(tr("Плеер один раз измеряет громкость каждой песни и подстраивает её, чтобы тихие и громкие треки звучали одинаково. Сами файлы не меняются."))
        }
        Block(tr("Теги ReplayGain")) {
            Picker(tr("Теги ReplayGain"), selection: $settings.v.replayGain) {
                Text(tr("Не использовать")).tag("off")
                Text(tr("По песне")).tag("track")
                Text(tr("По альбому")).tag("album")
            }
            .pickerStyle(.segmented)
            Hint(tr("Если громкость уже записана в файле (foobar2000, MusicBrainz Picard и другие программы), Волна возьмёт её оттуда. «По альбому» сохраняет разницу между тихими и громкими песнями одного альбома. Где тегов нет, работает своё измерение."))
            let tagged = library.tracks.filter { $0.rgTrack != nil || $0.rgAlbum != nil }.count
            Hint(tr("Теги есть у {} из {}", "\(tagged)", "\(library.tracks.count)"))
        }
        Block(tr("Измерения")) {
            let done = library.tracks.filter { $0.gainDb != nil }.count
            Hint(tr("Измерено {} из {}", "\(done)", "\(library.tracks.count)") + (analyzer.left > 0 ? tr(" · идёт измерение…") : ""))
            if let t = player.current, let g = settings.v.gain(t) {
                let fromTags = settings.v.replayGain != "off" && ReplayGain.gain(t, album: settings.v.replayGain == "album") != nil
                Hint(tr("Текущая песня: ") + formatDb(g) + (fromTags ? tr(" (из тегов ReplayGain)") : ""))
            }
            Button(tr("Измерить всю библиотеку")) { measureAll() }.buttonStyle(.glass)
        }
    }

    private func measureAll() {
        let l = library.tracks.filter { $0.needsMeasuring && $0.bad != true }
        if l.isEmpty {
            toast(tr("Вся библиотека уже измерена"))
            return
        }
        for t in l { analyzer.request(t, first: false) }
        toast(tr("Измеряю громкость: ") + plural(l.count, tr("песня"), tr("песни"), tr("песен")))
    }
}

private struct PlaybackPage: View {
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var player: Player

    var body: some View {
        Block(tr("При запуске")) {
            SwitchRow(label: tr("Сразу играть то, что играло до закрытия"), on: $settings.v.playAtLaunch)
            Hint(tr("Волна откроется и продолжит песню с того же места или включит ту же станцию."))
        }
        Block(tr("Наушники")) {
            SwitchRow(label: tr("Играть при подключении наушников"), on: $settings.v.playOnConnect)
            Hint(tr("Работает, пока Волна открыта на экране: она продолжит песню или станцию. Во время звонка и когда играет другое приложение, она не включится. Колонку Bluetooth и машину без CarPlay iPhone не отличает от наушников."))
        }
        Block(tr("Если Волна свёрнута или закрыта")) {
            Hint(tr("Волну на паузе iPhone усыпляет, и подключения наушников она не видит. Музыку включит сам iPhone, если один раз настроить автоматизацию:"))
            Hint(tr("1. В приложении «Команды» откройте «Автоматизация», нажмите «+» и выберите «Bluetooth»."))
            Hint(tr("2. Выберите свои наушники и отметьте «Запускать сразу»."))
            Hint(tr("3. Нажмите «Далее» и добавьте действие Волны «Продолжить музыку»."))
            Button(tr("Открыть «Команды»")) { openURL(URL(string: "shortcuts://")!) }.buttonStyle(.glass)
        }
        Block(tr("Тихий старт")) {
            SwitchRow(label: tr("Начинать тихо и плавно прибавлять звук"), on: $settings.v.softStart)
            Hint(tr("Когда музыка включается сама: при запуске, при подключении наушников или действием «Продолжить музыку». За 10 секунд звук дорастает до громкости, которая стоит на iPhone."))
        }
        Block(tr("Переход между песнями")) {
            SliderRow(label: tr("Кроссфейд"), value: $settings.v.crossfade, range: 0...12, step: 1) { $0 == 0 ? tr("выкл") : tr("{} с", "\(Int($0))") }
            Hint(tr("Конец песни плавно затухает, а следующая нарастает поверх него. Работает при автоматическом переходе. Кнопки «вперёд» и «назад» и свайп по обложке переключают сразу."))
        }
        Block(tr("Без пауз")) {
            SwitchRow(label: tr("Песни без пауз между собой"), on: $settings.v.gapless)
            Hint(tr("Следующая песня начинается ровно в конце предыдущей: важно для концертов и альбомов, где музыка не прерывается. Работает, когда кроссфейд выключен и у обеих песен одинаковая частота и число каналов."))
            SwitchRow(label: tr("Пропускать тишину в начале и в конце"), on: $settings.v.trimSilence)
            Hint(tr("Если в начале или в конце песни есть тишина дольше пары десятых секунды, она не играет, и следующая песня начинается сразу. Тишина находится вместе с волной песни, обычно заранее, но если включить новую песню вручную, может сработать только со второго раза."))
        }
        Block(tr("Скорость")) {
            SliderRow(label: tr("Скорость"), value: $settings.v.rate, range: 0.5...2, step: 0.05, format: FXFormat.rate)
            SwitchRow(label: tr("Сохранять высоту тона"), on: $settings.v.keepPitch)
            if settings.v.rate != 1 {
                Button(tr("Обычная скорость")) { settings.v.rate = 1 }.buttonStyle(.glass)
            }
        }
        Block(tr("Тональность")) {
            SliderRow(label: tr("Тональность"), value: $settings.v.semitones, range: -6...6, step: 1, format: FXFormat.semitones)
            Hint(tr("Выше или ниже на полутоны, скорость при этом не меняется. Удобно, чтобы подпевать в своей тональности."))
            if settings.v.semitones != 0 {
                Button(tr("Обычная тональность")) { settings.v.semitones = 0 }.buttonStyle(.glass)
            }
        }
        Block(tr("Радио: буфер")) {
            Flow {
                ForEach(Settings.radioBuffers, id: \.self) { s in
                    Chip(text: tr("{} с", "\(Int(s))"), on: settings.v.radioBuffer == s) { settings.v.radioBuffer = s }
                }
            }
            Hint(tr("Столько звука плеер набирает, прежде чем заиграть. Больше буфер: реже прерывается при плохой связи, но станция дольше включается."))
        }
        Block(tr("Таймер сна")) {
            Flow {
                Chip(text: tr("Выключен"), on: player.sleepAt == nil && !player.sleepAfterTrack) { player.sleep(minutes: nil) }
                ForEach([15, 30, 45, 60], id: \.self) { m in
                    Chip(text: m == 60 ? tr("1 час") : tr("{} минут", "\(m)"), on: false) {
                        player.sleep(minutes: m)
                        toast(tr("Таймер сна: {} минут", "\(m)"))
                    }
                }
                Chip(text: tr("После трека"), on: player.sleepAfterTrack) { player.sleepAfterThisTrack() }
            }
            SleepAtRow()
            SleepNote()
        }
    }
}

/// The sleep timer at a clock time: today, or tomorrow when that time has passed.
private struct SleepAtRow: View {
    @EnvironmentObject private var player: Player
    @State private var time = Date().addingTimeInterval(3600)

    var body: some View {
        HStack(spacing: 12) {
            DatePicker(tr("Остановить в"), selection: $time, displayedComponents: .hourAndMinute)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.fg)
            Button(tr("Поставить")) {
                let c = Calendar.current.dateComponents([.hour, .minute], from: time)
                var at = Calendar.current.date(bySettingHour: c.hour ?? 0, minute: c.minute ?? 0, second: 0, of: Date()) ?? time
                if at <= Date() { at = Calendar.current.date(byAdding: .day, value: 1, to: at) ?? at }
                player.sleep(at: at)
                toast(tr("Таймер сна: остановлю в {}", at.formatted(date: .omitted, time: .shortened)))
            }
            .buttonStyle(.glass)
        }
    }
}

/// The alarm clock: time, days, the sound and what plays after waking up.
private struct AlarmPage: View {
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var stations: Stations
    @State private var problem: String?
    @State private var applying: Task<Void, Never>?

    /// Monday first.
    static let week = [2, 3, 4, 5, 6, 7, 1]

    static func dayName(_ d: Int) -> String {
        [2: tr("Пн"), 3: tr("Вт"), 4: tr("Ср"), 5: tr("Чт"), 6: tr("Пт"), 7: tr("Сб"), 1: tr("Вс")][d] ?? ""
    }

    static func summary(_ v: Settings.Values) -> String {
        guard v.alarmOn else { return tr("Выключен") }
        let days = Set(v.alarmDays)
        let when: String
        switch days {
        case []: when = tr("один раз")
        case [2, 3, 4, 5, 6]: when = tr("по будням")
        case [1, 7]: when = tr("по выходным")
        case Set(1...7): when = tr("каждый день")
        default: when = week.filter { days.contains($0) }.map(dayName).joined(separator: " ")
        }
        return String(format: "%02d:%02d", v.alarmHour, v.alarmMinute) + " · " + when
    }

    private var time: Binding<Date> {
        Binding(get: { Calendar.current.date(bySettingHour: settings.v.alarmHour, minute: settings.v.alarmMinute, second: 0, of: Date()) ?? Date() },
                set: {
                    let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                    settings.v.alarmHour = c.hour ?? 7
                    settings.v.alarmMinute = c.minute ?? 0
                })
    }

    /// Everything the system alarm depends on.
    private var key: String {
        let v = settings.v
        return "\(v.alarmOn) \(v.alarmHour) \(v.alarmMinute) \(v.alarmDays.sorted()) \(v.alarmSong) \(settings.v.accent)"
    }

    var body: some View {
        Block(tr("Будильник")) {
            SwitchRow(label: tr("Будить в это время"), on: $settings.v.alarmOn)
            DatePicker(tr("Время"), selection: time, displayedComponents: .hourAndMinute)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.fg)
            Flow {
                ForEach(Self.week, id: \.self) { d in
                    Chip(text: Self.dayName(d), on: settings.v.alarmDays.contains(d)) {
                        if let i = settings.v.alarmDays.firstIndex(of: d) { settings.v.alarmDays.remove(at: i) } else { settings.v.alarmDays.append(d) }
                    }
                }
            }
            Hint(settings.v.alarmDays.isEmpty ? tr("Дни не выбраны: будильник прозвонит один раз.")
                                              : tr("Звонит как будильник iPhone: и в беззвучном режиме, и в «Не беспокоить»."))
            if let problem {
                Text(problem).font(.system(size: 13)).foregroundStyle(.red).frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onChange(of: key) { schedule() }
        Block(tr("Звонок")) {
            Flow {
                Chip(text: tr("Стандартный звук"), on: settings.v.alarmSong.isEmpty) { settings.v.alarmSong = "" }
                if let t = player.current {
                    Chip(text: tr("Песня, что играет сейчас"), on: settings.v.alarmSong == t.id.uuidString) { settings.v.alarmSong = t.id.uuidString }
                }
            }
            if let t = UUID(uuidString: settings.v.alarmSong).flatMap({ library.track($0) }) {
                Label(t.artist.isEmpty ? t.title : t.artist + " — " + t.title, systemImage: "music.note")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(settings.accent)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            Hint(tr("Звучат первые 30 секунд песни. Чтобы выбрать другую, включите её и вернитесь сюда."))
        }
        Block(tr("После «Слушать»")) {
            Flow {
                ForEach([("song", tr("Песня будильника")), ("favourites", tr("Избранное")), ("all", tr("Вся музыка вперемешку"))]
                        + library.playlists.map { ("playlist:" + $0.id.uuidString, $0.name) }, id: \.0) { m in
                    Chip(text: m.1, on: settings.v.alarmMusic == m.0) { settings.v.alarmMusic = m.0 }
                }
            }
            if !alarmStations.isEmpty {
                Text(tr("Радио")).font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
                Flow {
                    ForEach(alarmStations) { s in
                        Chip(text: s.name, on: settings.v.alarmMusic == "station:" + s.id.uuidString) { settings.v.alarmMusic = "station:" + s.id.uuidString }
                    }
                }
            }
            Flow {
                ForEach([(0.0, tr("Сразу громко")), (30, tr("30 секунд")), (60, tr("1 минута")), (180, tr("3 минуты"))], id: \.0) { r in
                    Chip(text: r.1, on: settings.v.alarmRise == r.0) { settings.v.alarmRise = r.0 }
                }
            }
            Hint(tr("Нажмите «Слушать» на будильнике: Волна откроется и включит то, что выбрано здесь. Если не выбрано «Сразу громко», громкость будет нарастать плавно."))
        }
        Block(tr("Музыка без звонка")) {
            Hint(tr("Чтобы музыка включалась сама: приложение «Команды» → «Автоматизация» → «Время суток» → «Запускать сразу» → действие Волны «Разбудить музыкой»."))
        }
    }

    /// The station playing now and the favourite ones, and the one already chosen.
    private var alarmStations: [Station] {
        var out: [Station] = []
        let chosen = settings.v.alarmMusic.hasPrefix("station:") ? stations.station(UUID(uuidString: String(settings.v.alarmMusic.dropFirst(8)))) : nil
        for s in [chosen, player.radio].compactMap({ $0 }) + stations.all.filter({ $0.favourite == true }) where !out.contains(where: { $0.id == s.id }) {
            out.append(s)
        }
        return Array(out.prefix(12))
    }

    private func schedule() {
        applying?.cancel()
        applying = Task {
            try? await Task.sleep(for: .milliseconds(700))
            if Task.isCancelled { return }
            problem = await WakeAlarm.apply(settings, library)
        }
    }
}

/// Where the sound goes right now and at what rate.
struct OutputInfo: Equatable {
    let device: String
    let rate: Double
    let digital: Bool

    @MainActor
    static func now() -> OutputInfo {
        let s = AVAudioSession.sharedInstance()
        return OutputInfo(device: s.currentRoute.outputs.first?.portName ?? "—", rate: s.sampleRate, digital: AudioGraph.digitalPort != nil)
    }

    var rateText: String { Self.khz(rate) }

    /// The song is better than CD quality and goes to a wired DAC at its own rate.
    func plays(_ t: Track?) -> Bool {
        guard digital, let t, t.isHiRes, let sr = t.sampleRate else { return false }
        return abs(sr - rate) < 1
    }

    static func khz(_ r: Double) -> String { String(format: tr("%g кГц"), (r / 100).rounded() / 10) }
}

// MARK: - Графика

private struct ThemePage: View {
    @EnvironmentObject private var settings: Settings

    var body: some View {
        Block(tr("Тема")) {
            Flow {
                ForEach([("system", tr("Как в системе")), ("dark", tr("Тёмная")), ("light", tr("Светлая"))], id: \.0) { m in
                    Chip(text: m.1, on: settings.v.themeMode == m.0) { settings.v.themeMode = m.0 }
                }
            }
        }
        Block(tr("Цвет")) {
            Flow {
                ForEach(Accent.all) { a in
                    Chip(text: tr(a.name), dot: a.color, on: settings.v.accent == a.id) { settings.v.accent = a.id }
                }
            }
        }
        Block(tr("Стекло интерфейса")) {
            SliderRow(label: tr("Прозрачность панелей"), value: $settings.v.glassUI, range: 0...1, step: 0.05) { $0 == 0 ? tr("Выключено") : "\(Int(($0 * 100).rounded())) %" }
            Hint(tr("Панели и карточки становятся полупрозрачными, а на главном экране за ними виден размытый фон из обложки. На «Выключено» они непрозрачные."))
        }
        Block(tr("Кнопки плеера")) {
            Flow {
                ForEach(ButtonLook.allCases) { l in
                    Chip(text: l.name, on: settings.v.buttons == l.rawValue) { settings.v.buttons = l.rawValue }
                }
            }
            if settings.v.buttons != ButtonLook.classic.rawValue {
                SliderRow(label: tr("Прозрачность"), value: $settings.v.glass, range: 0...1, step: 0.05) { "\(Int(($0 * 100).rounded())) %" }
                Hint(tr("Если в настройках iPhone включено «Понижение прозрачности», кнопки становятся непрозрачными."))
            }
            // the real buttons and menu, to see the choice at once
            Transport()
                .allowsHitTesting(false)
                .padding(.vertical, 6)
            MenuBar()
                .allowsHitTesting(false)
            SwitchRow(label: tr("Кнопка «Поделиться» рядом с сердечком"), on: $settings.v.shareButton)
            SwitchRow(label: tr("Кнопка записи радио рядом с Shazam"), on: $settings.v.recordButton)
        }
        Block(tr("Нижнее меню")) {
            menuSwitch(tr("Очередь"), "queue")
            menuSwitch(tr("Текст песни"), "lyrics")
            menuSwitch(tr("Эквалайзер"), "eq")
            menuSwitch(tr("Громкость"), "volume")
            Hint(tr("Песни, радио и настройки остаются всегда. Эквалайзер и текст песни есть и в настройках, громкость меняется кнопками iPhone."))
        }
        Block(tr("Отклик")) {
            SwitchRow(label: tr("Лёгкая вибрация при нажатиях"), on: $settings.v.haptics)
            Hint(tr("Телефон слегка отзывается на кнопки плеера, смахивание обложки и лайк."))
        }
    }
}

extension ThemePage {
    /// A button of the bottom menu shown or taken away.
    fileprivate func menuSwitch(_ label: String, _ key: String) -> some View {
        SwitchRow(label: label, on: Binding(
            get: { !settings.v.menuHidden.contains(key) },
            set: { on in
                settings.v.menuHidden.removeAll { $0 == key }
                if !on { settings.v.menuHidden.append(key) }
            }))
    }
}

private struct VizPage: View {
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var player: Player
    @EnvironmentObject private var ui: UIState

    var body: some View {
        Block(tr("Как выглядит")) {
            switch settings.v.viz {
            case .off:
                Hint(tr("Визуализация выключена."))
            case .ring:
                HStack {
                    Spacer()
                    RingCover(track: player.current, station: player.radio, side: 220)
                    Spacer()
                }
            default:
                VizStrip()
            }
            if !player.isPlaying, settings.v.viz != .off { Hint(tr("Включите песню, чтобы увидеть движение.")) }
        }
        Block(tr("Цвета")) {
            Flow {
                ForEach(VizColors.allCases) { c in
                    Chip(text: c.name, on: settings.v.vizPalette == c) { settings.v.vizPalette = c }
                }
            }
            if settings.v.vizPalette != .accent {
                LinearGradient(gradient: settings.v.vizPalette.gradient, startPoint: .leading, endPoint: .trailing)
                    .frame(height: 8)
                    .clipShape(Capsule())
                HStack {
                    Text(settings.v.vizPalette == .rainbow ? tr("низкие") : tr("тихо"))
                    Spacer()
                    Text(settings.v.vizPalette == .rainbow ? tr("высокие") : tr("громко"))
                }
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)
            }
        }
        Block(tr("Режим")) {
            Flow {
                ForEach(VizMode.allCases) { m in
                    Chip(text: m.name, on: settings.v.viz == m) { settings.v.viz = m }
                }
            }
            Hint(tr("На главном экране нажатие на визуализацию меняет режим, долгое нажатие — цвета."))
        }
        Block(tr("Заставка")) {
            SwitchRow(label: tr("Включать заставку"), on: $settings.v.saverOn)
            Hint(tr("Если играет музыка и вы столько не касаетесь экрана, визуализация открывается на весь экран. Нажатие возвращает плеер. Поверх списков, настроек и текста песни заставка не появляется."))
            if settings.v.saverOn {
                Flow {
                    ForEach([(10, tr("10 секунд")), (20, tr("20 секунд")), (30, tr("30 секунд")), (60, tr("1 минута"))], id: \.0) { s in
                        Chip(text: s.1, on: settings.v.saver == s.0) { settings.v.saver = s.0 }
                    }
                }
                Flow {
                    ForEach([VizMode.off] + VizMode.allCases.filter { $0 != .off }) { m in
                        Chip(text: m == .off ? tr("Как на главном экране") : m.name, on: settings.v.saverViz == m) { settings.v.saverViz = m }
                    }
                }
                SwitchRow(label: tr("Не гасить экран во время заставки"), on: $settings.v.saverAwake)
                Hint(tr("Если выключено, iPhone погаснет сам через время из своих настроек («Экран и яркость → Автоблокировка»), музыка при этом играет дальше. Если включено, экран не гаснет и батарея садится быстрее."))
                Button(tr("Показать сейчас")) {
                    ui.panel = nil
                    ui.saver = true
                }
                .buttonStyle(.glass)
                .disabled(!player.isPlaying)
            }
        }
    }
}

// MARK: - Музыка

private struct LibraryPage: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var ui: UIState
    @State private var duplicates = false

    @EnvironmentObject private var settings: Settings

    var body: some View {
        Block(tr("Сейчас в плеере")) {
            line(tr("Песни"), "\(library.tracks.count)")
            line(tr("В избранном"), "\(library.tracks.filter { library.isFavourite($0.id) }.count)")
            line(tr("Плейлисты"), "\(library.playlists.count)")
            line(tr("Общий размер файлов"), String(format: tr("%.0f МБ"), Double(library.tracks.reduce(0) { $0 + ($1.size ?? 0) }) / 1_048_576))
        }
        Block(tr("Папки")) {
            SwitchRow(label: tr("Искать новые песни при запуске"), on: $settings.v.refreshFolders)
            if library.folders.isEmpty {
                Hint(tr("Папок пока нет. Добавьте папку целиком, и новые песни из неё будут появляться сами."))
            } else {
                Hint(tr("Папок: {}. Песни, которые вы убрали из плеера, при обновлении не возвращаются.", "\(library.folders.count)"))
                Button(library.refreshing ? tr("Ищу…") : tr("Обновить сейчас")) { Task { await library.refreshFolders(quiet: false) } }
                    .buttonStyle(.glass)
                    .disabled(library.refreshing)
            }
        }
        Block(tr("Дубликаты")) {
            let n = library.duplicates().reduce(0) { $0 + $1.count - 1 }
            Hint(n == 0 ? tr("Одинаковых песен нет.") : tr("Лишних копий: {}.", "\(n)"))
            Button(tr("Найти дубликаты")) { duplicates = true }.buttonStyle(.glass)
            Hint(tr("Одинаковые — это те же исполнитель, название и длина. Волна предложит оставить лучшую копию, лишние уберёт из плеера, а их лайки, плейлисты и статистику передаст оставленной."))
        }
        .sheet(isPresented: $duplicates) { DuplicatesView() }
        Block(tr("Добавить")) {
            HStack {
                Button(tr("Файлы")) { ui.add(.files) }.buttonStyle(.glass)
                Button(tr("Папку целиком")) { ui.add(.folder) }.buttonStyle(.glass)
            }
            Hint(tr("Песни не копируются: плеер играет их там, где они лежат в «Файлах». Удаление из списка эти файлы не трогает; удаляются только записи радио и песни, присланные по Wi-Fi или через «Поделиться». Если переместить или удалить файл, песня перестанет открываться."))
        }
    }

    private func line(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.fg)
            Spacer()
            Text(value).font(.mono(13)).foregroundStyle(Theme.muted)
        }
    }
}

private struct CoversPage: View {
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var covers: CoverFinder

    var body: some View {
        Block {
            SwitchRow(label: tr("Искать обложки в интернете"), on: $settings.v.onlineArt)
            Hint(tr("Для песен без своей обложки плеер ищет её в каталоге iTunes. Туда отправляются только исполнитель, альбом и название песни. Найденная обложка сохраняется и дальше видна без интернета."))
        }
        Block(tr("Библиотека")) {
            let found = library.tracks.filter { $0.artOnline == true && $0.hasArtwork }.count, no = library.tracks.filter { !$0.hasArtwork }.count
            Hint(tr("Найдено обложек: {}. Без обложки: ", "\(found)") + plural(no, tr("песня"), tr("песни"), tr("песен")) + ".")
            if covers.left > 0 {
                Hint(tr("Идёт поиск, осталось {}. iTunes отвечает не чаще раза в 3 секунды, так что это займёт несколько минут.", "\(covers.left)"))
            }
            Button(tr("Найти для всей библиотеки")) { covers.findAll() }.buttonStyle(.glass)
        }
        ArtistPhotosBlock()
        RadioExtrasBlock()
    }
}

private struct ArtistPhotosBlock: View {
    @EnvironmentObject private var settings: Settings
    @ObservedObject private var photos = ArtistPhotos.shared

    var body: some View {
        Block(tr("Фото исполнителей")) {
            SwitchRow(label: tr("Искать фото исполнителей"), on: $settings.v.artistPhotos)
            Hint(tr("Во вкладке «Исполнители» плеер показывает фото из каталога Deezer. Туда отправляется только имя исполнителя. Найденное фото сохраняется на телефоне."))
            Hint(tr("Найдено фото: {}", "\(photos.found)"))
            Button(tr("Искать заново")) { photos.reset() }.buttonStyle(.glass)
        }
    }
}

private struct LyricsPage: View {
    @EnvironmentObject private var settings: Settings

    var body: some View {
        Block {
            SwitchRow(label: tr("Показывать текст вместо обложки"), on: $settings.v.lyricsOn)
            Hint(tr("Текст открывается и кнопкой с облачком внизу главного экрана. Строки с временем подсвечиваются в такт песне, нажатие на строку перематывает к ней."))
        }
        Block(tr("Поиск")) {
            SwitchRow(label: tr("Искать текст сам"), on: $settings.v.lyricsAuto)
            Hint(tr("Когда начинается песня без текста, Волна один раз спрашивает о ней lrclib.net и сохраняет найденное. Отправляются название, исполнитель и длительность. По умолчанию выключено."))
        }
        Block(tr("Откуда берётся текст")) {
            Hint(tr("Из самого файла, из файла .lrc с тем же именем, с сайта lrclib.net — по нажатию «Найти в интернете» или сам, если включён поиск выше, — или вставленный вручную. На lrclib.net отправляются название, исполнитель и длительность песни."))
        }
        RadioExtrasBlock()
    }
}

/// The same switch on the covers page and on the lyrics page.
private struct RadioExtrasBlock: View {
    @EnvironmentObject private var settings: Settings

    var body: some View {
        Block(tr("Радио")) {
            SwitchRow(label: tr("Обложки и тексты для радио"), on: $settings.v.radioExtras)
            Hint(tr("Когда станция сообщает, какая песня играет, Волна ищет её обложку в iTunes. Текст ищется на lrclib.net, только когда вы нажимаете «Найти в интернете» на экране текста (кнопка с облачком). Отправляются только исполнитель и название. По умолчанию выключено."))
        }
    }
}

private struct ListenBrainzPage: View {
    @EnvironmentObject private var scrobbler: ListenBrainz
    @EnvironmentObject private var settings: Settings
    @State private var token = ""
    @State private var busy = false
    @State private var problem: String?

    var body: some View {
        Block {
            Hint(tr("ListenBrainz — открытый сервис MusicBrainz: собирает историю прослушиваний, показывает статистику и советует новую музыку. Когда песня прослушана наполовину или четыре минуты, Волна отправляет туда исполнителя, название, альбом и длительность. Радио не отправляется. По умолчанию выключено."))
        }
        if let user = scrobbler.user {
            Block(tr("Подключено")) {
                Text(tr("Профиль: {}", user)).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.fg)
                Hint(scrobbler.waiting.isEmpty ? tr("Отправлено: {}", "\(scrobbler.sent)")
                     : tr("Отправлено: {} · ждут интернета: {}", "\(scrobbler.sent)", "\(scrobbler.waiting.count)"))
                if let url = URL(string: "https://listenbrainz.org/user/" + (user.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? user) + "/") {
                    Link(destination: url) { Text(tr("Открыть профиль")) }.buttonStyle(.glass)
                }
                Button(tr("Отключить")) { scrobbler.disconnect() }.buttonStyle(.glass).tint(Theme.danger)
            }
        } else {
            Block(tr("Подключение")) {
                Hint(tr("Войдите на listenbrainz.org (подойдёт аккаунт MusicBrainz), откройте «Settings», скопируйте User token и вставьте его сюда. Токен хранится в связке ключей iPhone и не попадает в резервную копию."))
                if let url = URL(string: "https://listenbrainz.org/settings/") {
                    Link(destination: url) { Text(tr("Открыть listenbrainz.org")) }.buttonStyle(.glass)
                }
                SecureField(tr("Токен"), text: $token)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(10)
                    .background(Theme.raise, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityIdentifier("listenBrainzToken")
                Button {
                    connect()
                } label: {
                    if busy { ProgressView() } else { Text(tr("Подключить")) }
                }
                .buttonStyle(.glassProminent)
                .tint(settings.accent)
                .disabled(busy || token.trimmingCharacters(in: .whitespaces).isEmpty)
                if let problem { Text(problem).font(.system(size: 13)).foregroundStyle(Theme.danger) }
            }
        }
    }

    private func connect() {
        busy = true
        problem = nil
        Task {
            do {
                try await scrobbler.connect(token: token)
                token = ""
                toast(tr("ListenBrainz подключён"))
            } catch ListenBrainz.Failure.network {
                problem = tr("Нет связи с ListenBrainz. Проверьте интернет")
            } catch {
                problem = tr("ListenBrainz не принял токен. Скопируйте его ещё раз")
            }
            busy = false
        }
    }
}

// MARK: - Прочее

private struct SiriPage: View {
    private var phrases: [String] {
        [tr("Включи избранное в Волне"), tr("Перемешай музыку в Волне"), tr("Включи музыку в Волне"),
         tr("Включи песню … в Волне"), tr("Включи исполнителя … в Волне"), tr("Включи плейлист … в Волне"), tr("Включи радио … в Волне"),
         tr("Таймер сна 30 минут в Волне"), tr("Эквалайзер Рок в Волне"), tr("Добавь в избранное в Волне")]
    }

    var body: some View {
        Block(tr("Что можно сказать")) {
            ForEach(phrases, id: \.self) { p in
                Text(p).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.fg)
            }
            Hint(tr("Название плеера в фразе обязательно. Пауза, следующая песня и громкость работают и без него, для того, что уже играет."))
            Hint(tr("Фразы работают на языке Siri: русском, английском, немецком или французском. Украинского и польского у Siri пока нет."))
        }
        Block(tr("Команды")) {
            Hint(tr("Эти же действия есть в приложении «Команды»: там их можно повесить на кнопку «Действие» или в автоматизацию."))
            ShortcutsLink()
        }
        Block(tr("Пункт управления")) {
            Hint(tr("Кнопки «Волны» можно добавить в Пункт управления и на экран блокировки: играть или пауза, следующая песня, эквалайзер, избранное, радио, Shazam на радио. Откройте Пункт управления, нажмите «+», затем «Добавить элемент» и найдите «Волна»."))
        }
    }
}

private struct LanguagePage: View {
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var player: Player

    var body: some View {
        Block {
            Flow {
                Chip(text: tr("Как в системе"), on: settings.v.language == "system") { choose("system") }
                ForEach(Lang.allCases, id: \.self) { l in
                    Chip(text: l.name, on: settings.v.language == l.rawValue) { choose(l.rawValue) }
                }
            }
            Hint(tr("«Как в системе» берёт язык из настроек iPhone."))
            Hint(tr("Названия песен и исполнителей не переводятся."))
        }
    }

    private func choose(_ code: String) {
        settings.v.language = code
        player.publish() // the widget speaks the same language
    }
}

private struct BackupPage: View {
    @EnvironmentObject private var library: Library
    @EnvironmentObject private var settings: Settings
    @EnvironmentObject private var stations: Stations
    @EnvironmentObject private var headphones: Headphones
    @EnvironmentObject private var stats: Stats
    @State private var file: URL?
    @State private var saving = false
    @State private var picking = false
    @State private var found: Backup?

    var body: some View {
        Block {
            Hint(tr("В копию попадают настройки, эквалайзер, профили наушников, радиостанции, распознанные песни, статистика, избранное, плейлисты, исправленные названия и тексты песен. Самой музыки и обложек в ней нет, поэтому файл маленький."))
            Button(tr("Сохранить копию"), systemImage: "square.and.arrow.down") { save() }
                .buttonStyle(.glassProminent)
                .foregroundStyle(Theme.accentInk)
            Hint(tr("Лучше всего положить файл в iCloud Drive: тогда он не пропадёт вместе с телефоном."))
        }
        Block(tr("Восстановление")) {
            Hint(tr("Выберите файл копии. Настройки, станции, профили наушников и статистика заменятся теми, что в копии. Избранное, плейлисты и распознанные песни добавятся к нынешним."))
            Button(tr("Восстановить из копии"), systemImage: "arrow.counterclockwise") { picking = true }
                .buttonStyle(.glass)
            Hint(tr("На новом телефоне сначала добавьте музыку, потом восстановите копию. Можно и наоборот: Волна узнает песни, когда вы их добавите."))
        }
        if !library.waiting.isEmpty {
            Block(tr("Ждут своих файлов")) {
                Hint(plural(library.waiting.count, tr("песня"), tr("песни"), tr("песен")) + tr(" из копии пока не найдены в плеере. Когда вы их добавите, Волна вернёт им избранное, плейлисты, тексты и исправленные названия."))
                Button(tr("Больше не ждать")) { library.forgetWaiting() }.buttonStyle(.glass)
            }
        }
        Color.clear.frame(height: 1)
            .fileMover(isPresented: $saving, file: file) { result in
                if case .success = result { toast(tr("Копия сохранена")) }
            }
            .fileImporter(isPresented: $picking, allowedContentTypes: [.json, .data]) { result in
                guard case .success(let url) = result else { return }
                do {
                    found = try BackupFile.read(url)
                } catch {
                    toast(tr("Это не файл копии Волны"))
                }
            }
            .alert(tr("Восстановить из копии?"), isPresented: Binding(get: { found != nil }, set: { if !$0 { found = nil } })) {
                Button(tr("Восстановить"), role: .destructive) { restore() }
                Button(tr("Отмена"), role: .cancel) { found = nil }
            } message: {
                Text((found.map { tr("Копия от {}.", $0.made.formatted(date: .long, time: .shortened)) + " " } ?? "")
                     + tr("Настройки, станции, профили наушников и статистика будут заменены."))
            }
    }

    private func save() {
        do {
            file = try BackupFile.write(BackupFile.make(library: library, settings: settings, stations: stations, headphones: headphones, stats: stats))
            saving = true
        } catch {
            toast(tr("Не удалось сохранить копию"))
        }
    }

    private func restore() {
        guard let b = found else { return }
        found = nil
        let r = BackupFile.restore(b, library: library, settings: settings, stations: stations, headphones: headphones, stats: stats)
        if r.total == 0 || r.found == r.total {
            toast(tr("Копия восстановлена"))
        } else {
            toast(tr("Копия восстановлена. Узнано песен: {} из {}", "\(r.found)", "\(r.total)"))
        }
    }
}

private struct AboutPage: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Block(tr("Волна ") + AppInfo.version) {
            Hint(tr("Музыкальный плеер для файлов на вашем iPhone."))
            Button {
                openURL(RateAsk.reviewURL)
            } label: {
                Label(tr("Оценить Волну в App Store"), systemImage: "star")
                    .font(.system(size: 14, weight: .semibold))
            }
            .buttonStyle(.glass)
            Hint(tr("Профили наушников: AutoEq, © Jaakko Pasanen, лицензия MIT."))
            Hint(tr("Декодеры: WavPack © David Bryant, Monkey's Audio © Matthew T. Ashland, Musepack © The Musepack Development Team; лицензия BSD, тексты лицензий внутри приложения."))
        }
        Block(tr("Что уходит в интернет")) {
            Hint(tr("Волна обращается к интернету только для того, что вы нажали или включили. Разработчик Волны не получает ничего."))
            Hint(tr("Обложки: исполнитель, альбом и название песни уходят в iTunes, если включён поиск обложек, а для песен на радио — если включены обложки для радио."))
            Hint(tr("Фото исполнителей: имя исполнителя уходит в Deezer, если включён их поиск."))
            Hint(tr("Тексты: название, исполнитель и длительность песни уходят на lrclib.net, когда вы ищете текст или включён его автопоиск."))
            Hint(tr("Shazam: цифровой отпечаток звука радио или песни, а не сама запись, уходит в Apple, только когда вы просите узнать песню."))
            Hint(tr("ListenBrainz: исполнитель, название, альбом и длительность прослушанных песен уходят на listenbrainz.org, только если вы его подключили. Радио не отправляется."))
            Hint(tr("Радио: Волна подключается к серверам станций и загружает их логотипы. Каталог станций скачивается с GitHub, когда вы его открываете. Для станции без логотипа адрес её потока уходит в каталог Radio Browser, а значок ищется и на сайте станции."))
            Hint(tr("Музыка, записи радио, плейлисты и статистика остаются на телефоне."))
        }
    }
}
