import Foundation
import UIKit
import AccountContext
import Display
import SwiftSignalKit
import TelegramCore
import TelegramStringFormatting

// Public Fragment metadata is descriptive, never evidence of local ownership.
func nexgramPresentCollectibleCard(context: AccountContext, controller: ViewController, value: String, isPhone: Bool) {
    controller.present(UINavigationController(rootViewController: NexgramCollectibleCard(context: context, value: value, isPhone: isPhone)), animated: true)
}

private final class NexgramCollectibleCard: UIViewController {
    private let context: AccountContext
    private let value: String
    private let isPhone: Bool
    private let russian: Bool
    private let details = UILabel()
    private var infoDisposable: Disposable?

    init(context: AccountContext, value: String, isPhone: Bool) {
        self.context = context
        self.value = value
        self.isPhone = isPhone
        self.russian = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        super.init(nibName: nil, bundle: nil)
        self.title = self.russian ? "Коллекционный предмет" : "Collectible"
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    deinit { self.infoDisposable?.dispose() }
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemGroupedBackground
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: self.russian ? "Закрыть" : "Close", style: .done, target: self, action: #selector(self.close))
        let symbol = UILabel()
        symbol.text = self.isPhone ? "✦" : "@"
        symbol.font = .systemFont(ofSize: 78.0, weight: .bold)
        symbol.textColor = .systemBlue
        symbol.textAlignment = .center
        let title = UILabel()
        title.text = self.isPhone ? self.value : "@" + self.value
        title.font = .systemFont(ofSize: 24.0, weight: .semibold)
        title.textAlignment = .center
        title.numberOfLines = 0
        self.details.font = .preferredFont(forTextStyle: .body)
        self.details.numberOfLines = 0
        self.details.textAlignment = .center
        self.details.text = self.russian ? "Загрузка данных о покупке…" : "Loading purchase data…"
        let disclaimer = UILabel()
        disclaimer.text = self.russian ? "Локальное отображение. Не подтверждает владение и не изменяет профиль Telegram." : "Local display only. Does not indicate ownership or change your Telegram profile."
        disclaimer.textColor = .secondaryLabel
        disclaimer.font = .preferredFont(forTextStyle: .footnote)
        disclaimer.textAlignment = .center
        disclaimer.numberOfLines = 0
        let stack = UIStackView(arrangedSubviews: [symbol, title, self.details, disclaimer])
        stack.axis = .vertical
        stack.spacing = 20.0
        stack.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.leadingAnchor, constant: 28.0),
            stack.trailingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.trailingAnchor, constant: -28.0)
        ])
        let query: Signal<TelegramCollectibleItemInfo?, NoError>
        if self.isPhone {
            let normalized = self.value.filter { $0.isNumber || $0 == "+" }
            query = self.context.engine.peers.getCollectiblePhoneNumberInfo(phoneNumber: normalized)
        } else {
            query = self.context.engine.peers.getCollectibleUsernameInfo(username: self.value)
        }
        self.infoDisposable = (query |> deliverOnMainQueue).start(next: { [weak self] info in
            guard let self else { return }
            guard let info else {
                self.details.text = self.russian ? "Данные о покупке недоступны" : "Purchase data unavailable"
                return
            }
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            let date = formatter.string(from: Date(timeIntervalSince1970: Double(info.purchaseDate)))
            var lines = [(self.russian ? "Покупка на Fragment: " : "Fragment purchase: ") + date]
            if info.cryptoCurrency.uppercased() == "TON" {
                let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
                let amount = formatTonAmountText(info.cryptoCurrencyAmount, dateTimeFormat: presentationData.dateTimeFormat)
                lines.append((self.russian ? "Цена: " : "Price: ") + amount + " TON")
            }
            self.details.text = lines.joined(separator: "\n")
        })
    }
    @objc private func close() { self.dismiss(animated: true) }
}
