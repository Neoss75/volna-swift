import Foundation
import Security

/// Sends the songs you listen to to ListenBrainz (listenbrainz.org), the open "scrobbling" service of MusicBrainz.
/// Off until you paste your token. A song counts once it played for half its length or four minutes, like the service asks.
/// Listens made without the internet wait on the phone and go later. The radio is not sent.
@MainActor
final class ListenBrainz: ObservableObject {
    struct Listen: Codable, Equatable {
        var at: Date
        var artist: String
        var title: String
        var album: String
        var duration: Double
    }

    /// The name on ListenBrainz; nil while not connected.
    @Published private(set) var user: String? = UserDefaults.standard.string(forKey: "listenBrainzUser")
    /// Listens that wait for the internet.
    @Published private(set) var waiting: [Listen] = []
    @Published private(set) var sent = UserDefaults.standard.integer(forKey: "listenBrainzSent")

    static let host = "https://api.listenbrainz.org"
    private static let queueKey = "listenBrainzQueue"
    private var song: UUID?
    private var listened = 0.0
    private var counted = false
    private var lastTick: Date?
    private var sending = false

    init() {
        if let raw = UserDefaults.standard.data(forKey: Self.queueKey), let q = try? JSONDecoder().decode([Listen].self, from: raw) { waiting = q }
    }

    var connected: Bool { user != nil }

    // MARK: - Connecting

    enum Failure: Error { case invalid, network }

    /// Checks the token with the service and keeps it in the keychain.
    func connect(token raw: String) async throws {
        let token = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty, let url = URL(string: Self.host + "/1/validate-token") else { throw Failure.invalid }
        var r = URLRequest(url: url, timeoutInterval: 15)
        r.setValue("Token " + token, forHTTPHeaderField: "Authorization")
        guard let answer = try? await URLSession.shared.data(for: r) else { throw Failure.network }
        let data = answer.0
        struct Answer: Decodable {
            let valid: Bool?
            let user_name: String?
        }
        guard let a = try? JSONDecoder().decode(Answer.self, from: data), a.valid == true, let name = a.user_name else { throw Failure.invalid }
        Keychain.set(token, for: Self.keychainKey)
        user = name
        UserDefaults.standard.set(name, forKey: "listenBrainzUser")
        flush()
    }

    /// Forgets the token and what was waiting.
    func disconnect() {
        Keychain.set(nil, for: Self.keychainKey)
        user = nil
        UserDefaults.standard.removeObject(forKey: "listenBrainzUser")
        waiting = []
        save()
    }

    private static let keychainKey = "listenbrainz.token"

    // MARK: - Listening

    /// A second or so of a song that plays.
    func tick(_ t: Track) {
        guard connected else { return }
        let now = Date()
        defer { lastTick = now }
        if t.id != song {
            song = t.id
            listened = 0
            counted = false
            return
        }
        guard let last = lastTick, !counted else { return }
        listened += min(2, now.timeIntervalSince(last))
        guard listened >= Self.enough(t.duration) else { return }
        counted = true
        guard let l = Self.listen(t, at: now.addingTimeInterval(-listened)) else { return }
        waiting.append(l)
        // a year of listening without the internet is enough
        if waiting.count > 5000 { waiting.removeFirst(waiting.count - 5000) }
        save()
        flush()
    }

    /// A song starts: if it is the same one again, it can count once more.
    func started(_ id: UUID) {
        if id == song { song = nil }
    }

    /// Half the song or four minutes, whichever is shorter; songs under 30 seconds are not sent.
    nonisolated static func enough(_ duration: Double) -> Double {
        guard duration >= 30 else { return .infinity }
        return min(240, duration / 2)
    }

    /// Nil when the song has no artist or title: the service would refuse it.
    nonisolated static func listen(_ t: Track, at: Date) -> Listen? {
        let artist = t.artist.trimmingCharacters(in: .whitespaces), title = t.title.trimmingCharacters(in: .whitespaces)
        guard !artist.isEmpty, !title.isEmpty else { return nil }
        return Listen(at: at, artist: artist, title: title, album: t.album.trimmingCharacters(in: .whitespaces), duration: t.duration)
    }

    /// The body of a submission, see https://listenbrainz.readthedocs.io/en/latest/users/json.html
    nonisolated static func body(_ list: [Listen], version: String) -> Data? {
        let payload: [[String: Any]] = list.map { l in
            var meta: [String: Any] = ["artist_name": l.artist, "track_name": l.title]
            if !l.album.isEmpty { meta["release_name"] = l.album }
            var info: [String: Any] = ["media_player": "Volna", "submission_client": "Volna", "submission_client_version": version]
            if l.duration > 0 { info["duration_ms"] = Int(l.duration * 1000) }
            meta["additional_info"] = info
            return ["listened_at": Int(l.at.timeIntervalSince1970), "track_metadata": meta]
        }
        let type = list.count == 1 ? "single" : "import"
        return try? JSONSerialization.data(withJSONObject: ["listen_type": type, "payload": payload])
    }

    /// Sends what waits, up to a hundred at a time.
    func flush() {
        guard !sending, !waiting.isEmpty, let token = Keychain.get(Self.keychainKey),
              let url = URL(string: Self.host + "/1/submit-listens") else { return }
        let part = Array(waiting.prefix(100))
        guard let body = Self.body(part, version: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "") else { return }
        sending = true
        var r = URLRequest(url: url, timeoutInterval: 20)
        r.httpMethod = "POST"
        r.setValue("Token " + token, forHTTPHeaderField: "Authorization")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = body
        Task {
            let answer = try? await URLSession.shared.data(for: r)
            sending = false
            guard let code = (answer?.1 as? HTTPURLResponse)?.statusCode else { return }
            if code == 401 {
                // the token was reset on the site
                user = nil
                UserDefaults.standard.removeObject(forKey: "listenBrainzUser")
                return
            }
            // a listen the service will never take (400) is dropped, or it would block the rest
            guard (200..<300).contains(code) || code == 400 else { return }
            waiting.removeAll { part.contains($0) }
            if code != 400 {
                sent += part.count
                UserDefaults.standard.set(sent, forKey: "listenBrainzSent")
            }
            save()
            if !waiting.isEmpty { flush() }
        }
    }

    private func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(waiting), forKey: Self.queueKey)
    }
}

/// A secret kept by iOS, not in the settings or the backup.
enum Keychain {
    static func set(_ value: String?, for key: String) {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: key]
        SecItemDelete(q as CFDictionary)
        guard let value else { return }
        var add = q
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }

    static func get(_ key: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: key,
                                kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
}
