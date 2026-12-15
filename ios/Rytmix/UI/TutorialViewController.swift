import UIKit

final class TutorialViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.bg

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

        let titleLabel = UILabel()
        titleLabel.text = "Как играть"
        titleLabel.font = .systemFont(ofSize: 26, weight: .heavy)
        titleLabel.textColor = Theme.accent2
        titleLabel.textAlignment = .center

        let bodyLabel = UILabel()
        bodyLabel.numberOfLines = 0
        bodyLabel.textAlignment = .center
        bodyLabel.font = .systemFont(ofSize: 15.5, weight: .regular)
        bodyLabel.textColor = Theme.text
        bodyLabel.text = """
        В ряд падают круги — каждый в своей дорожке.

        К касанию круг приближается к линии-мишени внизу экрана, а вокруг него сжимается кольцо.

        Нажимай на круг ровно в тот момент, когда кольцо совпадает с границей круга.

        Точнее попадание → выше оценка и комбо.
        """

        let judgmentRow = UIStackView()
        judgmentRow.axis = .horizontal
        judgmentRow.spacing = 10
        judgmentRow.distribution = .equalSpacing
        judgmentRow.alignment = .center
        let judgments: [(String, UIColor)] = [
            ("300", Theme.accent2), ("100", Theme.good), ("50", Theme.meh), ("MISS", Theme.miss),
        ]
        for (text, color) in judgments {
            let label = UILabel()
            label.text = text
            label.font = .systemFont(ofSize: 18, weight: .heavy)
            label.textColor = color
            judgmentRow.addArrangedSubview(label)
        }

        let holdLabel = UILabel()
        holdLabel.numberOfLines = 0
        holdLabel.textAlignment = .center
        holdLabel.font = .systemFont(ofSize: 15, weight: .regular)
        holdLabel.textColor = Theme.dim
        holdLabel.text = "Длинные ноты: попади по началу и держи палец до конца."

        let doneButton = makeButton(title: "Понятно", primary: true)
        doneButton.addTarget(self, action: #selector(done), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [titleLabel, bodyLabel, judgmentRow, holdLabel, doneButton])
        stack.axis = .vertical
        stack.spacing = 14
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

            stack.topAnchor.constraint(equalTo: panel.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -24),
            stack.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -20),

            doneButton.heightAnchor.constraint(equalToConstant: 50),
        ])
    }

    @objc private func done() {
        GameSettings.shared.seenTutorial = true
        navigationController?.popViewController(animated: true)
    }
}