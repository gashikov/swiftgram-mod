import Foundation
import UIKit
import AccountContext
import ComponentFlow
import GiftItemComponent
import TelegramCore

// Presentation only. No server ownership, purchase, transfer, or gift reference is created.
final class NexgramChatGiftAppearanceCard: UIViewController {
    private let context: AccountContext
    private let gift: StarGift.UniqueGift
    private let showOriginal: () -> Void
    private let image = ComponentView<Empty>()
    private let imageContainer = UIView()
    private let nameLabel = UILabel()
    private let notice = UILabel()
    private let originalButton = UIButton(type: .system)
    init(context: AccountContext, gift: StarGift.UniqueGift, showOriginal: @escaping () -> Void) {
        self.context = context; self.gift = gift; self.showOriginal = showOriginal
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let data = self.context.sharedContext.currentPresentationData.with { $0 }
        let ru = data.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        self.title = ru ? "Оформление подарка" : "Gift appearance"
        self.view.backgroundColor = data.theme.list.blocksBackgroundColor
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: ru ? "Закрыть" : "Close", style: .done, target: self, action: #selector(self.close))
        self.nameLabel.text = "\(self.gift.title) #\(self.gift.number)"
        self.nameLabel.font = .systemFont(ofSize: 21.0, weight: .semibold)
        self.nameLabel.textAlignment = .center
        self.nameLabel.textColor = data.theme.list.itemPrimaryTextColor
        self.notice.text = ru ? "Только оформление. Настоящий подарок и владелец не изменены." : "Appearance only. The actual gift and its owner are unchanged."
        self.notice.numberOfLines = 0; self.notice.textAlignment = .center
        self.notice.textColor = data.theme.list.itemSecondaryTextColor
        self.originalButton.setTitle(ru ? "Показать оригинал" : "Show original", for: .normal)
        self.originalButton.addTarget(self, action: #selector(self.originalPressed), for: .touchUpInside)
        for view in [self.imageContainer, self.nameLabel, self.notice, self.originalButton] { self.view.addSubview(view) }
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let w = self.view.bounds.width
        let side = min(240.0, w - 40.0, self.view.bounds.height * 0.4)
        self.imageContainer.frame = CGRect(x: (w - side) / 2.0, y: self.view.safeAreaInsets.top + 20.0, width: side, height: side)
        self.nameLabel.frame = CGRect(x: 20, y: self.imageContainer.frame.maxY + 12, width: w - 40, height: 40)
        self.notice.frame = CGRect(x: 20, y: self.nameLabel.frame.maxY + 8, width: w - 40, height: 60)
        self.originalButton.frame = CGRect(x: 20, y: self.notice.frame.maxY + 8, width: w - 40, height: 50)
        let data = self.context.sharedContext.currentPresentationData.with { $0 }
        let _ = self.image.update(transition: .immediate, component: AnyComponent(GiftItemComponent(context: self.context, style: .glass, theme: data.theme, strings: data.strings, subject: .uniqueGift(gift: self.gift, price: nil), mode: .preview)), environment: {}, containerSize: self.imageContainer.bounds.size)
        if let view = self.image.view { if view.superview !== self.imageContainer { self.imageContainer.addSubview(view) }; view.frame = self.imageContainer.bounds }
    }
    @objc private func close() { self.dismiss(animated: true) }
    @objc private func originalPressed() { self.dismiss(animated: true, completion: self.showOriginal) }
}
