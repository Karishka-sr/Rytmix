import UIKit

struct GameResult {
    let map: BeatMap
    let rank: String
    let score: Int
    let accuracy: Double
    let fullCombo: Bool
    let counts: [Judgment: Int]
    let maxCombo: Int
    let total: Int
    let previousBest: GameSettings.Best?
}

final class ResultsViewController: UIViewController {
    private let result: GameResult

    init(result: GameResult) {
        self.result = result
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.bg
        navigationItem.hidesBackButton = true

        let background = GradientBackgroundView(frame: .zero)
        background.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(background)

        let panel = UIView()
        panel.backgroundColor = Theme.panel
        panel.layer.cornerRadius = 22
        panel.layer.borderWidth = 1
        panel.layer.borderColor = Theme.accent.withAlphaComponent(0.4).cgColor
        panel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(panel)

        let rankLabel = UILabel()
        rankLabel.text = result.rank
        rankLabel.font = .systemFont(ofSize: 110, weight: .heavy)
        rankLabel.textColor = Theme.accent2
        rankLabel.textAlignment = .center
        rankLabel.layer.shadowColor = Theme.accent.cgColor
        rankLabel.layer.shadowOpacity = 0.8
        rankLabel.layer.shadowRadius = 24
        rankLabel.layer.shadowOffset = .zero

        let titleLabel = UILabel()
        titleLabel.text = "\(result.map.title) — \(result.map.artist)"
        titleLabel.font = .systemFont(ofSize: 18, weight: .bold)
        titleLabel.textColor = Theme.text
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 2

        let scoreLabel = UILabel()
        scoreLabel.text = "\(result.score)"
        scoreLabel.font = .systemFont(ofSize: 34, weight: .heavy)
        scoreLabel.textColor = Theme.accent2
        scoreLabel.textAlignment = .center

        let subText: String
        if result.fullCombo {
            subText = String(format: "%.2f%% · FULL COMBO", result.accuracy)
        } else if result.maxCombo > 0 {
            subText = String(format: "%.2f%% · Лучшее комбо: %d", result.accuracy, result.maxCombo)
        } else {
            subText = String(format: "%.2f%% · —", result.accuracy)
        }
        let subLabel = UILabel()
        subLabel.text = subText
        subLabel.font = .systemFont(ofSize: 15, weight: .regular)
        subLabel.textColor = Theme.dim
        subLabel.textAlignment = .center

        let judges = UIStackView()
        judges.axis = .horizontal
        judges.distribution = .equalSpacing
        judges.alignment = .top
        let judgeData: [(Judgment, Int)] = [
            (.perfect, result.counts[.perfect] ?? 0),
            (.good, result.counts[.good] ?? 0),
            (.meh, result.counts[.meh] ?? 0),
            (.miss, result.counts[.miss] ?? 0),
        ]
        for (judgment, count) in judgeData {
            let nameLabel = UILabel()
            nameLabel.text = judgment.label
            nameLabel.font = .systemFont(ofSize: 15, weight: .semibold)
            nameLabel.textColor = Theme.color(for: judgment)
            nameLabel.textAlignment = .center

            let countLabel = UILabel()
            countLabel.text = "\(count)"
            countLabel.font = .systemFont(ofSize: 22, weight: .heavy)
            countLabel.textColor = Theme.text
            countLabel.textAlignment = .center

            let col = UIStackView(arrangedSubviews: [nameLabel, countLabel])
            col.axis = .vertical
            col.spacing = 4
            col.alignment = .center
            judges.addArrangedSubview(col)
        }

        let bestLabel = UILabel()
        if let prev = result.previousBest {
            bestLabel.text = String(format: "Лучший результат: %.2f%% · %@", prev.acc, prev.rank)
        } else {
            bestLabel.text = "Лучший результат: —"
        }
        bestLabel.font = .systemFont(ofSize: 14, weight: .regular)
        bestLabel.textColor = Theme.dim
        bestLabel.textAlignment = .center

        let retryButton = makeButton(title: "Ещё раз", primary: true)
        retryButton.addTarget(self, action: #selector(retry), for: .touchUpInside)

        let menuButton = makeButton(title: "К выбору песни", primary: false)
        menuButton.addTarget(self, action: #selector(backToMenu), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [
            rankLabel, titleLabel, scoreLabel, subLabel, judges, bestLabel, retryButton, menuButton,
        ])
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .fill
        stack.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(stack)

        NSLayoutConstraint.activate([
            background.topAnchor.constraint(equalTo: view.topAnchor),
            background.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            background.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            background.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            panel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            panel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            panel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 22),
            stack.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -22),
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -20),

            retryButton.heightAnchor.constraint(equalToConstant: 50),
            menuButton.heightAnchor.constraint(equalToConstant: 50),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
    }

    @objc private func retry() {
        guard let nav = navigationController else { return }
        var controllers = nav.viewControllers
        while let last = controllers.last, (last is ResultsViewController || last is GameViewController) {
            controllers.removeLast()
        }
        controllers.append(GameViewController(map: result.map))
        nav.setViewControllers(controllers, animated: true)
    }

    @objc private func backToMenu() {
        navigationController?.popToRootViewController(animated: true)
    }
}