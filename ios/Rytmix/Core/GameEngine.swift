import Foundation

public enum Judgment: String, Hashable {
    case perfect
    case good
    case meh
    case miss

    public var scoreValue: Int {
        switch self {
        case .perfect: return 300
        case .good: return 100
        case .meh: return 50
        case .miss: return 0
        }
    }

    public var label: String {
        switch self {
        case .perfect: return "300"
        case .good: return "100"
        case .meh: return "50"
        case .miss: return "MISS"
        }
    }
}

/// Чистая логика ритм-игры: ноты, судейство, комбо, очки, ранг. Без UIKit.
public final class GameEngine {
    public enum NotePhase: Equatable {
        case pending
        case holding
        case done
    }

    public struct Note {
        public let time: Double
        public let lane: Int
        public let hold: Double
        public var phase: NotePhase = .pending
        public var kind: Judgment? = nil
        public var touchId: Int? = nil

        public var endTime: Double { time + hold }
    }

    public struct HitResult {
        public let judgment: Judgment
        public let lane: Int
        public let isHold: Bool
        public let noteIndex: Int
    }

    public static let perfectWindow: Double = 50
    public static let goodWindow: Double = 100
    public static let mehWindow: Double = 160
    public static let holdReleaseGrace: Double = 40

    public let map: BeatMap
    public private(set) var notes: [Note]
    public private(set) var score = 0
    public private(set) var combo = 0
    public private(set) var maxCombo = 0
    public private(set) var counts: [Judgment: Int] = [.perfect: 0, .good: 0, .meh: 0, .miss: 0]
    public private(set) var doneCount = 0

    private var holdTouches: [Int: Int] = [:] // touchId -> note index

    public init(map: BeatMap) {
        self.map = map
        self.notes = map.notes.map {
            Note(time: Double($0.time), lane: $0.lane, hold: Double($0.hold))
        }
    }

    public var totalCount: Int { notes.count }

    public func judgment(forError error: Double) -> Judgment {
        let a = abs(error)
        if a <= GameEngine.perfectWindow { return .perfect }
        if a <= GameEngine.goodWindow { return .good }
        if a <= GameEngine.mehWindow { return .meh }
        return .miss
    }

    private func finalize(noteIndex: Int, kind: Judgment) {
        guard notes[noteIndex].phase != .done else { return }
        notes[noteIndex].phase = .done
        notes[noteIndex].kind = kind
        doneCount += 1
        counts[kind, default: 0] += 1
        if kind == .miss {
            combo = 0
        } else {
            let base = kind.scoreValue
            let bonus = Int((Double(base) * Double(combo) * 0.02).rounded())
            score += base + bonus
            combo += 1
            if combo > maxCombo { maxCombo = combo }
        }
    }

    /// Нажатие в дорожке. Возвращает результат, если было попадание по ноте.
    @discardableResult
    public func tap(lane: Int, touchId: Int, now: Double) -> HitResult? {
        var bestIndex: Int?
        var bestError = Double.greatestFiniteMagnitude
        for i in notes.indices {
            let n = notes[i]
            guard n.phase == .pending, n.lane == lane else { continue }
            let err = now - n.time
            if abs(err) <= GameEngine.mehWindow && abs(err) < abs(bestError) {
                bestError = err
                bestIndex = i
            }
        }
        guard let idx = bestIndex else { return nil }

        let kind = judgment(forError: bestError)
        let n = notes[idx]
        if n.hold > 0 {
            notes[idx].phase = .holding
            notes[idx].kind = kind
            notes[idx].touchId = touchId
            holdTouches[touchId] = idx
            return HitResult(judgment: kind, lane: lane, isHold: true, noteIndex: idx)
        }
        finalize(noteIndex: idx, kind: kind)
        return HitResult(judgment: kind, lane: lane, isHold: false, noteIndex: idx)
    }

    /// Палец сдвинулся: если ушёл из дорожки холда — холд ломается.
    public func move(touchId: Int, toLane lane: Int) {
        guard let idx = holdTouches[touchId] else { return }
        if lane != notes[idx].lane {
            breakHold(noteIndex: idx)
        }
    }

    /// Палец отпущен: завершаем холд или засчитываем промах.
    public func release(touchId: Int, now: Double) {
        guard let idx = holdTouches[touchId] else { return }
        holdTouches.removeValue(forKey: touchId)
        let n = notes[idx]
        guard n.phase == .holding else { return }
        if now < n.endTime - GameEngine.holdReleaseGrace {
            finalize(noteIndex: idx, kind: .miss)
        } else {
            finalize(noteIndex: idx, kind: n.kind ?? .perfect)
        }
    }

    private func breakHold(noteIndex: Int) {
        let n = notes[noteIndex]
        if let tid = n.touchId {
            holdTouches.removeValue(forKey: tid)
        }
        if n.phase == .holding {
            finalize(noteIndex: noteIndex, kind: .miss)
        }
    }

    /// Вызывается каждый кадр: промахи по пропущенным нотам и автозавершение холдов.
    @discardableResult
    public func update(now: Double) -> [HitResult] {
        var events: [HitResult] = []
        for i in notes.indices {
            let n = notes[i]
            if n.phase == .pending && now - n.time > GameEngine.mehWindow {
                finalize(noteIndex: i, kind: .miss)
                events.append(HitResult(judgment: .miss, lane: n.lane, isHold: n.hold > 0, noteIndex: i))
            }
        }
        for i in notes.indices {
            let n = notes[i]
            if n.phase == .holding && now >= n.endTime {
                if let tid = n.touchId {
                    holdTouches.removeValue(forKey: tid)
                }
                let kind = n.kind ?? .perfect
                finalize(noteIndex: i, kind: kind)
                events.append(HitResult(judgment: kind, lane: n.lane, isHold: true, noteIndex: i))
            }
        }
        return events
    }

    public var accuracy: Double {
        let total = notes.count
        guard total > 0 else { return 100 }
        let p = Double(counts[.perfect] ?? 0)
        let g = Double(counts[.good] ?? 0)
        let m = Double(counts[.meh] ?? 0)
        return (300 * p + 100 * g + 50 * m) / (300 * Double(total)) * 100
    }

    public var isFullCombo: Bool {
        (counts[.miss] ?? 0) == 0 && maxCombo == notes.count && notes.count > 0
    }

    public var rank: String {
        let acc = accuracy
        if acc >= 100 { return "SS" }
        if acc >= 95 { return "S" }
        if acc >= 90 { return "A" }
        if acc >= 80 { return "B" }
        if acc >= 70 { return "C" }
        return "D"
    }

    public var allDone: Bool { doneCount >= notes.count }

    public func shouldFinish(now: Double, audioDurationMs: Double) -> Bool {
        guard allDone else { return false }
        let lastEnd = (notes.last?.endTime ?? 0) + 1500
        let fallback = map.length > 0 ? map.length : lastEnd
        let end = audioDurationMs > 0 ? audioDurationMs : fallback
        return now > end - 100
    }
}