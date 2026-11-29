import Foundation

/// The equaliser setting that suits the genre written in the song's tags.
enum GenreEQ {
    /// The genre as people read it: the old ID3 numbers "(17)" and "17" become "Rock".
    static func name(_ raw: String?) -> String? {
        guard var s = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return nil }
        if s.hasPrefix("("), let end = s.firstIndex(of: ")"), let n = Int(s[s.index(after: s.startIndex)..<end]) {
            let rest = s[s.index(after: end)...].trimmingCharacters(in: .whitespaces)
            s = rest.isEmpty ? id3(n) ?? s : rest
        } else if let n = Int(s) {
            s = id3(n) ?? s
        }
        return s
    }

    /// The first 80 genres of ID3v1, the ones that are still met.
    static func id3(_ n: Int) -> String? {
        let list = ["Blues", "Classic Rock", "Country", "Dance", "Disco", "Funk", "Grunge", "Hip-Hop", "Jazz", "Metal",
                    "New Age", "Oldies", "Other", "Pop", "R&B", "Rap", "Reggae", "Rock", "Techno", "Industrial",
                    "Alternative", "Ska", "Death Metal", "Pranks", "Soundtrack", "Euro-Techno", "Ambient", "Trip-Hop", "Vocal", "Jazz+Funk",
                    "Fusion", "Trance", "Classical", "Instrumental", "Acid", "House", "Game", "Sound Clip", "Gospel", "Noise",
                    "Alternative Rock", "Bass", "Soul", "Punk", "Space", "Meditative", "Instrumental Pop", "Instrumental Rock", "Ethnic", "Gothic",
                    "Darkwave", "Techno-Industrial", "Electronic", "Pop-Folk", "Eurodance", "Dream", "Southern Rock", "Comedy", "Cult", "Gangsta",
                    "Top 40", "Christian Rap", "Pop/Funk", "Jungle", "Native American", "Cabaret", "New Wave", "Psychedelic", "Rave", "Showtunes",
                    "Trailer", "Lo-Fi", "Tribal", "Acid Punk", "Acid Jazz", "Polka", "Retro", "Musical", "Rock & Roll", "Hard Rock"]
        return list.indices.contains(n) ? list[n] : nil
    }

    /// Words of genres, in the order they are tried: "Classic Rock" is rock, not classical; "Hip-Hop" is bass, not pop.
    private static let rules: [(preset: String, words: [String])] = [
        ("bass", ["hip-hop", "hip hop", "hiphop", "rap", "trap", "drill", "grime", "phonk", "рэп", "реп", "хип-хоп", "хіп-хоп"]),
        ("rock", ["rock", "metal", "punk", "grunge", "alternative", "indie", "hardcore", "рок", "метал", "панк"]),
        ("electro", ["electro", "dance", "house", "techno", "trance", "edm", "dubstep", "drum", "d&b", "dnb", "club", "rave", "disco",
                     "synth", "jungle", "breakbeat", "garage", "eurodance", "электрон", "електрон", "танц", "диско"]),
        ("jazz", ["jazz", "blues", "soul", "funk", "r&b", "rnb", "swing", "lounge", "джаз", "блюз", "соул"]),
        ("classic", ["classical", "classic", "opera", "orchestra", "symphon", "baroque", "chamber", "soundtrack", "score",
                     "классик", "класик", "опера", "оркестр", "симфон"]),
        ("vocal", ["vocal", "chanson", "folk", "acoustic", "singer", "country", "bard", "a cappella", "шансон", "фолк", "бард", "авторск", "акуст", "народн"]),
        ("pop", ["pop", "top 40", "estrada", "schlager", "k-pop", "поп", "эстрад", "естрад"]),
    ]

    /// The ready setting for this genre, or nil when the genre says nothing about the sound.
    static func preset(for genre: String?) -> EQPreset? {
        guard let g = name(genre)?.lowercased() else { return nil }
        for r in rules where r.words.contains(where: { g.contains($0) }) {
            return EQPreset.all.first { $0.id == r.preset }
        }
        return nil
    }
}

extension Settings {
    /// Turns the choice by genre on or off; your own setting is kept aside meanwhile and comes back after.
    func setGenreEQ(_ on: Bool, current: Track?) {
        guard on != v.eqGenre else { return }
        if on {
            v.ownBands = v.bands
            v.eqGenre = true
            if let p = GenreEQ.preset(for: current?.genre) { v.bands = p.bands }
        } else {
            v.bands = v.ownBands ?? v.bands
            v.ownBands = nil
            v.eqGenre = false
        }
    }
}
