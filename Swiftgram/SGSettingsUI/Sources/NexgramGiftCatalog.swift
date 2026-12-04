import UIKit
import AccountContext
import TelegramCore
import SwiftSignalKit

// Cached Telegram gift types and locally known exact instances only.
// Missing cache data is not fetched and local previews do not establish ownership.
final class NexgramGiftCatalogController: UITableViewController, UISearchResultsUpdating {
    private let context: AccountContext
    private let russian: Bool
    private let searchController = UISearchController(searchResultsController: nil)
    private var gifts: [StarGift.Gift] = []
    private var visible: [StarGift.Gift] = []
    private var dataDisposable: Disposable?

    init(context: AccountContext) {
        self.context = context
        let code = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode.lowercased()
        self.russian = code == "ru" || code.hasPrefix("ru-")
        super.init(style: .grouped)
    }

    required init?(coder: NSCoder) {
        preconditionFailure()
    }

    deinit {
        self.dataDisposable?.dispose()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.title = self.russian ? "Каталог подарков" : "Gift catalogue"
        self.navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(self.closePressed))
        self.searchController.searchResultsUpdater = self
        self.searchController.obscuresBackgroundDuringPresentation = false
        self.searchController.searchBar.placeholder = self.russian ? "Название подарка" : "Gift name"
        self.navigationItem.searchController = self.searchController
        self.navigationItem.hidesSearchBarWhenScrolling = false
        self.definesPresentationContext = true
        self.tableView.keyboardDismissMode = .onDrag
        self.dataDisposable = (self.context.engine.payments.cachedStarGifts()
        |> deliverOnMainQueue).start(next: { [weak self] values in
            guard let self else { return }
            self.gifts = (values ?? []).compactMap { value in
                if case let .generic(gift) = value { return gift }
                return nil
            }
            self.updateResults()
        })
    }

    @objc private func closePressed() {
        self.dismiss(animated: true)
    }

    func updateSearchResults(for searchController: UISearchController) {
        self.updateResults()
    }

    private func giftTitle(_ gift: StarGift.Gift) -> String {
        if let title = gift.title, !title.isEmpty { return title }
        return (self.russian ? "Подарок" : "Gift") + " \(gift.id)"
    }

    private func updateResults() {
        let query = (self.searchController.searchBar.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.visible = query.isEmpty ? self.gifts : self.gifts.filter { self.giftTitle($0).localizedCaseInsensitiveContains(query) }
        self.tableView.reloadData()
    }

    override func numberOfSections(in tableView: UITableView) -> Int { return 1 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { return self.visible.count }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return self.russian ? "Выберите тип подарка" : "Choose a gift type"
    }
    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        return self.russian ? "Типы из локального кэша Telegram. Доступны только экземпляры, уже сохранённые на устройстве." : "Types from Telegram's local cache. Only instances already stored on this device are available."
    }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "type") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "type")
        let gift = self.visible[indexPath.row]
        cell.textLabel?.text = self.giftTitle(gift)
        let upgrade = gift.upgradeStars.map { " · " + (self.russian ? "улучшение " : "upgrade ") + "\($0) ⭐" } ?? ""
        cell.detailTextLabel?.text = "\(gift.price) ⭐" + upgrade
        cell.accessoryType = .disclosureIndicator
        return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let gift = self.visible[indexPath.row]
        let controller = NexgramGiftInstancesController(context: self.context, gift: gift, title: self.giftTitle(gift), russian: self.russian)
        self.navigationController?.pushViewController(controller, animated: true)
    }
}

private final class NexgramGiftInstancesController: UITableViewController, UISearchResultsUpdating {
    private let context: AccountContext
    private let russian: Bool
    private let giftId: Int64
    private let searchController = UISearchController(searchResultsController: nil)
    private let fetchDisposable = MetaDisposable()
    private var dataDisposable: Disposable?
    private var gifts: [StarGift.UniqueGift] = []
    private var visible: [StarGift.UniqueGift] = []
    private var isFetching = false

    init(context: AccountContext, gift: StarGift.Gift, title: String, russian: Bool) {
        self.context = context
        self.russian = russian
        self.giftId = gift.id
        super.init(style: .grouped)
        self.title = title
    }

    required init?(coder: NSCoder) { preconditionFailure() }

    deinit {
        self.dataDisposable?.dispose()
        self.fetchDisposable.dispose()
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        self.searchController.searchResultsUpdater = self
        self.searchController.obscuresBackgroundDuringPresentation = false
        self.searchController.searchBar.placeholder = self.russian ? "Номер или название" : "Number or name"
        self.navigationItem.searchController = self.searchController
        self.navigationItem.hidesSearchBarWhenScrolling = false
        self.definesPresentationContext = true
        self.tableView.keyboardDismissMode = .onDrag
        self.dataDisposable = (nexgramLocallyKnownUniqueGifts(account: self.context.account)
        |> deliverOnMainQueue).start(next: { [weak self] gifts in
            guard let self else { return }
            self.gifts = gifts.filter { $0.giftId == self.giftId }.sorted { $0.number < $1.number }
            self.updateResults()
        })
    }

    func updateSearchResults(for searchController: UISearchController) { self.updateResults() }

    private func updateResults() {
        let query = (self.searchController.searchBar.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        self.visible = query.isEmpty ? self.gifts : self.gifts.filter {
            $0.title.localizedCaseInsensitiveContains(query) || String($0.number).contains(query) || $0.slug.localizedCaseInsensitiveContains(query)
        }
        self.tableView.reloadData()
    }

    override func numberOfSections(in tableView: UITableView) -> Int { return 1 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.visible.count
    }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard section == 0 else { return nil }
        return self.russian ? "Экземпляры на устройстве" : "Instances on this device"
    }
    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        guard section == 0 else { return nil }
        return self.russian ? "Показаны только известные локально экземпляры. Отсутствующие данные не загружаются." : "Only locally known instances are shown. Missing data is not fetched."
    }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "instance") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "instance")
        let gift = self.visible[indexPath.row]
        cell.textLabel?.text = "\(gift.title) #\(gift.number)"
        cell.detailTextLabel?.text = gift.slug
        cell.accessoryType = .disclosureIndicator
        return cell
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard !self.isFetching else { return }
        let gift = self.visible[indexPath.row]
        let alert = UIAlertController(title: "\(gift.title) #\(gift.number)", message: self.russian ? "Добавить для просмотра? Владение не подтверждается, покупка не выполняется." : "Add for viewing? This does not indicate ownership and makes no purchase.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: self.russian ? "Отмена" : "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: self.russian ? "Добавить" : "Add", style: .default, handler: { [weak self] _ in
            guard let self else { return }
            self.isFetching = true
            self.fetchDisposable.set((nexgramSaveLocalGift(account: self.context.account, requestedSlug: gift.slug, gift: gift)
            |> deliverOnMainQueue).start(next: { [weak self] result in
                guard let self else { return }
                self.isFetching = false
                let message: String
                switch result {
                case .saved:
                    message = self.russian ? "Добавлено в коллекцию." : "Added to the collection."
                case .collectionFull:
                    message = self.russian ? "Достигнут лимит в 256 подарков." : "The 256-gift limit has been reached."
                case .invalidOrMismatchedSlug:
                    message = self.russian ? "Ответ не соответствует выбранному экземпляру." : "The response does not match the selected instance."
                case .fetchFailed:
                    message = self.russian ? "Не удалось загрузить выбранный экземпляр." : "Could not load the selected instance."
                case .encodingFailed:
                    message = self.russian ? "Не удалось сохранить запись." : "Could not save the record."
                }
                let resultAlert = UIAlertController(title: self.russian ? "Подарки" : "Gifts", message: message, preferredStyle: .alert)
                resultAlert.addAction(UIAlertAction(title: "OK", style: .default))
                self.present(resultAlert, animated: true)
            }))
        }))
        self.present(alert, animated: true)
    }
}
