import UIKit
import AccountContext
import ComponentFlow
import AvatarNode
import GiftAnimationComponent
import Display
import SGSimpleSettings
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramStringFormatting

// Local-only viewer: it never creates a server gift reference, sale or transfer.
public func nexgramPresentLocalGiftDetails(context: AccountContext, controller: ViewController, presentationData: PresentationData, record: NexgramLocalGift) {
    guard SGSimpleSettings.shared.newLocalPremiumUI else { return }
    controller.present(UINavigationController(rootViewController: NexgramLocalGiftDetailsController(context: context, presentationData: presentationData, record: record)), animated: true)
}

private final class NexgramLocalGiftDetailsController: UIViewController {
    private let context: AccountContext
    private let presentationData: PresentationData
    private let record: NexgramLocalGift
    private let russian: Bool
    private let giftView = ComponentView<Empty>()
    private let giftContainer = UIView()
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let ownerLabel = UILabel()
    private let ownerAvatar = AvatarNode(font: avatarPlaceholderFont(size: 16.0))
    private var peerDisposable: Disposable?

    init(context: AccountContext, presentationData: PresentationData, record: NexgramLocalGift) {
        self.context = context
        self.presentationData = presentationData
        self.record = record
        let code = presentationData.strings.baseLanguageCode.lowercased()
        self.russian = code == "ru" || code.hasPrefix("ru-")
        super.init(nibName: nil, bundle: nil)
        self.title = "\(record.gift.title) #\(record.gift.number)"
    }

    required init?(coder: NSCoder) { preconditionFailure() }
    deinit {
        self.peerDisposable?.dispose()
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(self.reduceMotionChanged), name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
        self.view.backgroundColor = self.presentationData.theme.list.blocksBackgroundColor
        self.navigationItem.leftBarButtonItem = UIBarButtonItem(title: self.russian ? "Закрыть" : "Close", style: .done, target: self, action: #selector(self.close))
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: "⋯", style: .plain, target: self, action: #selector(self.moreActions))
        self.view.addSubview(self.scrollView)
        self.scrollView.translatesAutoresizingMaskIntoConstraints = false
        self.stack.axis = .vertical
        self.stack.spacing = 16.0
        self.stack.alignment = .fill
        self.stack.translatesAutoresizingMaskIntoConstraints = false
        self.scrollView.addSubview(self.stack)
        self.stack.addArrangedSubview(self.giftContainer)
        NSLayoutConstraint.activate([
            self.scrollView.topAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.topAnchor),
            self.scrollView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
            self.scrollView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor),
            self.scrollView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
            self.stack.topAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.topAnchor, constant: 20.0),
            self.stack.leadingAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.leadingAnchor, constant: 20.0),
            self.stack.trailingAnchor.constraint(equalTo: self.scrollView.frameLayoutGuide.trailingAnchor, constant: -20.0),
            self.stack.bottomAnchor.constraint(equalTo: self.scrollView.contentLayoutGuide.bottomAnchor, constant: -24.0),
            self.giftContainer.heightAnchor.constraint(equalToConstant: 230.0)
        ])
        let titleLabel = UILabel()
        titleLabel.text = "\(self.record.gift.title) #\(self.record.gift.number)"
        titleLabel.font = .systemFont(ofSize: 22.0, weight: .semibold)
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.textColor = self.presentationData.theme.list.itemPrimaryTextColor
        self.stack.addArrangedSubview(titleLabel)

        let actionRow = UIStackView(arrangedSubviews: [
            self.button(self.russian ? "Носить" : "Wear", action: #selector(self.applyAppearance)),
            self.button(self.russian ? "Передать" : "Transfer", action: #selector(self.cannotTransfer)),
            self.button(self.russian ? "Продать" : "Sell", action: #selector(self.cannotTransfer))
        ])
        actionRow.axis = .horizontal
        actionRow.distribution = .fillEqually
        actionRow.spacing = 8.0
        self.stack.addArrangedSubview(actionRow)

        let table = UIStackView()
        table.axis = .vertical
        table.backgroundColor = self.presentationData.theme.list.itemBlocksBackgroundColor
        table.layer.cornerRadius = 12.0
        table.clipsToBounds = true
        self.stack.addArrangedSubview(table)

        let ownerRow = UIStackView()
        ownerRow.axis = .horizontal
        ownerRow.alignment = .center
        ownerRow.spacing = 10.0
        ownerRow.isLayoutMarginsRelativeArrangement = true
        ownerRow.layoutMargins = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        self.ownerAvatar.isUserInteractionEnabled = false
        self.ownerAvatar.view.translatesAutoresizingMaskIntoConstraints = false
        self.ownerAvatar.view.widthAnchor.constraint(equalToConstant: 40.0).isActive = true
        self.ownerAvatar.view.heightAnchor.constraint(equalToConstant: 40.0).isActive = true
        self.ownerAvatar.updateSize(size: CGSize(width: 40.0, height: 40.0))
        ownerRow.addArrangedSubview(self.ownerAvatar.view)
        self.ownerLabel.numberOfLines = 0
        self.ownerLabel.textColor = self.presentationData.theme.list.itemPrimaryTextColor
        self.ownerLabel.font = .preferredFont(forTextStyle: .body)
        self.ownerLabel.text = self.russian ? "В моей коллекции" : "In my collection"
        ownerRow.addArrangedSubview(self.ownerLabel)
        table.addArrangedSubview(ownerRow)
        self.peerDisposable = (self.context.engine.data.subscribe(TelegramEngine.EngineData.Item.Peer.Peer(id: self.context.account.peerId)) |> deliverOnMainQueue).start(next: { [weak self] peer in
            guard let self, let peer else { return }
            let name = peer.displayTitle(strings: self.presentationData.strings, displayOrder: self.presentationData.nameDisplayOrder)
            self.ownerLabel.text = (self.russian ? "В моей коллекции\n" : "In my collection\n") + name
            self.ownerAvatar.setPeer(context: self.context, theme: self.presentationData.theme, peer: peer, synchronousLoad: true)
        })
        var attributes: [(String, String)] = []
        for attribute in self.record.gift.attributes {
            switch attribute {
            case let .model(name, _, rarity, _): attributes.append((self.russian ? "Модель" : "Model", name + self.rarityText(rarity)))
            case let .pattern(name, _, rarity): attributes.append((self.russian ? "Узор" : "Pattern", name + self.rarityText(rarity)))
            case let .backdrop(name, _, _, _, _, _, rarity): attributes.append((self.russian ? "Фон" : "Backdrop", name + self.rarityText(rarity)))
            case .originalInfo: break
            }
        }
        attributes.sort { left, right in
            let order = [self.russian ? "Модель" : "Model", self.russian ? "Узор" : "Pattern", self.russian ? "Фон" : "Backdrop"]
            return (order.firstIndex(of: left.0) ?? 99) < (order.firstIndex(of: right.0) ?? 99)
        }
        attributes.append((self.russian ? "Выпуск" : "Issued", "\(self.record.gift.availability.issued) / \(self.record.gift.availability.total)"))
        if let amount = self.record.gift.valueAmount, let currency = self.record.gift.valueCurrency {
            attributes.append((self.russian ? "Оценка" : "Estimated value", "~" + formatCurrencyAmount(amount, currency: currency)))
        }
        for (name, value) in attributes { self.addTableRow(table, name: name, value: value) }

        let disclaimer = UILabel()
        disclaimer.text = self.russian ? "Реальный владелец не меняется." : "The real owner is unchanged."
        disclaimer.font = .preferredFont(forTextStyle: .footnote)
        disclaimer.textColor = self.presentationData.theme.list.itemSecondaryTextColor
        disclaimer.numberOfLines = 0
        disclaimer.textAlignment = .center
        self.stack.addArrangedSubview(disclaimer)
    }

    private func addTableRow(_ table: UIStackView, name: String, value: String) {
        let separator = UIView()
        separator.backgroundColor = self.presentationData.theme.list.itemBlocksSeparatorColor
        separator.heightAnchor.constraint(equalToConstant: 1.0 / UIScreen.main.scale).isActive = true
        table.addArrangedSubview(separator)
        let row = UIStackView()
        row.axis = .horizontal
        row.spacing = 12.0
        row.alignment = .top
        row.isLayoutMarginsRelativeArrangement = true
        row.layoutMargins = UIEdgeInsets(top: 10, left: 14, bottom: 10, right: 14)
        let label = UILabel()
        label.text = name
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = self.presentationData.theme.list.itemSecondaryTextColor
        label.widthAnchor.constraint(equalToConstant: 90.0).isActive = true
        label.numberOfLines = 0
        let content = UILabel()
        content.text = value
        content.font = .preferredFont(forTextStyle: .subheadline)
        content.textColor = self.presentationData.theme.list.itemPrimaryTextColor
        content.numberOfLines = 0
        row.addArrangedSubview(label)
        row.addArrangedSubview(content)
        table.addArrangedSubview(row)
    }

    private func rarityText(_ rarity: StarGift.UniqueGift.Attribute.Rarity) -> String {
        switch rarity {
        case let .permille(value): return value == 0 ? " (<0.1%)" : String(format: " (%.1f%%)", Double(value) / 10.0)
        case .rare: return self.russian ? " (редкая)" : " (rare)"
        case .epic: return self.russian ? " (эпическая)" : " (epic)"
        case .legendary: return self.russian ? " (легендарная)" : " (legendary)"
        case .uncommon: return self.russian ? " (необычная)" : " (uncommon)"
        }
    }

    @objc private func cannotTransfer() {
        self.showError(self.russian ? "Передача и продажа недоступны." : "Transfer and sale are unavailable.")
    }

    @objc private func moreActions() {
        let alert = UIAlertController(title: self.title, message: nil, preferredStyle: .actionSheet)
        alert.addAction(UIAlertAction(title: self.record.pinned ? (self.russian ? "Открепить" : "Unpin") : (self.russian ? "Закрепить" : "Pin"), style: .default, handler: { [weak self] _ in self?.togglePin() }))
        alert.addAction(UIAlertAction(title: self.record.visibleInProfile ? (self.russian ? "Скрыть" : "Hide") : (self.russian ? "Показать в профиле" : "Show in profile"), style: .default, handler: { [weak self] _ in
            guard let self else { return }
            let _ = nexgramSetLocalGiftVisible(account: self.context.account, slug: self.record.gift.slug, visible: !self.record.visibleInProfile).start()
            self.dismiss(animated: true)
        }))
        alert.addAction(UIAlertAction(title: self.russian ? "Убрать из моей коллекции" : "Remove from my collection", style: .destructive, handler: { [weak self] _ in self?.removeGift() }))
        alert.addAction(UIAlertAction(title: self.russian ? "Отмена" : "Cancel", style: .cancel))
        alert.popoverPresentationController?.barButtonItem = self.navigationItem.rightBarButtonItem
        self.present(alert, animated: true)
    }

    private func button(_ title: String, action: Selector) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.titleLabel?.font = UIFont.systemFont(ofSize: 16.0, weight: .medium)
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44.0).isActive = true
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    @objc private func reduceMotionChanged() {
        self.view.setNeedsLayout()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let size = self.giftContainer.bounds.size
        let component: AnyComponent<Empty>
        if UIAccessibility.isReduceMotionEnabled {
            component = AnyComponent(nexgramLocalGiftItemComponent(context: self.context, presentationData: self.presentationData, record: self.record, localBadge: self.russian ? "" : "", openLocalDetails: {}))
        } else {
            // The same model, pattern and backdrop renderer as the real gift screen.
            component = AnyComponent(GiftCompositionComponent(context: self.context, theme: self.presentationData.theme, subject: .unique(nil, self.record.gift)))
        }
        let previousView = self.giftView.view
        let _ = self.giftView.update(transition: .immediate, component: component, environment: {}, containerSize: size)
        if previousView !== self.giftView.view { previousView?.removeFromSuperview() }
        if let view = self.giftView.view {
            if view.superview == nil { self.giftContainer.addSubview(view) }
            view.frame = CGRect(origin: .zero, size: size)
        }
    }

    @objc private func close() { self.dismiss(animated: true) }

    @objc private func togglePin() {
        let _ = (nexgramSetLocalGiftPinned(account: self.context.account, slug: self.record.gift.slug, pinned: !self.record.pinned) |> deliverOnMainQueue).startStandalone(next: { [weak self] saved in
            guard let self else { return }
            if saved {
                self.dismiss(animated: true)
            } else {
                self.showError(self.russian ? "Не удалось изменить закрепление. Можно закрепить не более шести подарков." : "Could not change the pin. You can pin up to six gifts.")
            }
        })
    }

    @objc private func removeGift() {
        let accountId = self.context.account.peerId.toInt64()
        if let data = SGSimpleSettings.shared.localGiftStatusData(accountId: accountId),
           let status = try? JSONDecoder().decode(PeerEmojiStatus.self, from: data),
           case let .starGift(_, _, _, slug, _, _, _, _, _) = status.content,
           slug.lowercased() == self.record.gift.slug.lowercased() {
            SGSimpleSettings.shared.setLocalGiftStatusData(nil, accountId: accountId)
        }
        let _ = nexgramRemoveLocalGift(account: self.context.account, slug: self.record.gift.slug).start()
        self.dismiss(animated: true)
    }

    @objc private func applyAppearance() {
        guard SGSimpleSettings.shared.newLocalPremiumUI else {
            self.showError(self.russian ? "Сначала включите оформление Premium в настройках Nexgram." : "First enable Premium appearance in Nexgram settings.")
            return
        }
        var model: TelegramMediaFile?
        var pattern: TelegramMediaFile?
        var colors: (Int32, Int32, Int32, Int32)?
        for attribute in self.record.gift.attributes {
            switch attribute {
            case let .model(_, file, _, _): model = file
            case let .pattern(_, file, _): pattern = file
            case let .backdrop(_, _, inner, outer, patternColor, textColor, _): colors = (inner, outer, patternColor, textColor)
            case .originalInfo: break
            }
        }
        guard let model, let pattern, let colors else {
            self.showError(self.russian ? "Для этого экземпляра недоступны все атрибуты оформления." : "This instance is missing appearance attributes.")
            return
        }
        let gift = self.record.gift
        let status = PeerEmojiStatus(content: .starGift(id: gift.id, fileId: model.fileId.id, title: gift.title, slug: gift.slug, patternFileId: pattern.fileId.id, innerColor: colors.0, outerColor: colors.1, patternColor: colors.2, textColor: colors.3), expirationDate: nil)
        guard let encoded = try? JSONEncoder().encode(status) else {
            self.showError(self.russian ? "Не удалось сохранить оформление." : "Could not save the appearance.")
            return
        }
        SGSimpleSettings.shared.setLocalGiftStatusData(encoded, accountId: self.context.account.peerId.toInt64())
        self.dismiss(animated: true)
    }

    private func showError(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: self.russian ? "Закрыть" : "Close", style: .cancel))
        self.present(alert, animated: true)
    }
}
