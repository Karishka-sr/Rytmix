import Foundation

public struct NoteData: Equatable {
    public let time: Int
    public let lane: Int
    public let hold: Int

    public init(time: Int, lane: Int, hold: Int) {
        self.time = time
        self.lane = lane
        self.hold = hold
    }
}

public struct BeatMap {
    public let id: String
    public let title: String
    public let artist: String
    public let bpm: Double
    public let offset: Double
    public let keys: Int
    public let length: Double
    public let audioName: String
    public let notes: [NoteData]

    public init(id: String, title: String, artist: String, bpm: Double, offset: Double,
                keys: Int, length: Double, audioName: String, notes: [NoteData]) {
        self.id = id
        self.title = title
        self.artist = artist
        self.bpm = bpm
        self.offset = offset
        self.keys = keys
        self.length = length
        self.audioName = audioName
        self.notes = notes
    }

    /// Разбирает текстовый формат `.nbg` (NEONBEAT-MAP 1).
    public static func parse(text: String, fallbackId: String) -> BeatMap? {
        var id = fallbackId
        var title = fallbackId
        var artist = ""
        var bpm = 120.0
        var offset = 0.0
        var keys = 4
        var length = 0.0
        var audioName = fallbackId
        var notes: [NoteData] = []
        var inNotes = false

        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            if line.hasPrefix("NEONBEAT-MAP") { continue }
            if line == "notes:" { inNotes = true; continue }

            if inNotes {
                let parts = line.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
                if parts.count >= 3, let t = Int(parts[0]), let l = Int(parts[1]), let h = Int(parts[2]) {
                    notes.append(NoteData(time: t, lane: l, hold: h))
                }
                continue
            }

            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = String(line[line.startIndex..<eq]).trimmingCharacters(in: .whitespaces)
            let value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            switch key {
            case "id": id = value
            case "title": title = value
            case "artist": artist = value
            case "bpm": bpm = Double(value) ?? 120.0
            case "offset": offset = Double(value) ?? 0.0
            case "keys": keys = Int(value) ?? 4
            case "length": length = Double(value) ?? 0.0
            case "audio":
                audioName = value
                    .replacingOccurrences(of: "file:", with: "")
                    .replacingOccurrences(of: ".ogg", with: "")
            default: break
            }
        }

        guard !notes.isEmpty else { return nil }
        notes.sort { $0.time < $1.time }
        return BeatMap(id: id, title: title, artist: artist, bpm: bpm, offset: offset,
                       keys: keys, length: length, audioName: audioName, notes: notes)
    }

    /// Загружает все `.nbg` из бандла приложения.
    public static func loadBundled(bundle: Bundle = .main) -> [BeatMap] {
        var urls = bundle.urls(forResourcesWithExtension: "nbg", subdirectory: nil) ?? []
        if urls.isEmpty {
            urls = bundle.urls(forResourcesWithExtension: "nbg", subdirectory: "maps") ?? []
        }
        var maps: [BeatMap] = []
        for url in urls {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let fallback = url.deletingPathExtension().lastPathComponent
            if let map = BeatMap.parse(text: text, fallbackId: fallback) {
                maps.append(map)
            }
        }
        return maps.sorted { $0.audioName < $1.audioName }
    }
}