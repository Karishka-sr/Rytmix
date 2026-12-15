import UIKit

final class SettingsViewController: UIViewController {
    private let offsetLabel = UILabel()
    private let approachLabel = UILabel()
    private let offsetSlider = UISlider()
    private let approachSlider = UISlider()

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
        titleLabel.text = "Настройки"
        titleLabel.font = .systemFont(ofSize: 26, weight: .heavy)
        titleLabel.textColor = Theme.accent2
        titleLabel.textAlignment = .center

        let offsetHeader = makeHeaderRow(title: "Калибровка, мс", valueLabel: offsetLabel)
        offsetSlider.minimumValue = -200
        offsetSlider.maximumValue = 200
        offsetSlider.value = Float(GameSettings.shared.offsetMs)
        offsetSlider.addTarget(self, action: #selector(offsetChanged), for: .valueChanged)
        offsetLabel.text = "\(Int(GameSettings.shared.offsetMs))"

        let offsetHint = UILabel()
        offsetHint.numberOfLines = 0
        offsetHint.font = .systemFont(ofSize: 13, weight: .regular)
        offsetHint.textColor = Theme.dim
        offsetHint.text = "Положительное значение — нажимать чуть раньше. Подстрой под своё устройство."

        let approachHeader = makeHeaderRow(title: "Скорость кольца сближения", valueLabel: approachLabel)
        approachSlider.minimumValue = 450
        approachSlider.maximumValue = 1200
        approachSlider.value = Float(GameSettings.shared.approachMs)
        approachSlider.addTarget(self, action: #selector(approachChanged), for: .valueChanged)
        approachLabel.text = "\(Int(GameSettings.shared.approachMs))"

        let doneButton = makeButton(title: "Готово", primary: true)
        doneButton.addTarget(self, action: #selector(done), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [
            titleLabel, offsetHeader, offsetSlider, offsetHint, approachHeader, approachSlider, doneButton,
        ])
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

    private func makeHeaderRow(title: String, valueLabel: UILabel) -> UIView {
        let name = UILabel()
        name.text = title
        name.font = .systemFont(ofSize: 15, weight: .semibold)
        name.textColor = Theme.text

        valueLabel.font = .systemFont(ofSize: 15, weight: .bold)
        valueLabel.textColor = Theme.accent2
        valueLabel.textAlignment = .right

        let row = UIStackView(arrangedSubviews: [name, valueLabel])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        row.distribution = .fill
        return row
    }

    @objc private func offsetChanged() {
        let value = Double(Int(offsetSlider.value.rounded()))
        GameSettings.shared.offsetMs = value
        offsetLabel.text = "\(Int(value))"
    }

    @objc private func approachChanged() {
        let raw = Double(approachSlider.value.rounded())
        let stepped = (raw / 25).rounded() * 25
        GameSettings.shared.approachMs = stepped
        approachLabel.text = "\(Int(stepped))"
    }

    @objc private func done() {
        navigationController?.popViewController(animated: true)
    }
}