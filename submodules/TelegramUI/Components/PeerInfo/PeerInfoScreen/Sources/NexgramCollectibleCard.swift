import Foundation
import AccountContext
import Display
import TelegramCore
import SGSimpleSettings
import CollectibleItemInfoScreen

// Preview data stays on this device and never calls Fragment.
func nexgramPresentCollectibleCard(context: AccountContext, controller: ViewController, value: String, isPhone: Bool) {
    guard SGSimpleSettings.shared.newLocalPremiumUI else { return }
    let accountId = context.account.peerId.toInt64()
    let settings = SGSimpleSettings.shared
    if isPhone {
        guard settings.nexLocalPhone(accountId: accountId) == value else { return }
    } else {
        guard settings.nexgramLocalUsernames(accountId: accountId).contains(where: { $0.lowercased() == value.lowercased() }) else { return }
    }
    let metadata = settings.nexgramCollectiblePreviewMetadata(value: value, isPhone: isPhone, accountId: accountId)
    let data = CollectibleItemInfoScreen.previewData(peer: nil, value: value, isPhone: isPhone, date: metadata.date, nanotons: metadata.nanotons)
    controller.push(CollectibleItemInfoScreen(context: context, initialData: data))
}
