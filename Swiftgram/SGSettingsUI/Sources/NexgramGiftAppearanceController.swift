import Foundation
import UIKit
import AccountContext
import ComponentFlow
import GiftItemComponent
import TelegramCore
import SwiftSignalKit

// Rules affect only how an incoming gift message is drawn in this account.
final class NexgramGiftAppearanceController: UITableViewController {
    private let context: AccountContext
    private let ru: Bool
    private var rules: [NexgramGiftAppearanceRule] = []
    private var load = MetaDisposable()
    private var change = MetaDisposable()
    private var observer: NSObjectProtocol?
    init(context: AccountContext) {
        self.context = context
        self.ru = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        super.init(style: .grouped)
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    deinit { self.load.dispose(); self.change.dispose(); if let observer = self.observer { NotificationCenter.default.removeObserver(observer) } }
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = self.ru ? "Оформление подарков" : "Gift appearance"
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: self.ru ? "Закрыть" : "Close", style: .done, target: self, action: #selector(self.close))
        self.observer = NotificationCenter.default.addObserver(forName: nexgramGiftAppearanceChangedNotification, object: nil, queue: .main) { [weak self] note in
            guard let self, (note.object as? NSNumber)?.int64Value == self.context.account.peerId.toInt64() else { return }
            self.reloadRules()
        }
        self.reloadRules()
    }
    @objc private func close() { self.dismiss(animated: true) }
    private func reloadRules() {
        self.load.set((nexgramGiftAppearanceRules(account: self.context.account) |> deliverOnMainQueue).start(next: { [weak self] result in
            guard let self else { return }
            guard let result else { self.showError(self.ru ? "Не удалось прочитать правила." : "Could not read rules."); return }
            self.rules = result
            self.tableView.reloadData()
        }))
    }
    private func showError(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        self.present(alert, animated: true)
    }
    override func numberOfSections(in tableView: UITableView) -> Int { 2 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? 1 : self.rules.count }
    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        section == 0 ? (self.ru ? "Только на этом устройстве. Отправитель и Telegram видят оригинал." : "Only on this device. The sender and Telegram see the original.") : nil
    }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        if indexPath.section == 0 {
            cell.textLabel?.text = self.ru ? "Добавить правило" : "Add rule"
            cell.accessoryType = .disclosureIndicator
        } else {
            let rule = self.rules[indexPath.row]
            cell.textLabel?.text = "ID \(rule.sourceGiftId) → \(rule.appearance.title) #\(rule.appearance.number)"
            cell.detailTextLabel?.text = rule.enabled ? (self.ru ? "Включено · нажмите, чтобы изменить" : "On · tap to edit") : (self.ru ? "Выключено · нажмите, чтобы изменить" : "Off · tap to edit")
            let toggle = UISwitch()
            toggle.isOn = rule.enabled
            toggle.tag = indexPath.row
            toggle.addTarget(self, action: #selector(self.toggle(_:)), for: .valueChanged)
            cell.accessoryView = toggle
        }
        return cell
    }
    @objc private func toggle(_ sender: UISwitch) {
        guard self.rules.indices.contains(sender.tag) else { return }
        let old = self.rules[sender.tag]
        let rule = NexgramGiftAppearanceRule(sourceGiftId: old.sourceGiftId, appearance: old.appearance, enabled: sender.isOn)
        self.change.set((nexgramSetGiftAppearanceRule(account: self.context.account, rule: rule) |> deliverOnMainQueue).start(next: { [weak self] ok in
            guard let self else { return }
            if !ok { self.reloadRules(); self.showError(self.ru ? "Не удалось сохранить правило." : "Could not save rule.") }
        }))
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let existing = indexPath.section == 1 ? self.rules[indexPath.row] : nil
        self.navigationController?.pushViewController(NexgramGiftAppearanceEditor(context: self.context, rule: existing), animated: true)
    }
    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool { indexPath.section == 1 }
    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        guard editingStyle == .delete, self.rules.indices.contains(indexPath.row) else { return }
        let id = self.rules[indexPath.row].sourceGiftId
        self.change.set((nexgramRemoveGiftAppearanceRule(account: self.context.account, sourceGiftId: id) |> deliverOnMainQueue).start(next: { [weak self] ok in
            guard let self else { return }
            if !ok { self.showError(self.ru ? "Не удалось удалить правило." : "Could not delete rule.") }
        }))
    }
}

private final class NexgramGiftAppearanceEditor: UITableViewController {
    private let context: AccountContext
    private let ru: Bool
    private let original: NexgramGiftAppearanceRule?
    private var source: StarGift.Gift?
    private var appearance: StarGift.UniqueGift?
    private var catalog: [StarGift.Gift] = []
    private var collection: [NexgramLocalGift] = []
    private var catalogDisposable: Disposable?
    private var updateDisposable: Disposable?
    private var collectionDisposable: Disposable?
    private let request = MetaDisposable()
    init(context: AccountContext, rule: NexgramGiftAppearanceRule?) {
        self.context = context; self.original = rule; self.appearance = rule?.appearance
        self.ru = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        super.init(style: .grouped)
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    deinit { self.catalogDisposable?.dispose(); self.updateDisposable?.dispose(); self.collectionDisposable?.dispose(); self.request.dispose() }
    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = self.ru ? "Правило" : "Rule"
        self.catalogDisposable = (self.context.engine.payments.cachedStarGifts() |> deliverOnMainQueue).start(next: { [weak self] values in
            guard let self else { return }
            self.catalog = (values ?? []).compactMap { if case let .generic(gift) = $0 { return gift }; return nil }
            if self.source == nil, let id = self.original?.sourceGiftId { self.source = self.catalog.first(where: { $0.id == id }) }
            self.tableView.reloadData()
        })
        self.updateDisposable = self.context.engine.payments.keepStarGiftsUpdated().start()
        self.collectionDisposable = (nexgramLocalGifts(account: self.context.account) |> deliverOnMainQueue).start(next: { [weak self] values in self?.collection = values })
    }
    override func numberOfSections(in tableView: UITableView) -> Int { 2 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? 2 : 1 }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        if indexPath.section == 0 {
            if indexPath.row == 0 {
                cell.textLabel?.text = self.ru ? "Что мне дарят" : "What I receive"
                cell.detailTextLabel?.text = self.source.map { $0.title ?? "Gift \($0.id)" } ?? (self.ru ? "Выбрать в каталоге" : "Choose from catalogue")
            } else {
                cell.textLabel?.text = self.ru ? "Что я вижу" : "What I see"
                cell.detailTextLabel?.text = self.appearance.map { "\($0.title) #\($0.number)" } ?? (self.ru ? "Выбрать или вставить ссылку" : "Choose or paste a link")
            }
            cell.accessoryType = .disclosureIndicator
        } else {
            cell.textLabel?.text = self.ru ? "Предпросмотр и сохранение" : "Preview and save"
            cell.textLabel?.textColor = self.source != nil && self.appearance != nil ? self.view.tintColor : .gray
        }
        return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 1 {
            guard let source = self.source, let appearance = self.appearance else { self.message(self.ru ? "Выберите оба подарка." : "Choose both gifts."); return }
            let preview = NexgramGiftAppearancePreview(context: self.context, source: source, appearance: appearance) { [weak self] in self?.save(source: source, appearance: appearance) }
            self.navigationController?.pushViewController(preview, animated: true)
        } else if indexPath.row == 0 {
            guard !self.catalog.isEmpty else { self.message(self.ru ? "Каталог загружается. Попробуйте ещё раз." : "The catalogue is loading. Please try again."); return }
            let picker = NexgramGiftSourcePicker(context: self.context, gifts: self.catalog) { [weak self] gift in
                self?.source = gift; self?.tableView.reloadData()
            }
            self.navigationController?.pushViewController(picker, animated: true)
        } else {
            let collection = self.collection
            let choices = [self.ru ? "Вставить ссылку" : "Paste a link"] + collection.map { "\($0.gift.title) #\($0.gift.number)" }
            let picker = NexgramGiftAppearancePicker(title: self.ru ? "Что я вижу" : "What I see", titles: choices) { [weak self] index in
                guard let self else { return }
                if index == 0 { self.enterLink() } else if collection.indices.contains(index - 1) { self.appearance = collection[index - 1].gift; self.tableView.reloadData() }
            }
            self.navigationController?.pushViewController(picker, animated: true)
        }
    }
    private func enterLink() {
        let alert = UIAlertController(title: self.ru ? "Ссылка на подарок" : "Gift link", message: nil, preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "https://t.me/nft/PlushPepe-1"; $0.autocapitalizationType = .none; $0.autocorrectionType = .no }
        alert.addAction(UIAlertAction(title: self.ru ? "Отмена" : "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: self.ru ? "Найти" : "Find", style: .default, handler: { [weak self, weak alert] _ in
            guard let self, let slug = nexgramLocalGiftSlug(from: alert?.textFields?.first?.text ?? "") else { self?.message(self?.ru == true ? "Неверная ссылка." : "Invalid link."); return }
            let lookup = self.context.engine.payments.getUniqueStarGift(slug: slug)
                |> map { Optional($0) }
                |> `catch` { _ -> Signal<StarGift.UniqueGift?, NoError> in .single(nil) }
                |> timeout(20.0, queue: Queue.mainQueue(), alternate: .single(nil))
                |> deliverOnMainQueue
            self.request.set(lookup.start(next: { [weak self] gift in
                guard let self else { return }
                guard let gift, gift.slug.lowercased() == slug.lowercased() else { self.message(self.ru ? "Подарок не найден." : "Gift not found."); return }
                self.appearance = gift; self.tableView.reloadData()
            }))
        }))
        self.present(alert, animated: true)
    }
    private func save(source: StarGift.Gift, appearance: StarGift.UniqueGift) {
        let rule = NexgramGiftAppearanceRule(sourceGiftId: source.id, appearance: appearance, enabled: self.original?.enabled ?? true)
        let save: Signal<Bool, NoError>
        if let original = self.original {
            save = nexgramReplaceGiftAppearanceRule(account: self.context.account, previousSourceGiftId: original.sourceGiftId, rule: rule)
        } else {
            save = nexgramSetGiftAppearanceRule(account: self.context.account, rule: rule)
        }
        self.request.set((save |> deliverOnMainQueue).start(next: { [weak self] ok in
            guard let self else { return }
            if ok { self.navigationController?.popToRootViewController(animated: true) }
            else {
                self.navigationController?.popViewController(animated: false)
                self.message(self.ru ? "Не удалось сохранить правило. Возможно, правило для этого подарка уже существует." : "Could not save the rule. A rule for this gift may already exist.")
            }
        }))
    }
    private func message(_ text: String) {
        let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        self.present(alert, animated: true)
    }
}

private final class NexgramGiftSourcePicker: UITableViewController {
    private let context: AccountContext
    private let gifts: [StarGift.Gift]
    private let selected: (StarGift.Gift) -> Void
    private let ru: Bool
    init(context: AccountContext, gifts: [StarGift.Gift], selected: @escaping (StarGift.Gift) -> Void) {
        self.context = context; self.gifts = gifts; self.selected = selected
        self.ru = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        super.init(style: .plain)
        self.title = self.ru ? "Что мне дарят" : "What I receive"
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { self.gifts.count }
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 100 }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = (tableView.dequeueReusableCell(withIdentifier: "gift") as? NexgramGiftSourceCell) ?? NexgramGiftSourceCell(style: .default, reuseIdentifier: "gift")
        cell.configure(context: self.context, gift: self.gifts[indexPath.row], ru: self.ru)
        return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let gift = self.gifts[indexPath.row]
        self.navigationController?.popViewController(animated: true)
        self.selected(gift)
    }
}

private final class NexgramGiftSourceCell: UITableViewCell {
    private let thumbnail = ComponentView<Empty>()
    private let artwork = UIView()
    private let descriptionLabel = UILabel()
    private var context: AccountContext?
    private var gift: StarGift.Gift?
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        self.artwork.isUserInteractionEnabled = false
        self.contentView.addSubview(self.artwork); self.contentView.addSubview(self.descriptionLabel)
        self.descriptionLabel.numberOfLines = 2
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    func configure(context: AccountContext, gift: StarGift.Gift, ru: Bool) {
        self.context = context; self.gift = gift
        self.descriptionLabel.text = (gift.title ?? (ru ? "Подарок" : "Gift")) + "\nID \(gift.id)"
        self.setNeedsLayout()
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        self.artwork.frame = CGRect(x: 8, y: 5, width: 88, height: 90)
        self.descriptionLabel.frame = CGRect(x: 108, y: 5, width: max(0, self.contentView.bounds.width - 120), height: 90)
        guard let context = self.context, let gift = self.gift else { return }
        let data = context.sharedContext.currentPresentationData.with { $0 }
        let _ = self.thumbnail.update(transition: .immediate, component: AnyComponent(GiftItemComponent(context: context, style: .glass, theme: data.theme, strings: data.strings, subject: .starGift(gift: gift, price: ""), mode: .preview)), environment: {}, containerSize: self.artwork.bounds.size)
        if let view = self.thumbnail.view { if view.superview !== self.artwork { self.artwork.addSubview(view) }; view.frame = self.artwork.bounds }
    }
}

private final class NexgramGiftAppearancePicker: UITableViewController {
    private let titles: [String]
    private let selected: (Int) -> Void
    init(title: String, titles: [String], selected: @escaping (Int) -> Void) {
        self.titles = titles; self.selected = selected
        super.init(style: .grouped); self.title = title
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { self.titles.count }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil); cell.textLabel?.text = self.titles[indexPath.row]; return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        self.navigationController?.popViewController(animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { self.selected(indexPath.row) }
    }
}

private final class NexgramGiftAppearancePreview: UIViewController {
    private let context: AccountContext
    private let source: StarGift.Gift
    private let appearance: StarGift.UniqueGift
    private let save: () -> Void
    private let sourceView = ComponentView<Empty>()
    private let appearanceView = ComponentView<Empty>()
    private let sourceContainer = UIView()
    private let appearanceContainer = UIView()
    private let sourceLabel = UILabel()
    private let appearanceLabel = UILabel()
    private let arrowLabel = UILabel()
    init(context: AccountContext, source: StarGift.Gift, appearance: StarGift.UniqueGift, save: @escaping () -> Void) {
        self.context = context; self.source = source; self.appearance = appearance; self.save = save
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    override func viewDidLoad() {
        super.viewDidLoad()
        let data = self.context.sharedContext.currentPresentationData.with { $0 }
        let ru = data.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        self.title = ru ? "Предпросмотр" : "Preview"
        self.view.backgroundColor = data.theme.list.blocksBackgroundColor
        self.view.addSubview(self.sourceContainer); self.view.addSubview(self.appearanceContainer)
        self.sourceLabel.text = self.source.title ?? (ru ? "Подарок" : "Gift")
        self.appearanceLabel.text = "\(self.appearance.title) #\(self.appearance.number)"
        self.arrowLabel.text = "→"
        for label in [self.sourceLabel, self.appearanceLabel, self.arrowLabel] {
            label.textAlignment = .center; label.numberOfLines = 2
            label.textColor = data.theme.list.itemPrimaryTextColor
            self.view.addSubview(label)
        }
        let button = UIBarButtonItem(title: ru ? "Сохранить" : "Save", style: .done, target: self, action: #selector(self.savePressed))
        self.navigationItem.rightBarButtonItem = button
    }
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let width = min(200.0, (self.view.bounds.width - 48.0) / 2.0)
        let y = self.view.safeAreaInsets.top + 30.0
        self.sourceContainer.frame = CGRect(x: 16.0, y: y, width: width, height: width * 1.35)
        self.appearanceContainer.frame = CGRect(x: self.view.bounds.width - 16.0 - width, y: y, width: width, height: width * 1.35)
        self.sourceLabel.frame = CGRect(x: self.sourceContainer.frame.minX, y: self.sourceContainer.frame.maxY + 8, width: width, height: 50)
        self.appearanceLabel.frame = CGRect(x: self.appearanceContainer.frame.minX, y: self.appearanceContainer.frame.maxY + 8, width: width, height: 50)
        self.arrowLabel.frame = CGRect(x: (self.view.bounds.width - 28.0) / 2.0, y: y + width / 2.0, width: 28.0, height: 32.0)
        let data = self.context.sharedContext.currentPresentationData.with { $0 }
        let _ = self.sourceView.update(transition: .immediate, component: AnyComponent(GiftItemComponent(context: self.context, style: .glass, theme: data.theme, strings: data.strings, subject: .starGift(gift: self.source, price: ""), mode: .preview)), environment: {}, containerSize: self.sourceContainer.bounds.size)
        let _ = self.appearanceView.update(transition: .immediate, component: AnyComponent(GiftItemComponent(context: self.context, style: .glass, theme: data.theme, strings: data.strings, subject: .uniqueGift(gift: self.appearance, price: nil), mode: .preview)), environment: {}, containerSize: self.appearanceContainer.bounds.size)
        if let v = self.sourceView.view { if v.superview !== self.sourceContainer { self.sourceContainer.addSubview(v) }; v.frame = self.sourceContainer.bounds }
        if let v = self.appearanceView.view { if v.superview !== self.appearanceContainer { self.appearanceContainer.addSubview(v) }; v.frame = self.appearanceContainer.bounds }
    }
    @objc private func savePressed() { self.save() }
}
