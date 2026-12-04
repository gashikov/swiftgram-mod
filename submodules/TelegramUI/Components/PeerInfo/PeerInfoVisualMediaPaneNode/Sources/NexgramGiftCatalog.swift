import UIKit
import AccountContext
import TelegramCore
import SwiftSignalKit

// Read-only catalogue. Telegram's resale catalogue is only a subset of all
// collectible instances. Selecting a row saves the exact slug locally; no
// buy, gift, transfer, or server-profile API is called by this controller.
final class NexgramGiftCatalogController: UITableViewController, UISearchResultsUpdating {
    private let context: AccountContext
    private let russian: Bool
    private let searchController = UISearchController(searchResultsController: nil)
    private var gifts: [StarGift.Gift] = []
    private var visible: [StarGift.Gift] = []
    private var dataDisposable: Disposable?
    private var refreshDisposable: Disposable?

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
        self.refreshDisposable?.dispose()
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
        self.refreshDisposable = self.context.engine.payments.keepStarGiftsUpdated().start()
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
        return self.russian ? "Показаны типы из каталога Telegram. Дальше доступны только публичные экземпляры из списка перепродажи; покупка не выполняется." : "Types come from Telegram's catalogue. The next screen contains only public resale listings; no purchase is made."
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
    private let resaleContext: ResaleGiftsContext
    private let searchController = UISearchController(searchResultsController: nil)
    private let fetchDisposable = MetaDisposable()
    private var dataDisposable: Disposable?
    private var gifts: [StarGift.UniqueGift] = []
    private var visible: [StarGift.UniqueGift] = []
    private var canLoadMore = false
    private var isFetching = false

    init(context: AccountContext, gift: StarGift.Gift, title: String, russian: Bool) {
        self.context = context
        self.russian = russian
        self.resaleContext = ResaleGiftsContext(account: context.account, giftId: gift.id, forCrafting: false)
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
        self.resaleContext.updateSorting(.number)
        self.dataDisposable = (self.resaleContext.state
        |> deliverOnMainQueue).start(next: { [weak self] state in
            guard let self else { return }
            self.gifts = state.gifts.compactMap { gift in
                if case let .unique(value) = gift { return value }
                return nil
            }
            if case let .ready(canLoadMore, _) = state.dataState {
                self.canLoadMore = canLoadMore
            } else {
                self.canLoadMore = false
            }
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

    override func numberOfSections(in tableView: UITableView) -> Int { return 2 }
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return section == 0 ? self.visible.count : (self.canLoadMore ? 1 : 0)
    }
    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard section == 0 else { return nil }
        return self.russian ? "Доступные публичные экземпляры" : "Public listings"
    }
    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        guard section == 0 else { return nil }
        return self.russian ? "Выбор добавит точный экземпляр только для просмотра. Поиск работает среди загруженных экземпляров, а не по всей коллекции Telegram." : "Choosing an item adds that exact instance for viewing. Search covers loaded listings, not all Telegram gifts."
    }
    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 1 {
            let cell = tableView.dequeueReusableCell(withIdentifier: "more") ?? UITableViewCell(style: .default, reuseIdentifier: "more")
            cell.textLabel?.text = self.russian ? "Загрузить ещё" : "Load more"
            cell.accessoryType = .none
            return cell
        }
        let cell = tableView.dequeueReusableCell(withIdentifier: "instance") ?? UITableViewCell(style: .subtitle, reuseIdentifier: "instance")
        let gift = self.visible[indexPath.row]
        cell.textLabel?.text = "\(gift.title) #\(gift.number)"
        cell.detailTextLabel?.text = gift.slug
        cell.accessoryType = .disclosureIndicator
        return cell
    }
    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        if indexPath.section == 0 && self.canLoadMore && indexPath.row >= max(0, self.visible.count - 4) && (self.searchController.searchBar.text ?? "").isEmpty {
            self.canLoadMore = false
            self.resaleContext.loadMore()
        }
    }
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        if indexPath.section == 1 {
            guard self.canLoadMore else { return }
            self.canLoadMore = false
            self.resaleContext.loadMore()
            return
        }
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
                case .savedWithoutOfflineMedia:
                    message = self.russian ? "Запись добавлена, но медиа недоступно офлайн. Повторите добавление при наличии сети." : "Record added, but media is not available offline. Add it again while online."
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
