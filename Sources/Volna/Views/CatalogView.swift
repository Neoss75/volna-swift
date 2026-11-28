import SwiftUI

/// Ready lists of stations by country and by genre.
struct CatalogView: View {
    @EnvironmentObject private var stations: Stations
    @EnvironmentObject private var settings: Settings
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [RadioCatalog.Entry]?
    @State private var failed = false
    @State private var genres = false
    @State private var query = ""
    /// The list being downloaded right now.
    @State private var busy: String?
    /// Redraws the marks after a group was added or taken away.
    @State private var version = 0

    private var shown: [RadioCatalog.Entry] {
        let q = query.trimmingCharacters(in: .whitespaces)
        var list = (entries ?? []).filter { $0.isCountry != genres }
        if !q.isEmpty { list = list.filter { $0.title.localizedCaseInsensitiveContains(q) || $0.name.localizedCaseInsensitiveContains(q) } }
        list.sort { $0.title.localizedCompare($1.title) == .orderedAscending }
        // your own country first
        if !genres, q.isEmpty, let mine = Locale.current.region?.identifier.lowercased(), let i = list.firstIndex(where: { $0.id == mine }) {
            list.insert(list.remove(at: i), at: 0)
        }
        return list
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Chip(text: tr("Страны"), on: !genres) { genres = false }
                    Chip(text: tr("Жанры"), on: genres) { genres = true }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                TextField(genres ? tr("Поиск жанра…") : tr("Поиск страны…"), text: $query)
                    .font(.system(size: 15))
                    .autocorrectionDisabled()
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(Theme.raise, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                if entries == nil {
                    Spacer()
                    if failed {
                        Text(tr("Каталог не открылся. Есть ли интернет?")).foregroundStyle(Theme.muted).multilineTextAlignment(.center).padding(24)
                        Button(tr("Ещё раз")) { Task { await load() } }.buttonStyle(.glass)
                    } else {
                        ProgressView()
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(shown) { e in
                                row(e)
                                Divider().overlay(Theme.line)
                            }
                            Text(tr("Списки собраны из открытого каталога Radio Browser и обновляются раз в неделю: github.com/AlonDrilich/radio-playlists. Станции принадлежат их владельцам."))
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.muted)
                                .padding(.vertical, 16)
                        }
                        .padding(.horizontal, 16)
                        .id(version)
                    }
                    .scrollDismissesKeyboard(.immediately)
                }
            }
            .background(Theme.surface.ignoresSafeArea())
            .navigationTitle(tr("Каталог станций"))
            .navigationBarTitleDisplayMode(.inline)
            .overlay(alignment: .bottom) { ToastView().padding(.bottom, 12) }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(tr("Готово")) { dismiss() } }
            }
        }
        .task { await load() }
    }

    private func load() async {
        failed = false
        #if DEBUG
        if let demo = Self.demo { entries = demo; return }
        #endif
        entries = await RadioCatalog.load()
        failed = entries == nil
    }

    private func row(_ e: RadioCatalog.Entry) -> some View {
        let added = stations.group(of: e) != nil
        return HStack(spacing: 12) {
            Group {
                if let flag = e.flag, e.isCountry {
                    Text(flag).font(.system(size: 28))
                } else {
                    Image(systemName: "music.note").font(.system(size: 18, weight: .semibold)).foregroundStyle(settings.accent)
                }
            }
            .frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(e.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.fg)
                Text(plural(e.stations, tr("станция"), tr("станции"), tr("станций"))).font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            .lineLimit(1)
            Spacer(minLength: 6)
            if busy == e.url {
                ProgressView().frame(width: 34, height: 34)
            } else if added {
                Menu {
                    Button(tr("Обновить список"), systemImage: "arrow.clockwise") { Task { await take(e) } }
                    Button(tr("Убрать станции"), systemImage: "trash", role: .destructive) {
                        stations.drop(e)
                        version += 1
                    }
                } label: {
                    Label(tr("Добавлено"), systemImage: "checkmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(settings.accent)
                }
            } else {
                Button(tr("Добавить")) { Task { await take(e) } }
                    .font(.system(size: 13, weight: .semibold))
                    .buttonStyle(.glass)
                    .disabled(busy != nil)
            }
        }
        .padding(.vertical, 8)
    }

    private func take(_ e: RadioCatalog.Entry) async {
        busy = e.url
        defer { busy = nil }
        guard let list = await RadioCatalog.stations(e), !list.isEmpty else { return toast(tr("Список не скачался. Есть ли интернет?")) }
        let had = stations.group(of: e) != nil
        let r = stations.take(list, from: e)
        version += 1
        if had {
            toast(tr("«{}»: новых станций {}, убрано {}", e.group, "\(r.added)", "\(r.removed)"))
        } else {
            toast(tr("«{}»: добавлено станций {}", e.group, "\(r.added)"))
        }
    }

    #if DEBUG
    /// The screenshots do not depend on the internet.
    static var demo: [RadioCatalog.Entry]?
    #endif
}
