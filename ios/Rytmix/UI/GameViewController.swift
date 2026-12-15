import UIKit
import AVFoundation

final class GameViewController: UIViewController {
    private let map: BeatMap
    private let gameView: GameView

    private var displayLink: CADisplayLink?
    private var audioPlayer: AVAudioPlayer?
    private var audioStart: CFTimeInterval = 0
    private var audioFallback = false
    private var started = false
    private var finished = false
    private var paused = false

    private let titleLabel = UILabel()
    private let progressLabel = UILabel()
    private let scoreLabel = UILabel()
    private let comboLabel = UILabel()
    private let countdownLabel = UILabel()
    private let pauseButton = UIButton(type: .system)

    init(map: BeatMap) {
        self.map = map
        self.gameView = GameView(map: map)
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        displayLink?.invalidate()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        navigationItem.hidesBackButton = true

        gameView.approachMs = GameSettings.shared.approachMs
        gameView.onHUD = { [weak self] score, combo, done, total in
            self?.scoreLabel.text = "\(score)"
            self?.comboLabel.text = "x\(combo)"
            self?.progressLabel.text = "\(done) / \(total)"
        }
        gameView.onJudgment = { [weak self] judgment in
            self?.feedback(for: judgment)
        }
        view.addSubview(gameView)

        let left = UIStackView(arrangedSubviews: [titleLabel, progressLabel])
        left.axis = .vertical
        left.spacing = 2
        left.isUserInteractionEnabled = false
        left.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(left)

        let right = UIStackView(arrangedSubviews: [scoreLabel, comboLabel])
        right.axis = .vertical
        right.spacing = 2
        right.alignment = .trailing
        right.isUserInteractionEnabled = false
        right.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(right)

        titleLabel.text = "\(map.title) — \(map.artist)"
        titleLabel.font = .systemFont(ofSize: 13, weight: .regular)
        titleLabel.textColor = Theme.dim
        titleLabel.lineBreakMode = .byTruncatingTail

        progressLabel.text = "0 / \(map.notes.count)"
        progressLabel.font = .systemFont(ofSize: 12, weight: .regular)
        progressLabel.textColor = Theme.dim

        scoreLabel.text = "0"
        scoreLabel.font = .systemFont(ofSize: 17, weight: .heavy)
        scoreLabel.textColor = Theme.accent2
        scoreLabel.textAlignment = .right

        comboLabel.text = "x0"
        comboLabel.font = .systemFont(ofSize: 14, weight: .bold)
        comboLabel.textColor = Theme.pink
        comboLabel.textAlignment = .right

        pauseButton.setTitle("II", for: .normal)
        pauseButton.setTitleColor(Theme.dim, for: .normal)
        pauseButton.titleLabel?.font = .systemFont(ofSize: 14, weight: .bold)
        pauseButton.backgroundColor = Theme.panel
        pauseButton.layer.cornerRadius = 12
        pauseButton.layer.borderWidth = 1
        pauseButton.layer.borderColor = Theme.accent.withAlphaComponent(0.4).cgColor
        pauseButton.translatesAutoresizingMaskIntoConstraints = false
        pauseButton.addTarget(self, action: #selector(pauseTapped), for: .touchUpInside)
        view.addSubview(pauseButton)

        countdownLabel.font = .systemFont(ofSize: 120, weight: .heavy)
        countdownLabel.textColor = .white
        countdownLabel.textAlignment = .center
        countdownLabel.layer.shadowColor = Theme.accent.cgColor
        countdownLabel.layer.shadowOpacity = 1
        countdownLabel.layer.shadowRadius = 30
        countdownLabel.layer.shadowOffset = .zero
        countdownLabel.translatesAutoresizingMaskIntoConstraints = false
        countdownLabel.isHidden = true
        view.addSubview(countdownLabel)

        NSLayoutConstraint.activate([
            gameView.topAnchor.constraint(equalTo: view.topAnchor),
            gameView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            gameView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            gameView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            left.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            left.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            left.trailingAnchor.constraint(lessThanOrEqualTo: view.centerXAnchor),

            right.topAnchor.constraint(equalTo: left.topAnchor),
            right.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            right.leadingAnchor.constraint(greaterThanOrEqualTo: view.centerXAnchor),

            pauseButton.topAnchor.constraint(equalTo: right.bottomAnchor, constant: 10),
            pauseButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            pauseButton.widthAnchor.constraint(equalToConstant: 40),
            pauseButton.heightAnchor.constraint(equalToConstant: 40),

            countdownLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            countdownLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])

        loadAudio()
        beginCountdown()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
    }

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }

    // MARK: - Аудио

    private func loadAudio() {
        let url = Bundle.main.url(forResource: map.audioName, withExtension: "m4a")
            ?? Bundle.main.url(forResource: map.audioName, withExtension: "m4a", subdirectory: "audio")
        guard let audioURL = url, let player = try? AVAudioPlayer(contentsOf: audioURL) else {
            audioFallback = true
            return
        }
        player.prepareToPlay()
        audioPlayer = player
    }

    private func currentGameTime() -> Double {
        let elapsed: Double
        if !audioFallback, let player = audioPlayer {
            elapsed = player.currentTime * 1000
        } else {
            elapsed = (CACurrentMediaTime() - audioStart) * 1000
        }
        return elapsed + map.offset
    }

    // MARK: - Запуск и цикл

    private func beginCountdown() {
        countdownLabel.isHidden = false
        let sequence = ["3", "2", "1", "GO!"]
        for (index, text) in sequence.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index) * 0.7) { [weak self] in
                guard let self = self, !self.started else { return }
                self.countdownLabel.text = text
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(sequence.count - 1) * 0.7 + 0.3) { [weak self] in
            self?.startPlay()
        }
    }

    private func startPlay() {
        guard !started else { return }
        started = true
        countdownLabel.isHidden = true

        if let player = audioPlayer, !audioFallback {
            player.currentTime = 0
            if !player.play() {
                audioFallback = true
            }
        } else {
            audioFallback = true
        }
        audioStart = CACurrentMediaTime()

        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func tick() {
        guard started, !finished, !paused else { return }
        let now = currentGameTime()
        gameView.advance(to: now)
        let audioDurationMs = (audioPlayer?.duration ?? 0) * 1000
        if gameView.engine.shouldFinish(now: now, audioDurationMs: audioDurationMs) {
            finishGame()
        }
    }

    private func finishGame() {
        guard !finished else { return }
        finished = true
        displayLink?.invalidate()
        displayLink = nil
        audioPlayer?.pause()

        let engine = gameView.engine
        let previous = GameSettings.shared.best(for: map.id)
        let accuracy = engine.accuracy
        GameSettings.shared.saveBest(mapId: map.id, acc: accuracy, rank: engine.rank)

        let result = GameResult(
            map: map,
            rank: engine.rank,
            score: engine.score,
            accuracy: accuracy,
            fullCombo: engine.isFullCombo,
            counts: engine.counts,
            maxCombo: engine.maxCombo,
            total: engine.totalCount,
            previousBest: previous
        )
        navigationController?.pushViewController(ResultsViewController(result: result), animated: true)
    }

    // MARK: - Пауза / выход

    @objc private func pauseTapped() {
        guard started, !finished, !paused else { return }
        paused = true
        audioPlayer?.pause()

        let alert = UIAlertController(title: "Пауза", message: "Выйти из песни?", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Продолжить", style: .cancel) { [weak self] _ in
            self?.resume()
        })
        alert.addAction(UIAlertAction(title: "Выйти", style: .destructive) { [weak self] _ in
            self?.exitToMenu()
        })
        present(alert, animated: true)
    }

    private func resume() {
        guard !finished else { return }
        paused = false
        if audioFallback {
            let elapsed = gameView.now - map.offset
            audioStart = CACurrentMediaTime() - elapsed / 1000
        } else {
            audioPlayer?.play()
        }
    }

    private func exitToMenu() {
        finished = true
        displayLink?.invalidate()
        displayLink = nil
        audioPlayer?.stop()
        navigationController?.popToRootViewController(animated: true)
    }

    // MARK: - Отклик

    private func feedback(for judgment: Judgment) {
        switch judgment {
        case .perfect, .good:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .meh:
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        case .miss:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}