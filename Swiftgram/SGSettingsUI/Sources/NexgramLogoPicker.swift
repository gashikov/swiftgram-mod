import Foundation
import UIKit
import SGSimpleSettings

/// This changes only the in-app artwork; it does not call setAlternateIconName.
public func nexgramInternalLogo(size: CGFloat = 30.0, choice override: String? = nil) -> UIImage {
    let choice = override ?? UserDefaults.standard.string(forKey: "nexgram.internalLogo") ?? "duck"
    if choice == "duck" {
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { _ in
            let rect = CGRect(x: 0.0, y: 0.0, width: size, height: size)
            if let icon = UIImage(named: "DuckyAppBadge") {
                icon.draw(in: rect)
            } else {
                let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: size * 0.8)]
                ("🦆" as NSString).draw(in: rect, withAttributes: attributes)
            }
        }
    }
    let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any]
    let alternates = icons?["CFBundleAlternateIcons"] as? [String: Any]
    let alternateName = UIApplication.shared.alternateIconName
    let currentIcon = alternateName.flatMap { alternates?[$0] as? [String: Any] } ?? (icons?["CFBundlePrimaryIcon"] as? [String: Any])
    if choice == "app", let currentIcon,
       let names = currentIcon["CFBundleIconFiles"] as? [String],
       let name = names.last, let icon = UIImage(named: name) {
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { _ in
            icon.draw(in: CGRect(x: 0.0, y: 0.0, width: size, height: size))
        }
    }
    if choice == "app", alternateName == nil, let icon = UIImage(named: "DuckyAppBadge") {
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { _ in
            icon.draw(in: CGRect(x: 0.0, y: 0.0, width: size, height: size))
        }
    }
    let color: UIColor
    switch choice {
    case "violet": color = UIColor(red: 0.48, green: 0.30, blue: 0.90, alpha: 1.0)
    case "dark": color = UIColor(red: 0.14, green: 0.16, blue: 0.22, alpha: 1.0)
    default: color = UIColor(red: 42.0 / 255.0, green: 171.0 / 255.0, blue: 238.0 / 255.0, alpha: 1.0)
    }
    return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { context in
        let bounds = CGRect(x: 0.0, y: 0.0, width: size, height: size)
        color.setFill()
        UIBezierPath(roundedRect: bounds, cornerRadius: size * 0.24).fill()
        context.cgContext.setStrokeColor(UIColor.white.cgColor)
        context.cgContext.setLineWidth(size * 0.12)
        context.cgContext.setLineCap(.round)
        context.cgContext.setLineJoin(.round)
        context.cgContext.move(to: CGPoint(x: size * 0.27, y: size * 0.76))
        context.cgContext.addLine(to: CGPoint(x: size * 0.27, y: size * 0.24))
        context.cgContext.addLine(to: CGPoint(x: size * 0.73, y: size * 0.76))
        context.cgContext.addLine(to: CGPoint(x: size * 0.73, y: size * 0.24))
        context.cgContext.strokePath()
    }
}

final class NexgramLogoPicker: UITableViewController {
    private let russian: Bool
    private let selected: () -> Void
    private let values = ["duck", "blue", "violet", "dark", "app"]
    init(russian: Bool, selected: @escaping () -> Void) {
        self.russian = russian
        self.selected = selected
        super.init(style: .grouped)
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = self.russian ? "Логотип" : "Logo"
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: self.russian ? "Закрыть" : "Close", style: .done, target: self, action: #selector(self.close))
    }
    @objc private func close() { self.dismiss(animated: true) }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { return self.values.count }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        let choice = self.values[indexPath.row]
        let current = UserDefaults.standard.string(forKey: "nexgram.internalLogo") ?? "duck"
        cell.imageView?.image = nexgramInternalLogo(size: 30.0, choice: choice)
        let ru = ["Утка", "Синяя N", "Фиолетовая N", "Тёмная N", "Как иконка приложения"]
        let en = ["Duck", "Blue N", "Violet N", "Dark N", "Same as app icon"]
        cell.textLabel?.text = self.russian ? ru[indexPath.row] : en[indexPath.row]
        cell.accessoryType = current == choice ? .checkmark : .none
        return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        UserDefaults.standard.set(self.values[indexPath.row], forKey: "nexgram.internalLogo")
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
        self.selected()
        tableView.reloadData()
    }
}
