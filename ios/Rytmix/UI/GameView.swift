import UIKit

/// Игровое поле: рисует дорожки, ноты, эффекты и обрабатывает касания.
final class GameView: UIView {
    let engine: GameEngine
    let map: BeatMap
    var approachMs: Double = 750
    private(set) var now: Double = 0
    var onHUD: ((Int, Int, Int, Int) -> Void)?
    var onJudgment: ((Judgment) -> Void)?

    private var touchIds: [UITouch: Int] = [:]
    private var nextTouchId = 1

    private struct Popup {
        let judgment: Judgment
        let lane: Int
        let born: CFTimeInterval
    }

    private struct Particle {
        var x: CGFloat
        var y: CGFloat
        var vx: CGFloat
        var vy: CGFloat
        var r: CGFloat
        let color: UIColor
        let born: CFTimeInterval
    }

    private var popups: [Popup] = []
    private var particles: [Particle] = []

    init(map: BeatMap) {
        self.map = map
        self.engine = GameEngine(map: map)
        super.init(frame: .zero)
        backgroundColor = .clear
        isMultipleTouchEnabled = true
        contentMode = .redraw
        translatesAutoresizingMaskIntoConstraints = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var margin: CGFloat { bounds.width * 0.05 }
    private var laneWidth: CGFloat { (bounds.width - margin * 2) / 4 }
    private var playTop: CGFloat { 92 }
    private var hitLine: CGFloat { bounds.height - 74 }

    private func lane(at x: CGFloat) -> Int {
        guard laneWidth > 0 else { return -1 }
        let idx = Int(floor((x - margin) / laneWidth))
        return (idx >= 0 && idx < 4) ? idx : -1
    }

    func advance(to time: Double) {
        now = time
        let events = engine.update(now: time)
        for event in events {
            spawnPopup(judgment: event.judgment, lane: event.lane)
            onJudgment?(event.judgment)
        }
        onHUD?(engine.score, engine.combo, engine.doneCount, engine.totalCount)
        setNeedsDisplay()
    }

    private func spawnPopup(judgment: Judgment, lane: Int) {
        popups.append(Popup(judgment: judgment, lane: lane, born: CACurrentMediaTime()))
        guard judgment != .miss else { return }
        let color = Theme.color(for: judgment)
        let cx = margin + CGFloat(lane) * laneWidth + laneWidth / 2
        let time = CACurrentMediaTime()
        for _ in 0..<8 {
            let angle = CGFloat.random(in: 0..<(CGFloat.pi * 2))
            particles.append(Particle(
                x: cx + cos(angle) * 6,
                y: hitLine + sin(angle) * 4,
                vx: (CGFloat.random(in: 0..<1) - 0.5) * 120,
                vy: -140 - CGFloat.random(in: 0..<1) * 220,
                r: 2 + CGFloat.random(in: 0..<1) * 4,
                color: color,
                born: time
            ))
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = nextTouchId
            nextTouchId += 1
            touchIds[touch] = id
            let targetLane = lane(at: touch.location(in: self).x)
            if targetLane >= 0, let result = engine.tap(lane: targetLane, touchId: id, now: now) {
                spawnPopup(judgment: result.judgment, lane: result.lane)
                onJudgment?(result.judgment)
                onHUD?(engine.score, engine.combo, engine.doneCount, engine.totalCount)
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let id = touchIds[touch] else { continue }
            engine.move(touchId: id, toLane: lane(at: touch.location(in: self).x))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let id = touchIds[touch] else { continue }
            engine.release(touchId: id, now: now)
            touchIds.removeValue(forKey: touch)
            onHUD?(engine.score, engine.combo, engine.doneCount, engine.totalCount)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let W = bounds.width
        let H = bounds.height
        let m = margin
        let lw = laneWidth

        // фон
        ctx.setFillColor(Theme.bg.cgColor)
        ctx.fill(bounds)

        // неоновая сетка
        ctx.setStrokeColor(UIColor(white: 1, alpha: 0.04).cgColor)
        ctx.setLineWidth(1)
        let step: CGFloat = 46
        var gx = CGFloat(now * 0.02).truncatingRemainder(dividingBy: step)
        while gx < W {
            ctx.move(to: CGPoint(x: gx, y: 0))
            ctx.addLine(to: CGPoint(x: gx, y: H))
            gx += step
        }
        var gy = CGFloat(now * 0.03).truncatingRemainder(dividingBy: step)
        while gy < H {
            ctx.move(to: CGPoint(x: 0, y: gy))
            ctx.addLine(to: CGPoint(x: W, y: gy))
            gy += step
        }
        ctx.strokePath()

        // дорожки
        for i in 0..<4 {
            let x = m + CGFloat(i) * lw
            ctx.setFillColor(UIColor(white: 1, alpha: 0.03).cgColor)
            ctx.fill(CGRect(x: x, y: playTop, width: lw, height: max(0, hitLine - playTop)))
            let edge = (i == 0 || i == 3)
            ctx.setStrokeColor(UIColor(white: 1, alpha: edge ? 0.18 : 0.07).cgColor)
            ctx.setLineWidth(edge ? 2 : 1)
            ctx.move(to: CGPoint(x: x, y: playTop))
            ctx.addLine(to: CGPoint(x: x, y: hitLine))
            ctx.strokePath()
        }

        // линия хита
        ctx.setStrokeColor(UIColor.white.cgColor)
        ctx.setLineWidth(2)
        ctx.move(to: CGPoint(x: m, y: hitLine))
        ctx.addLine(to: CGPoint(x: W - m, y: hitLine))
        ctx.strokePath()

        // ноты
        let approach = max(approachMs, 1)
        let noteR = min(lw * 0.34, 30)
        for n in engine.notes {
            if n.phase == .done { continue }
            let rel: CGFloat = n.phase == .holding ? 1 : CGFloat((n.time - now) / approach)
            if n.phase == .pending && (rel < 0 || rel > 1) { continue }

            let clamped = max(0, min(1, rel))
            let cx = m + CGFloat(n.lane) * lw + lw / 2
            let y = playTop + (hitLine - playTop) * (1 - clamped)
            let color = Theme.laneColors[n.lane]

            // тело холда
            if n.hold > 0 {
                let endRel = max(0, min(1, CGFloat((n.endTime - now) / approach)))
                let bodyTop = min(hitLine, max(playTop, playTop + (hitLine - playTop) * (1 - endRel)))
                if hitLine - bodyTop > 1 {
                    let bw = lw * 0.52
                    ctx.setFillColor(color.withAlphaComponent(0.30).cgColor)
                    ctx.fill(CGRect(x: cx - bw / 2, y: bodyTop, width: bw, height: hitLine - bodyTop))
                }
            }

            // кольцо сближения
            let ringR = noteR * (1 + clamped * 2.4)
            ctx.setStrokeColor(color.cgColor)
            ctx.setLineWidth(2)
            ctx.addEllipse(in: CGRect(x: cx - ringR, y: y - ringR, width: ringR * 2, height: ringR * 2))
            ctx.strokePath()

            // круг ноты
            ctx.setLineWidth(3)
            ctx.addEllipse(in: CGRect(x: cx - noteR, y: y - noteR, width: noteR * 2, height: noteR * 2))
            ctx.strokePath()

            ctx.setFillColor(color.withAlphaComponent(0.22).cgColor)
            ctx.fillEllipse(in: CGRect(x: cx - noteR, y: y - noteR, width: noteR * 2, height: noteR * 2))
        }

        // кольца удерживаемых холдов
        for n in engine.notes where n.phase == .holding {
            let cx = m + CGFloat(n.lane) * lw + lw / 2
            let r = 26 + CGFloat(abs(sin(now * 0.02))) * 8
            ctx.setStrokeColor(Theme.laneColors[n.lane].cgColor)
            ctx.setLineWidth(3)
            ctx.addEllipse(in: CGRect(x: cx - r, y: hitLine - r, width: r * 2, height: r * 2))
            ctx.strokePath()
        }

        // частицы
        let time = CACurrentMediaTime()
        particles.removeAll { time - $0.born > 0.55 }
        for p in particles {
            let k = CGFloat((time - p.born) / 0.55)
            let r = max(0, p.r * (1 - k))
            let py = p.y + p.vy * k
            ctx.setFillColor(p.color.withAlphaComponent(max(0, 1 - k)).cgColor)
            ctx.fillEllipse(in: CGRect(x: p.x - r, y: py - r, width: r * 2, height: r * 2))
        }

        // всплывающие оценки
        popups.removeAll { time - $0.born > 0.62 }
        for p in popups {
            let k = CGFloat((time - p.born) / 0.62)
            let cx = m + CGFloat(p.lane) * lw + lw / 2
            let color = Theme.color(for: p.judgment)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 26 + (1 - k) * 12, weight: .heavy),
                .foregroundColor: color.withAlphaComponent(max(0, 1 - k * k)),
            ]
            let text = p.judgment.label as NSString
            let size = text.size(withAttributes: attrs)
            let y = hitLine - 60 - k * 46
            text.draw(at: CGPoint(x: cx - size.width / 2, y: y - size.height / 2), withAttributes: attrs)
        }
    }
}
