import Foundation
import UIKit
import AccountContext
import SGSimpleSettings
import SwiftSignalKit
import TelegramCore

// A local viewing collection; no server ownership, gift transfer or profile updates.
final class NexgramCollectionController: UITableViewController {
    private let context: AccountContext
    private let russian: Bool
    private var gifts: [NexgramLocalGift] = []
    private var giftDisposable: Disposable?
    private let fetchDisposable = MetaDisposable()
    private var accountId: Int64 { self.context.account.peerId.toInt64() }

    init(context: AccountContext) {
        self.context = context
        self.russian = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        super.init(style: .grouped)
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    deinit { self.giftDisposable?.dispose(); self.fetchDisposable.dispose() }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = self.russian ? "Коллекция" : "Collection"
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: self.russian ? "Закрыть" : "Close", style: .done, target: self, action: #selector(self.close))
        self.giftDisposable = (nexgramLocalGifts(account: self.context.account) |> deliverOnMainQueue).start(next: { [weak self] gifts in
            self?.gifts = gifts
            self?.tableView.reloadData()
        })
    }
    @objc private func close() { self.dismiss(animated: true) }
    override func numberOfSections(in tableView: UITableView) -> Int { return 3 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if section == 0 { return 4 }
        if section == 1 { return self.gifts.count }
        return SGSimpleSettings.shared.nexgramLocalUsernames(accountId: self.accountId).count
    }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: return self.russian ? "КОЛЛЕКЦИЯ" : "COLLECTION"
        case 1: return self.russian ? "Подарки" : "Gifts"
        default: return self.russian ? "Имена" : "Usernames"
        }
    }
    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        return section == 0 ? (self.russian ? "Предпросмотр не подтверждает владение и не меняет публичный профиль." : "Preview does not indicate ownership or change your public profile.") : nil
    }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        if indexPath.section == 0 {
            switch indexPath.row {
            case 0:
                cell.textLabel?.text = self.russian ? "Показывать кнопку добавления в профиле" : "Show add button in profile"
                cell.textLabel?.font = .systemFont(ofSize: 15.0)
                cell.textLabel?.numberOfLines = 2
                let toggle = UISwitch()
                toggle.isOn = SGSimpleSettings.shared.nexgramShowProfileAdd(accountId: self.accountId)
                toggle.addTarget(self, action: #selector(self.toggleProfileAdd(_:)), for: .valueChanged)
                cell.accessoryView = toggle
                cell.selectionStyle = .none
            case 1: cell.textLabel?.text = self.russian ? "Добавить подарок по ссылке" : "Add gift by link"
            case 2: cell.textLabel?.text = self.russian ? "Каталог подарков" : "Gift catalogue"
            default: cell.textLabel?.text = self.russian ? "Добавить @имя" : "Add @username"
            }
        } else if indexPath.section == 1 {
            let record = self.gifts[indexPath.row]
            cell.textLabel?.text = "\(record.gift.title) #\(record.gift.number)"
            let visibility = record.visibleInProfile ? (self.russian ? "В профиле" : "In profile") : (self.russian ? "Скрыт" : "Hidden")
            cell.detailTextLabel?.text = (record.pinned ? "📌 " : "") + visibility
            cell.accessoryType = .disclosureIndicator
        } else {
            let names = SGSimpleSettings.shared.nexgramLocalUsernames(accountId: self.accountId)
            cell.textLabel?.text = "@" + names[indexPath.row]
            cell.detailTextLabel?.text = self.russian ? "" : ""
        }
        return cell
    }
    @objc private func toggleProfileAdd(_ sender: UISwitch) {
        SGSimpleSettings.shared.setNexgramShowProfileAdd(sender.isOn, accountId: self.accountId)
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 0 {
            switch indexPath.row {
            case 1: self.addGift()
            case 2: self.navigationController?.pushViewController(NexgramGiftCatalogController(context: self.context), animated: true)
            case 3: self.addUsername()
            default: break
            }
        } else if indexPath.section == 1 {
            self.manageGift(self.gifts[indexPath.row])
        } else {
            let name = SGSimpleSettings.shared.nexgramLocalUsernames(accountId: self.accountId)[indexPath.row]
            let sheet = UIAlertController(title: "@" + name, message: self.russian ? "Имя не является публичным адресом." : "Not a public address.", preferredStyle: .actionSheet)
            sheet.addAction(UIAlertAction(title: self.russian ? "Удалить" : "Remove", style: .destructive, handler: { [weak self] _ in
                guard let self else { return }
                SGSimpleSettings.shared.removeNexgramLocalUsername(name, accountId: self.accountId)
                self.tableView.reloadData()
            }))
            sheet.addAction(UIAlertAction(title: self.russian ? "Отмена" : "Cancel", style: .cancel))
            if let popover = sheet.popoverPresentationController { popover.sourceView = tableView.cellForRow(at: indexPath); popover.sourceRect = tableView.cellForRow(at: indexPath)?.bounds ?? .zero }
            self.present(sheet, animated: true)
        }
    }
    private func addUsername() {
        let alert = UIAlertController(title: self.russian ? "Добавить @имя" : "Add @username", message: self.russian ? "Имя не станет вашим публичным адресом." : "This will not make the username yours.", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "@username"; $0.autocapitalizationType = .none; $0.autocorrectionType = .no }
        alert.addAction(UIAlertAction(title: self.russian ? "Отмена" : "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: self.russian ? "Добавить" : "Add", style: .default, handler: { [weak self, weak alert] _ in
            guard let self else { return }
            let value = alert?.textFields?.first?.text ?? ""
            if SGSimpleSettings.shared.addNexgramLocalUsername(value, accountId: self.accountId) {
                self.tableView.reloadData()
            } else { self.message(self.russian ? "Неверное имя или достигнут лимит." : "Invalid username or limit reached.") }
        }))
        self.present(alert, animated: true)
    }
    private enum GiftLookup {
        case gift(StarGift.UniqueGift)
        case invalid
        case unavailable
        case burned
    }

    private func addGift() {
        let alert = UIAlertController(title: self.russian ? "Подарок по ссылке" : "Gift by link", message: self.russian ? "Вставьте ссылку на подарок. Это не переносит владение." : "Paste a gift link. This does not transfer ownership.", preferredStyle: .alert)
        alert.addTextField { $0.placeholder = "https://t.me/nft/PlushPepe-1"; $0.autocapitalizationType = .none; $0.autocorrectionType = .no; $0.keyboardType = .URL }
        alert.addAction(UIAlertAction(title: self.russian ? "Отмена" : "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: self.russian ? "Найти" : "Find", style: .default, handler: { [weak self, weak alert] _ in
            guard let self else { return }
            guard let slug = nexgramLocalGiftSlug(from: alert?.textFields?.first?.text ?? "") else {
                self.message(self.russian ? "Неверная ссылка на подарок." : "Invalid gift link.")
                return
            }
            let spinner = UIActivityIndicatorView(style: .medium)
            spinner.startAnimating()
            self.navigationItem.titleView = spinner
            let lookup = self.context.engine.payments.getUniqueStarGift(slug: slug)
            |> map { gift -> GiftLookup in .gift(gift) }
            |> `catch` { error -> Signal<GiftLookup, NoError> in
                switch error {
                case .invalidSlug: return .single(.invalid)
                case .alreadyBurned: return .single(.burned)
                case .generic: return .single(.unavailable)
                }
            }
            |> timeout(20.0, queue: Queue.mainQueue(), alternate: .single(.unavailable))
            |> deliverOnMainQueue
            self.fetchDisposable.set(lookup.start(next: { [weak self] result in
                guard let self else { return }
                self.navigationItem.titleView = nil
                switch result {
                case let .gift(gift):
                    guard gift.slug.lowercased() == slug.lowercased() else {
                        self.message(self.russian ? "Ответ не совпадает с запрошенным подарком." : "The response does not match the requested gift.")
                        return
                    }
                    let preview = UIAlertController(title: "\(gift.title) #\(gift.number)", message: self.russian ? "Локальный предпросмотр. Владение не изменится." : "Local preview. Ownership will not change.", preferredStyle: .alert)
                    preview.addAction(UIAlertAction(title: self.russian ? "Отмена" : "Cancel", style: .cancel))
                    preview.addAction(UIAlertAction(title: self.russian ? "Добавить" : "Add", style: .default, handler: { [weak self] _ in
                        guard let self else { return }
                        self.fetchDisposable.set((nexgramSaveLocalGift(account: self.context.account, requestedSlug: slug, gift: gift) |> deliverOnMainQueue).start(next: { [weak self] result in
                            guard let self else { return }
                            switch result {
                            case .saved: self.message(self.russian ? "Подарок добавлен." : "Gift added.")
                            case .savedWithoutOfflineMedia: self.message(self.russian ? "Подарок добавлен, но медиа ещё не сохранено офлайн." : "Gift added, but media was not saved offline.")
                            case .collectionFull: self.message(self.russian ? "Достигнут лимит коллекции." : "Collection limit reached.")
                            case .encodingFailed: self.message(self.russian ? "Не удалось сохранить подарок на устройстве." : "Could not save the gift on this device.")
                            default: self.message(self.russian ? "Не удалось добавить подарок." : "Could not add the gift.")
                            }
                        }))
                    }))
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                        self?.present(preview, animated: true)
                    }
                case .invalid: self.message(self.russian ? "Подарок по этой ссылке не найден." : "No gift was found for this link.")
                case .burned: self.message(self.russian ? "Этот подарок уничтожен." : "This gift was burned.")
                case .unavailable: self.message(self.russian ? "Не удалось получить подарок. Проверьте подключение к сети и повторите попытку." : "Could not retrieve the gift. Check your network connection and try again.")
                }
            }))
        }))
        self.present(alert, animated: true)
    }
    private func manageGift(_ record: NexgramLocalGift) {
        let alert = UIAlertController(title: "\(record.gift.title) #\(record.gift.number)", message: self.russian ? "Настройки экземпляра" : "Item settings", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: record.pinned ? (self.russian ? "Открепить" : "Unpin") : (self.russian ? "Закрепить" : "Pin"), style: .default, handler: { [weak self] _ in
            guard let self else { return }
            let _ = (nexgramSetLocalGiftPinned(account: self.context.account, slug: record.gift.slug, pinned: !record.pinned) |> deliverOnMainQueue).startStandalone(next: { [weak self] saved in
                guard let self, !saved else { return }
                self.message(self.russian ? "Не удалось изменить закрепление. Можно закрепить не более шести подарков." : "Could not change the pin. You can pin up to six gifts.")
            })
        }))
        alert.addAction(UIAlertAction(title: record.visibleInProfile ? (self.russian ? "Скрыть из профиля" : "Hide from profile") : (self.russian ? "Показать в профиле" : "Show in profile"), style: .default, handler: { [weak self] _ in
            guard let self else { return }
            let _ = nexgramSetLocalGiftVisible(account: self.context.account, slug: record.gift.slug, visible: !record.visibleInProfile).start()
        }))
        alert.addAction(UIAlertAction(title: self.russian ? "Отмена" : "Cancel", style: .cancel))
        self.present(alert, animated: true)
    }
    private func message(_ text: String) {
        let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.present(alert, animated: true)
        }
    }
}
