import Foundation
import UIKit
import AccountContext
import ComponentFlow
import GiftItemComponent
import TelegramCore

/// A read-only preview. The add callback persists metadata only after confirmation.
final class NexgramGiftImportPreviewController: UIViewController {
    private let context: AccountContext
    private let gift: StarGift.UniqueGift
    private let add: () -> Void
    private let giftView = ComponentView<Empty>()
    private let picture = UIView()
    private let titleLabel = UILabel()
    private let notice = UILabel()
    private let addButton = UIButton(type: .system)
    private let cancelButton = UIButton(type: .system)

    init(context: AccountContext, gift: StarGift.UniqueGift, add: @escaping () -> Void) {
        self.context = context
        self.gift = gift
        self.add = add
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { preconditionFailure() }

    override func viewDidLoad() {
        super.viewDidLoad()
        let data = self.context.sharedContext.currentPresentationData.with { $0 }
        let russian = data.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        self.view.backgroundColor = data.theme.list.blocksBackgroundColor
        self.picture.isUserInteractionEnabled = false
        self.titleLabel.text = "\(self.gift.title) #\(self.gift.number)"
        self.titleLabel.font = .systemFont(ofSize: 22.0, weight: .semibold)
        self.titleLabel.textColor = data.theme.list.itemPrimaryTextColor
        self.titleLabel.textAlignment = .center
        self.titleLabel.numberOfLines = 2
        self.notice.text = russian ? "Локальный предпросмотр. Владение не изменится." : "Local preview. Ownership will not change."
        self.notice.font = .systemFont(ofSize: 14.0)
        self.notice.textColor = data.theme.list.itemSecondaryTextColor
        self.notice.textAlignment = .center
        self.notice.numberOfLines = 0
        self.addButton.setTitle(russian ? "Добавить" : "Add", for: .normal)
        self.cancelButton.setTitle(russian ? "Отмена" : "Cancel", for: .normal)
        self.addButton.addTarget(self, action: #selector(self.addPressed), for: .touchUpInside)
        self.cancelButton.addTarget(self, action: #selector(self.cancelPressed), for: .touchUpInside)
        for child in [self.picture, self.titleLabel, self.notice, self.addButton, self.cancelButton] { self.view.addSubview(child) }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = self.view.bounds.width
        let side = min(240.0, max(120.0, self.view.bounds.height * 0.35), width - 40.0)
        let top = self.view.safeAreaInsets.top + 24.0
        self.picture.frame = CGRect(x: (width - side) / 2.0, y: top, width: side, height: side)
        self.titleLabel.frame = CGRect(x: 20.0, y: self.picture.frame.maxY + 12.0, width: width - 40.0, height: 54.0)
        self.notice.frame = CGRect(x: 20.0, y: self.titleLabel.frame.maxY + 4.0, width: width - 40.0, height: 44.0)
        self.addButton.frame = CGRect(x: 20.0, y: self.notice.frame.maxY + 8.0, width: width - 40.0, height: 44.0)
        self.cancelButton.frame = CGRect(x: 20.0, y: self.addButton.frame.maxY, width: width - 40.0, height: 44.0)
        let data = self.context.sharedContext.currentPresentationData.with { $0 }
        let _ = self.giftView.update(transition: .immediate, component: AnyComponent(GiftItemComponent(context: self.context, style: .glass, theme: data.theme, strings: data.strings, subject: .uniqueGift(gift: self.gift, price: nil), mode: .preview)), environment: {}, containerSize: self.picture.bounds.size)
        if let view = self.giftView.view {
            if view.superview !== self.picture { self.picture.addSubview(view) }
            view.frame = self.picture.bounds
        }
    }
    @objc private func addPressed() { self.dismiss(animated: true, completion: self.add) }
    @objc private func cancelPressed() { self.dismiss(animated: true) }
}
