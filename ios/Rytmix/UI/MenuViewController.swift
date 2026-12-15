import UIKit

final class SongRowView: UIView {
    var onTap: (() -> Void)?

    init(index: Int, map: BeatMap, best: GameSettings.Best?) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = Theme.panel
        layer.cornerRadius = 16
        layer.borderWidth = 1
        layer.borderColor = Theme.accent.withAlphaComponent(0.45).cgColor

        let badge = UILabel()
        badge.text = String(format: "%02d", index + 1)
        badge.font = .systemFont(ofSize: 15, weight: .bold)
        badge.textColor = .white
        badge.textAlignment = .center
        badge.backgroundColor = Theme.accent
        badge.layer.cornerRadius = 12
        badge.layer.masksToBounds = true
        badge.translatesAutoresizingMaskIntoConstraints = false

        let title = UILabel()
        title.text = map.title
        title.font = .systemFont(ofSize: 17, weight: .semibold)
        title.textColor = Theme.text
        title.lineBreakMode = .byTruncatingTail

        let artist = UILabel()
        artist.text = map.artist
        artist.font = .systemFont(ofSize: 13, weight: .regular)
        artist.textColor = Theme.dim
        artist.lineBreakMode = .byTruncatingTail

        let bestLabel = UILabel()
        if let best = best {
            bestLabel.text = String(format: "Рекорд: %.2f%% · %@", best.acc, best.rank)
        } else {
            bestLabel.text = ""
        }
        bestLabel.font = .systemFont(ofSize: 12, weight: .regular)
        bestLabel.textColor = Theme.accent2

        let textStack = UIStackView(arrangedSubviews: [title, artist, bestLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .fill
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.isUserInteractionEnabled = false

        let arrow = UILabel()
        arrow.text = best?.rank ?? "▶"
        arrow.font = .systemFont(ofSize: 18, weight: .bold)
        arrow.textColor = Theme.pink
        arrow.translatesAutoresizingMaskIntoConstraints = false
        arrow.setContentHuggingPriority(.required, for: .horizontal)
        arrow.setContentCompressionResistancePriority(.required, for: .horizontal)

        addSubview(badge)
        addSubview(textStack)
        addSubview(arrow)

        NSLayoutConstraint.activate([
            badge.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            badge.centerYAnchor.constraint(equalTo: centerYAnchor),
            badge.widthAnchor.constraint(equalToConstant: 46),
            badge.heightAnchor.constraint(equalToConstant: 46),

            textStack.leadingAnchor.constraint(equalTo: badge.trailingAnchor, constant: 14),
            textStack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            textStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
            textStack.trailingAnchor.constraint(equalTo: arrow.leadingAnchor, constant: -10),

            arrow.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            arrow.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        addGestureRecognizer(tap)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    @objc private func handleTap() {
        onTap?()
    }
}

final class MenuViewController: UIViewController {
    private let maps = BeatMap.loadBundled()
    private var didTryTutorial = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.bg

        let background = GradientBackgroundView(frame: .zero)
        background.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(background)

        let logo = UILabel()
        logo.text = "Rytmix"
        logo.font = .systemFont(ofSize: 52, weight: .heavy)
        logo.textColor = Theme.accent2
        logo.textAlignment = .center
        logo.layer.shadowColor = Theme.accent.cgColor
        logo.layer.shadowOpacity = 0.7
        logo.layer.shadowRadius = 18
        logo.layer.shadowOffset = .zero

        let tagline = UILabel()
        tagline.text = "ритм-игра в стиле osu!"
        tagline.font = .systemFont(ofSize: 15, weight: .regular)
        tagline.textColor = Theme.dim
        tagline.textAlignment = .center

        let header = UIStackView(arrangedSubviews: [logo, tagline])
        header.axis = .vertical
        header.spacing = 2
        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(header)

        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = true
        view.addSubview(scrollView)

        let list = UIStackView()
        list.axis = .vertical
        list.spacing = 10
        list.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(list)

        for (index, map) in maps.enumerated() {
            let row = SongRowView(index: index, map: map, best: GameSettings.shared.best(for: map.id))
            row.onTap = { [weak self] in
                self?.openGame(map: map)
            }
            list.addArrangedSubview(row)
        }

        let howButton = makeButton(title: "Как играть", primary: false)
        let cfgButton = makeButton(title: "Настройки", primary: false)
        howButton.addTarget(self, action: #selector(openTutorial), for: .touchUpInside)
        cfgButton.addTarget(self, action: #selector(openSettings), for: .touchUpInside)

        let foot = UIStackView(arrangedSubviews: [howButton, cfgButton])
        foot.axis = .horizontal
        foot.spacing = 10
        foot.distribution = .fillEqually
        foot.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(foot)

        NSLayoutConstraint.activate([
            background.topAnchor.constraint(equalTo: view.topAnchor),
            background.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            background.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            background.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            header.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            scrollView.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 14),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: foot.topAnchor, constant: -8),

            list.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 8),
            list.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -8),
            list.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            list.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),

            foot.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            foot.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            foot.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            foot.heightAnchor.constraint(equalToConstant: 50),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        if !didTryTutorial && !GameSettings.shared.seenTutorial {
            didTryTutorial = true
            openTutorial()
        }
    }

    private func openGame(map: BeatMap) {
        navigationController?.pushViewController(GameViewController(map: map), animated: true)
    }

    @objc private func openTutorial() {
        navigationController?.pushViewController(TutorialViewController(), animated: true)
    }

    @objc private func openSettings() {
        navigationController?.pushViewController(SettingsViewController(), animated: true)
    }
}
