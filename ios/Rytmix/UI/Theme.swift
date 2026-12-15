import UIKit

enum Theme {
    static let bg = UIColor(red: 0.027, green: 0.012, blue: 0.059, alpha: 1)
    static let bg2 = UIColor(red: 0.063, green: 0.024, blue: 0.169, alpha: 1)
    static let panel = UIColor(red: 0.078, green: 0.047, blue: 0.157, alpha: 0.92)
    static let accent = UIColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 1)
    static let accent2 = UIColor(red: 0.133, green: 0.827, blue: 0.933, alpha: 1)
    static let pink = UIColor(red: 0.957, green: 0.447, blue: 0.714, alpha: 1)
    static let text = UIColor(red: 0.925, green: 0.906, blue: 1.0, alpha: 1)
    static let dim = UIColor(red: 0.616, green: 0.576, blue: 0.78, alpha: 1)
    static let good = UIColor(red: 0.29, green: 0.871, blue: 0.502, alpha: 1)
    static let meh = UIColor(red: 0.98, green: 0.8, blue: 0.082, alpha: 1)
    static let miss = UIColor(red: 0.973, green: 0.443, blue: 0.443, alpha: 1)

    static let laneColors: [UIColor] = [
        accent2,
        UIColor(red: 0.655, green: 0.545, blue: 0.98, alpha: 1),
        pink,
        good,
    ]

    static func color(for judgment: Judgment) -> UIColor {
        switch judgment {
        case .perfect: return accent2
        case .good: return good
        case .meh: return meh
        case .miss: return miss
        }
    }
}

/// Градиентный фон, растягивается вместе с view.
final class GradientBackgroundView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = [
            UIColor(red: 0.09, green: 0.03, blue: 0.22, alpha: 1).cgColor,
            UIColor(red: 0.02, green: 0.01, blue: 0.05, alpha: 1).cgColor,
        ]
        gradient.startPoint = CGPoint(x: 0.1, y: 0)
        gradient.endPoint = CGPoint(x: 0.9, y: 1)
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Кнопка в неоновом стиле (совместима с iOS 13, без UIButton.Configuration).
func makeButton(title: String, primary: Bool) -> UIButton {
    let button = UIButton(type: .system)
    button.setTitle(title, for: .normal)
    button.titleLabel?.font = .systemFont(ofSize: 16, weight: .semibold)
    button.layer.cornerRadius = 14
    button.translatesAutoresizingMaskIntoConstraints = false
    if primary {
        button.backgroundColor = Theme.accent
        button.setTitleColor(.white, for: .normal)
        button.layer.shadowColor = Theme.accent.cgColor
        button.layer.shadowOpacity = 0.5
        button.layer.shadowRadius = 14
        button.layer.shadowOffset = CGSize(width: 0, height: 6)
    } else {
        button.backgroundColor = Theme.panel
        button.setTitleColor(Theme.text, for: .normal)
        button.layer.borderWidth = 1
        button.layer.borderColor = Theme.accent.withAlphaComponent(0.5).cgColor
    }
    return button
}
