import StoreKit
import UIKit

/// Now and then asks for a rating in the App Store. The window is the system one, and iOS itself decides whether
/// it shows (at most three times a year); the player asks only after real use, once per version, and not often.
@MainActor
enum RateAsk {
    private static let askedVersionKey = "volna.rate.askedVersion"
    private static let askedAtKey = "volna.rate.askedAt"
    private static var pending: Task<Void, Never>?
    /// The «Write a review» page of the player in the App Store.
    static let reviewURL = URL(string: "https://apps.apple.com/app/id6838443443?action=write-review")!

    /// Enough use for an opinion: music on three different days, two hours in all; once per version, 120 days apart.
    nonisolated static func ready(days: Int, seconds: Double, askedVersion: String?, askedAt: Date?, version: String, now: Date = Date()) -> Bool {
        guard days >= 3, seconds >= 2 * 3600, !version.isEmpty, askedVersion != version else { return false }
        if let askedAt, now.timeIntervalSince(askedAt) < 120 * 86400 { return false }
        return true
    }

    /// Called when the player comes to the front.
    static func maybeAsk(_ stats: Stats) {
        #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-demo") { return }
        #endif
        let d = UserDefaults.standard
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let days = stats.data.days.values.filter { $0 >= 300 }.count
        guard ready(days: days, seconds: stats.data.total, askedVersion: d.string(forKey: askedVersionKey),
                    askedAt: d.object(forKey: askedAtKey) as? Date, version: version) else { return }
        pending?.cancel()
        pending = Task {
            // not the moment the player opens: half a minute later, if it is still in front
            try? await Task.sleep(for: .seconds(30))
            guard !Task.isCancelled, UIApplication.shared.applicationState == .active,
                  let scene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
            else { return }
            pending = nil
            d.set(version, forKey: askedVersionKey)
            d.set(Date(), forKey: askedAtKey)
            AppStore.requestReview(in: scene)
        }
    }

    /// The player went to the background: no window later.
    static func cancel() {
        pending?.cancel()
        pending = nil
    }
}
