import Foundation
import UIKit
import AsyncDisplayKit
import Display
import SwiftSignalKit
import TelegramCore
import LocalizedPeerData
import TelegramPresentationData
import AccountContext
import PeerInfoPaneNode

// Graph values are local Postbox messages, not server-wide analytics.
private final class NexgramStatisticsChart: UIView {
    var days: [NexgramLocalStatistics.Day] = [] { didSet { self.setNeedsDisplay() } }
    var sentColor: UIColor = UIColor(red: 0.20, green: 0.50, blue: 0.92, alpha: 1)
    var receivedColor: UIColor = UIColor(red: 0.12, green: 0.66, blue: 0.62, alpha: 1)
    var lineColor: UIColor = .lightGray

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext(), !self.days.isEmpty else { return }
        let chart = rect.insetBy(dx: 8.0, dy: 10.0)
        let baseline = chart.maxY
        let maximum = max(1, self.days.map { $0.sent + $0.received }.max() ?? 0)
        context.setStrokeColor(self.lineColor.cgColor)
        context.setLineWidth(0.5)
        for fraction in [CGFloat(0), 0.5, 1] {
            let y = chart.minY + chart.height * fraction
            context.move(to: CGPoint(x: chart.minX, y: y))
            context.addLine(to: CGPoint(x: chart.maxX, y: y))
        }
        context.strokePath()
        let step = chart.width / CGFloat(self.days.count)
        let width = max(1, min(22, step * 0.7))
        for (index, day) in self.days.enumerated() {
            let x = chart.minX + CGFloat(index) * step + (step - width) * 0.5
            let sentHeight = chart.height * CGFloat(day.sent) / CGFloat(maximum)
            let receivedHeight = chart.height * CGFloat(day.received) / CGFloat(maximum)
            context.setFillColor(self.sentColor.cgColor)
            context.fill(CGRect(x: x, y: baseline - sentHeight, width: width, height: sentHeight))
            context.setFillColor(self.receivedColor.cgColor)
            context.fill(CGRect(x: x, y: baseline - sentHeight - receivedHeight, width: width, height: receivedHeight))
        }
    }
}

final class NexgramStatisticsPaneNode: ASDisplayNode, PeerInfoPaneNode, UIScrollViewDelegate {
    private let context: AccountContext
    private let scrollView = UIScrollView()
    private let stack = UIStackView()
    private let scan = MetaDisposable()
    private var statistics: NexgramLocalStatistics?
    private var period = 7
    private var currentSize: CGSize = .zero
    private var currentSideInset: CGFloat = 0
    private var currentPresentationData: PresentationData?
    var paneDidScroll: (() -> Void)?
    weak var parentController: ViewController?
    var tabBarOffsetUpdated: ((ContainedViewLayoutTransition) -> Void)?
    var tabBarOffset: CGFloat { return 0 }
    var isReady: Signal<Bool, NoError> { return .single(true) }
    var status: Signal<PeerInfoStatusData?, NoError> { return .single(nil) }

    init(context: AccountContext) {
        self.context = context
        super.init()
        self.scrollView.delegate = self
        self.scrollView.alwaysBounceVertical = true
        self.stack.axis = .vertical
        self.stack.spacing = 10
        self.stack.alignment = .fill
        self.view.addSubview(self.scrollView)
        self.scrollView.addSubview(self.stack)
        self.refresh()
    }

    deinit { self.scan.dispose() }

    private func refresh() {
        self.scan.set((nexgramLocalStatistics(account: self.context.account) |> deliverOnMainQueue).start(next: { [weak self] statistics in
            guard let self else { return }
            self.statistics = statistics
            self.rebuild()
        }))
    }

    private func label(_ text: String, color: UIColor, size: CGFloat = 15, bold: Bool = false) -> UILabel {
        let label = UILabel()
        label.text = text
        label.textColor = color
        label.font = bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size)
        label.numberOfLines = 0
        return label
    }

    @objc private func periodChanged(_ sender: UISegmentedControl) {
        self.period = sender.selectedSegmentIndex == 0 ? 7 : 30
        self.rebuild()
    }

    @objc private func refreshPressed() { self.refresh() }

    private func rebuild() {
        guard let presentationData = self.currentPresentationData, self.currentSize.width > 0 else { return }
        for item in self.stack.arrangedSubviews { self.stack.removeArrangedSubview(item); item.removeFromSuperview() }
        let ru = presentationData.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        let theme = presentationData.theme
        let primary = theme.list.itemPrimaryTextColor
        let secondary = theme.list.itemSecondaryTextColor
        self.scrollView.backgroundColor = theme.list.blocksBackgroundColor
        self.stack.addArrangedSubview(self.label(ru ? "Данные только из истории, сохранённой на устройстве. История может быть неполной." : "Only history stored on this device is counted. History may be incomplete.", color: secondary, size: 13))
        let selector = UISegmentedControl(items: [ru ? "Неделя" : "Week", ru ? "Месяц" : "Month"])
        selector.selectedSegmentIndex = self.period == 7 ? 0 : 1
        selector.addTarget(self, action: #selector(self.periodChanged(_:)), for: .valueChanged)
        self.stack.addArrangedSubview(selector)
        if let stats = self.statistics {
            let days = Array(stats.days.suffix(self.period))
            let sent = days.reduce(0) { $0 + $1.sent }
            let received = days.reduce(0) { $0 + $1.received }
            let active = Set(days.flatMap { $0.activePeerIds }).count
            self.stack.addArrangedSubview(self.label(ru ? "Сообщения за период" : "Messages in period", color: primary, size: 17, bold: true))
            self.stack.addArrangedSubview(self.label((ru ? "Исходящие: " : "Sent: ") + "\(sent)    " + (ru ? "Входящие: " : "Received: ") + "\(received)", color: primary))
            let chart = NexgramStatisticsChart()
            chart.isOpaque = false
            chart.days = days
            chart.sentColor = theme.list.itemAccentColor
            chart.receivedColor = UIColor(red: 0.12, green: 0.66, blue: 0.62, alpha: 1)
            chart.lineColor = secondary.withAlphaComponent(0.35)
            chart.heightAnchor.constraint(equalToConstant: 150).isActive = true
            chart.isAccessibilityElement = true
            chart.accessibilityLabel = (ru ? "График сообщений за период. Исходящие: " : "Messages chart for the selected period. Sent: ") + "\(sent), " + (ru ? "входящие: " : "received: ") + "\(received)"
            self.stack.addArrangedSubview(chart)
            let formatter = DateFormatter()
            formatter.setLocalizedDateFormatFromTemplate("d MMM")
            if let first = days.first, let last = days.last {
                self.stack.addArrangedSubview(self.label(formatter.string(from: first.date) + " — " + formatter.string(from: last.date), color: secondary, size: 12))
            }
            let legend = UIStackView()
            legend.axis = .horizontal
            legend.spacing = 16
            legend.addArrangedSubview(self.label(ru ? "● Исходящие" : "● Sent", color: chart.sentColor, size: 12))
            legend.addArrangedSubview(self.label(ru ? "● Входящие" : "● Received", color: chart.receivedColor, size: 12))
            self.stack.addArrangedSubview(legend)
            self.stack.addArrangedSubview(self.label((ru ? "Активные чаты: " : "Active chats: ") + "\(active)", color: primary, bold: true))
            self.stack.addArrangedSubview(self.label(ru ? "Исходящие медиа за всю доступную историю" : "Sent media in all available history", color: primary, size: 17, bold: true))
            self.stack.addArrangedSubview(self.label((ru ? "Фото" : "Photos") + ": \(stats.photos)    " + (ru ? "Видео" : "Videos") + ": \(stats.videos)\n" + (ru ? "Файлы" : "Files") + ": \(stats.files)    " + (ru ? "Голосовые" : "Voice") + ": \(stats.voices)", color: primary))
            self.stack.addArrangedSubview(self.label(ru ? "Где чаще пишете" : "Where you write most", color: primary, size: 17, bold: true))
            var totals: [Int64: (EnginePeer, Int)] = [:]
            for day in days {
                for item in day.topChats {
                    let id = item.peer.id.toInt64()
                    totals[id] = (item.peer, (totals[id]?.1 ?? 0) + item.sent)
                }
            }
            let top = totals.values.sorted { $0.1 > $1.1 }.prefix(5)
            if top.isEmpty { self.stack.addArrangedSubview(self.label(ru ? "Нет данных" : "No data", color: secondary)) }
            for (index, item) in top.enumerated() {
                self.stack.addArrangedSubview(self.label("\(index + 1). " + item.0.displayTitle(strings: presentationData.strings, displayOrder: presentationData.nameDisplayOrder) + " — \(item.1)", color: primary))
            }
            formatter.dateStyle = .short
            formatter.timeStyle = .short
            self.stack.addArrangedSubview(self.label((ru ? "Обновлено: " : "Updated: ") + formatter.string(from: stats.scannedAt), color: secondary, size: 12))
        } else {
            self.stack.addArrangedSubview(self.label(ru ? "Подсчёт…" : "Calculating…", color: secondary))
        }
        let refresh = UIButton(type: .system)
        refresh.setTitle(ru ? "Обновить" : "Refresh", for: .normal)
        refresh.addTarget(self, action: #selector(self.refreshPressed), for: .touchUpInside)
        self.stack.addArrangedSubview(refresh)
        self.layoutContent()
    }

    private func layoutContent() {
        let width = max(1, self.currentSize.width - 2 * (self.currentSideInset + 16))
        self.stack.frame = CGRect(x: self.currentSideInset + 16, y: 16, width: width, height: 1)
        let fitted = self.stack.systemLayoutSizeFitting(CGSize(width: width, height: UIView.layoutFittingCompressedSize.height), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        self.stack.frame.size.height = fitted.height
        self.scrollView.contentSize = CGSize(width: self.currentSize.width, height: fitted.height + 32)
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) { self.paneDidScroll?() }
    func scrollToTop() -> Bool {
        self.scrollView.setContentOffset(CGPoint(x: 0, y: -self.scrollView.adjustedContentInset.top), animated: true)
        return true
    }
    func update(size: CGSize, topInset: CGFloat, sideInset: CGFloat, bottomInset: CGFloat, deviceMetrics: DeviceMetrics, visibleHeight: CGFloat, isScrollingLockedAtTop: Bool, expandProgress: CGFloat, navigationHeight: CGFloat, presentationData: PresentationData, synchronous: Bool, transition: ContainedViewLayoutTransition) {
        let needsRebuild = self.currentPresentationData == nil || self.currentPresentationData?.theme !== presentationData.theme
        self.currentPresentationData = presentationData
        self.currentSize = size
        self.currentSideInset = sideInset
        self.scrollView.frame = CGRect(origin: .zero, size: size)
        self.scrollView.contentInset = UIEdgeInsets(top: topInset, left: 0, bottom: bottomInset, right: 0)
        self.scrollView.scrollIndicatorInsets = self.scrollView.contentInset
        self.scrollView.isScrollEnabled = !isScrollingLockedAtTop
        if isScrollingLockedAtTop { self.scrollView.contentOffset.y = -topInset }
        if needsRebuild { self.rebuild() } else { self.layoutContent() }
    }
    func transferVelocity(_ velocity: CGFloat) {}
    func cancelPreviewGestures() {}
    func findLoadedMessage(id: EngineMessage.Id) -> EngineMessage? { return nil }
    func transitionNodeForGallery(messageId: EngineMessage.Id, media: EngineMedia) -> (ASDisplayNode, CGRect, () -> (UIView?, UIView?))? { return nil }
    func addToTransitionSurface(view: UIView) {}
    func updateHiddenMedia() {}
    func updateSelectedMessages(animated: Bool) {}
    func ensureMessageIsVisible(id: EngineMessage.Id) {}
}

/// Hosts the existing statistics pane without changing its chart or data source.
final class NexgramStatisticsScreen: ViewController {
    private let context: AccountContext
    private let statisticsNode: NexgramStatisticsPaneNode

    init(context: AccountContext) {
        self.context = context
        self.statisticsNode = NexgramStatisticsPaneNode(context: context)
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        super.init(navigationBarPresentationData: NavigationBarPresentationData(presentationData: presentationData))
        self.title = presentationData.strings.baseLanguageCode.lowercased().hasPrefix("ru") ? "Статистика" : "Statistics"
    }

    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func loadDisplayNode() {
        self.displayNode = ASDisplayNode()
        self.displayNode.addSubnode(self.statisticsNode)
        self.displayNodeDidLoad()
    }

    override func containerLayoutUpdated(_ layout: ContainerViewLayout, transition: ContainedViewLayoutTransition) {
        super.containerLayoutUpdated(layout, transition: transition)
        let topInset = self.navigationLayout(layout: layout).navigationFrame.maxY
        transition.updateFrame(node: self.statisticsNode, frame: CGRect(origin: .zero, size: layout.size))
        self.statisticsNode.update(size: layout.size, topInset: topInset, sideInset: max(layout.safeInsets.left, layout.safeInsets.right), bottomInset: layout.intrinsicInsets.bottom, deviceMetrics: layout.deviceMetrics, visibleHeight: layout.size.height, isScrollingLockedAtTop: false, expandProgress: 1.0, navigationHeight: topInset, presentationData: self.context.sharedContext.currentPresentationData.with { $0 }, synchronous: false, transition: transition)
    }
}
