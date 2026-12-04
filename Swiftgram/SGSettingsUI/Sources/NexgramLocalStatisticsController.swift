import Foundation
import UIKit
import AccountContext
import Display
import ItemListUI
import LocalizedPeerData
import PresentationDataUtils
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData

private final class NexgramStatisticsArguments {
    let refresh: () -> Void
    let setPeriod: (Int) -> Void
    init(refresh: @escaping () -> Void, setPeriod: @escaping (Int) -> Void) {
        self.refresh = refresh
        self.setPeriod = setPeriod
    }
}

private enum NexgramStatisticsEntry: ItemListNodeEntry {
    case notice(String)
    case row(Int32, Int, String, String)
    case action(Int32, Int, String, Int)
    var section: ItemListSectionId {
        switch self {
        case .notice: return 0
        case let .row(section, _, _, _), let .action(section, _, _, _): return section
        }
    }
    var stableId: Int {
        switch self {
        case .notice: return 0
        case let .row(_, id, _, _), let .action(_, id, _, _): return id
        }
    }
    static func < (lhs: NexgramStatisticsEntry, rhs: NexgramStatisticsEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }
    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! NexgramStatisticsArguments
        switch self {
        case let .notice(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .row(_, _, label, text):
            return ItemListTextWithLabelItem(presentationData: presentationData, label: label, text: text, style: .blocks, enabledEntityTypes: [], multiline: true, sectionId: self.section, action: nil)
        case let .action(_, _, text, action):
            return ItemListActionItem(presentationData: presentationData, title: text, kind: .generic, alignment: .natural, sectionId: self.section, style: .blocks, action: {
                if action == 0 { arguments.refresh() } else { arguments.setPeriod(action) }
            })
        }
    }
}

/// Cached in this screen while it is open. Entering or pressing refresh starts
/// one local Postbox snapshot, and changing the period reuses that snapshot.
public func nexgramLocalStatisticsController(context: AccountContext) -> ViewController {
    let snapshot = Promise<NexgramLocalStatistics?>(nil)
    let period = ValuePromise<Int>(7, ignoreRepeated: true)
    let scan = MetaDisposable()
    let refresh: () -> Void = {
        scan.set((nexgramLocalStatistics(account: context.account) |> deliverOnMainQueue).start(next: { value in
            snapshot.set(.single(value))
        }))
    }
    let arguments = NexgramStatisticsArguments(refresh: refresh, setPeriod: { period.set($0) })
    let signal = combineLatest(queue: Queue.mainQueue(), context.sharedContext.presentationData, snapshot.get(), period.get())
    |> map { presentationData, stats, daysCount -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let russian = presentationData.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        let title = russian ? "Статистика" : "Statistics"
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(title), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        var entries: [NexgramStatisticsEntry] = [.notice(russian ? "Только история, сохранённая на устройстве. Недоступные и удалённые чаты не учитываются." : "Only history stored on this device is counted. Unavailable and deleted chats are excluded.")]
        if let stats {
            func row(_ section: Int32, _ id: Int, _ label: String, _ count: Int) {
                entries.append(.row(section, id, label, "\(count)"))
            }
            row(1, 10, russian ? "Отправлено" : "Sent", stats.sent)
            row(1, 11, russian ? "Получено" : "Received", stats.received)
            row(2, 20, russian ? "Фото" : "Photos", stats.photos)
            row(2, 21, russian ? "Видео" : "Videos", stats.videos)
            row(2, 22, russian ? "Файлы" : "Files", stats.files)
            row(2, 23, russian ? "Голосовые" : "Voice messages", stats.voices)
            entries.append(.action(3, 30, (daysCount == 7 ? "✓ " : "") + (russian ? "Неделя" : "Week"), 7))
            entries.append(.action(3, 31, (daysCount == 30 ? "✓ " : "") + (russian ? "Месяц" : "Month"), 30))
            let days = Array(stats.days.suffix(daysCount))
            let active = Set(days.flatMap { $0.activePeerIds })
            row(4, 40, russian ? "Активные чаты за период" : "Active chats in period", active.count)
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            formatter.timeStyle = .none
            let peak = days.max { $0.sent + $0.received < $1.sent + $1.received }
            if let peak {
                entries.append(.row(4, 41, russian ? "Самый активный день" : "Most active day", formatter.string(from: peak.date) + " · \(peak.sent + peak.received)"))
            }
            let maximum = max(1, days.map { $0.sent + $0.received }.max() ?? 0)
            let dayFormatter = DateFormatter()
            dayFormatter.setLocalizedDateFormatFromTemplate("EEE d MMM")
            for (index, day) in days.enumerated() {
                let count = day.sent + day.received
                let barLength = count == 0 ? 0 : max(1, (count * 12) / maximum)
                let bar = String(repeating: "▮", count: barLength)
                entries.append(.row(4, 100 + index, dayFormatter.string(from: day.date), "\(bar) \(count)"))
            }
            var totals: [Int64: (EnginePeer, Int)] = [:]
            for day in days {
                for item in day.topChats {
                    let id = item.peer.id.toInt64()
                    totals[id] = (item.peer, (totals[id]?.1 ?? 0) + item.sent)
                }
            }
            entries.append(.row(5, 190, russian ? "Где чаще всего пишешь" : "Where you write most", russian ? "За выбранный период" : "Selected period"))
            let top = totals.values.sorted { $0.1 > $1.1 }.prefix(5)
            for (index, item) in top.enumerated() {
                entries.append(.row(5, 200 + index, item.0.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder), "\(item.1)"))
            }
            formatter.timeStyle = .short
            entries.append(.row(6, 300, russian ? "Обновлено" : "Updated", formatter.string(from: stats.scannedAt)))
        } else {
            entries.append(.row(1, 10, title, russian ? "Подсчёт…" : "Calculating…"))
        }
        entries.append(.action(6, 301, russian ? "Обновить" : "Refresh", 0))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks)
        return (controllerState, (listState, arguments))
    }
    let controller = ItemListController(context: context, state: signal)
    refresh()
    return controller
}
