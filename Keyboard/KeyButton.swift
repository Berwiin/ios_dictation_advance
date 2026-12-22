import UIKit

/// Klávesa ve stylu systémové klávesnice.
final class KeyButton: UIButton {
    private static let fill = UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.42, alpha: 1) : .white }

    convenience init(symbol: String) {
        self.init(frame: .zero)
        setSymbol(symbol)
    }

    convenience init(title: String) {
        self.init(frame: .zero)
        setTitle(title, for: .normal)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Self.fill
        tintColor = .label
        setTitleColor(.label, for: .normal)
        titleLabel?.font = .systemFont(ofSize: 16)
        layer.cornerRadius = 8
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    func setSymbol(_ name: String) {
        let configuration = UIImage.SymbolConfiguration(pointSize: 18)
        setImage(UIImage(systemName: name, withConfiguration: configuration), for: .normal)
    }

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? .systemGray3 : Self.fill }
    }
}
