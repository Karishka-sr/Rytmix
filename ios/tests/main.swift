import Foundation

func check(_ condition: Bool, _ message: String) {
    if !condition {
        print("FAIL: \(message)")
        exit(1)
    }
}

// 1. Парсинг всех карт
let mapsDir = URL(fileURLWithPath: "ios/Rytmix/Resources/maps")
let files = (try? FileManager.default.contentsOfDirectory(at: mapsDir, includingPropertiesForKeys: nil)) ?? []
let nbgFiles = files.filter { $0.pathExtension == "nbg" }
check(nbgFiles.count == 7, "expected 7 .nbg maps, got \(nbgFiles.count)")

var maps: [BeatMap] = []
for url in nbgFiles {
    guard let text = try? String(contentsOf: url, encoding: .utf8),
          let map = BeatMap.parse(text: text, fallbackId: url.deletingPathExtension().lastPathComponent) else {
        print("FAIL: cannot parse \(url.lastPathComponent)")
        exit(1)
    }
    let times = map.notes.map { $0.time }
    check(times == times.sorted(), "notes sorted in \(url.lastPathComponent)")
    check(map.keys == 4, "keys == 4 in \(url.lastPathComponent)")
    check(map.notes.allSatisfy { $0.lane >= 0 && $0.lane < 4 }, "lanes in range in \(url.lastPathComponent)")
    maps.append(map)
}
check(maps.count == 7, "parsed 7 maps")
check(maps.reduce(0) { $0 + $1.notes.count } > 1000, "total notes > 1000")

guard let bs01 = maps.first(where: { $0.audioName == "bs_01" }) else {
    print("FAIL: bs_01 map not found")
    exit(1)
}
check(bs01.notes.count == 168, "bs_01 has 168 notes, got \(bs01.notes.count)")

// 2. Окна судейства
let windowsEngine = GameEngine(map: bs01)
check(windowsEngine.judgment(forError: 0) == .perfect, "0 -> perfect")
check(windowsEngine.judgment(forError: 30) == .perfect, "30 -> perfect")
check(windowsEngine.judgment(forError: -50) == .perfect, "-50 -> perfect")
check(windowsEngine.judgment(forError: 51) == .good, "51 -> good")
check(windowsEngine.judgment(forError: 100) == .good, "100 -> good")
check(windowsEngine.judgment(forError: 101) == .meh, "101 -> meh")
check(windowsEngine.judgment(forError: 160) == .meh, "160 -> meh")
check(windowsEngine.judgment(forError: 161) == .miss, "161 -> miss")

// 3. Идеальное автопрохождение bs_01 (без холдов)
let perfectEngine = GameEngine(map: bs01)
check(bs01.notes.allSatisfy { $0.hold == 0 }, "bs_01 has no holds")
var touchId = 1
for note in bs01.notes {
    let t = Double(note.time)
    _ = perfectEngine.update(now: t)
    let result = perfectEngine.tap(lane: note.lane, touchId: touchId, now: t)
    check(result != nil, "tap hit note at \(t)")
    check(result?.judgment == .perfect, "perfect at \(t)")
    touchId += 1
}
_ = perfectEngine.update(now: 200000)
check(perfectEngine.allDone, "all notes done")
check(perfectEngine.counts[.perfect] == 168, "168 perfect, got \(perfectEngine.counts[.perfect] ?? -1)")
check(perfectEngine.rank == "SS", "rank SS, got \(perfectEngine.rank)")
check(perfectEngine.accuracy == 100, "accuracy 100")
check(perfectEngine.isFullCombo, "full combo")
check(perfectEngine.combo == 168, "combo 168, got \(perfectEngine.combo)")
check(perfectEngine.shouldFinish(now: 200000, audioDurationMs: 0), "should finish at the end")

// 4. Все промахи
let missEngine = GameEngine(map: bs01)
_ = missEngine.update(now: 200000)
check(missEngine.counts[.miss] == 168, "all missed, got \(missEngine.counts[.miss] ?? -1)")
check(missEngine.combo == 0, "combo zero")
check(missEngine.rank == "D", "rank D, got \(missEngine.rank)")

// 5. Холд: удержание до конца и обрыв
let synth = BeatMap(
    id: "synth", title: "t", artist: "a", bpm: 120, offset: 0, keys: 4, length: 5000,
    audioName: "x",
    notes: [NoteData(time: 1000, lane: 0, hold: 500), NoteData(time: 2000, lane: 1, hold: 0)]
)

let holdEngine = GameEngine(map: synth)
_ = holdEngine.update(now: 1000)
let head = holdEngine.tap(lane: 0, touchId: 1, now: 1000)
check(head?.isHold == true, "hold head detected")
check(holdEngine.counts[.perfect] == 0, "hold counted only at completion")
_ = holdEngine.update(now: 1500)
check(holdEngine.counts[.perfect] == 1, "hold completed")
check(holdEngine.combo == 1, "combo after hold")
_ = holdEngine.update(now: 2000)
let second = holdEngine.tap(lane: 1, touchId: 2, now: 2000)
check(second?.judgment == .perfect, "second note perfect")
_ = holdEngine.update(now: 5000)
check(holdEngine.allDone, "synth all done")
check(holdEngine.isFullCombo, "synth full combo")

let breakEngine = GameEngine(map: synth)
_ = breakEngine.update(now: 1000)
_ = breakEngine.tap(lane: 0, touchId: 1, now: 1000)
breakEngine.release(touchId: 1, now: 1100)
check(breakEngine.counts[.miss] == 1, "early release -> miss")
check(breakEngine.combo == 0, "combo reset after broken hold")

// 6. Идеальное прохождение всех карт с холдами
for map in maps where map.notes.contains(where: { $0.hold > 0 }) {
    let engine = GameEngine(map: map)
    var holds: [(id: Int, end: Double)] = []
    var nextId = 1
    let notes = map.notes

    for note in notes {
        let t = Double(note.time)
        _ = engine.update(now: t)
        holds.removeAll { h in
            if h.end <= t {
                engine.release(touchId: h.id, now: h.end)
                return true
            }
            return false
        }
        let id = nextId
        nextId += 1
        let res = engine.tap(lane: note.lane, touchId: id, now: t)
        check(res != nil, "tap hit at \(t) in \(map.audioName)")
        if note.hold > 0 {
            holds.append((id: id, end: t + Double(note.hold)))
        }
    }
    for h in holds {
        _ = engine.update(now: h.end)
        engine.release(touchId: h.id, now: h.end)
    }
    _ = engine.update(now: 200000)
    check(engine.allDone, "all done in \(map.audioName)")
    check(engine.rank == "SS", "rank SS in \(map.audioName), got \(engine.rank)")
    check(engine.accuracy == 100, "accuracy 100 in \(map.audioName)")
    check(engine.isFullCombo, "full combo in \(map.audioName)")
}

print("ALL TESTS PASSED")
