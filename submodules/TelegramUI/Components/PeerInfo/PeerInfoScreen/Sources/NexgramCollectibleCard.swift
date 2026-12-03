import Foundation
import AccountContext
import Display
import SwiftSignalKit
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
    let _ = (context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: context.account.peerId)) |> deliverOnMainQueue).startStandalone(next: { [weak controller] peer in
        guard let controller, SGSimpleSettings.shared.newLocalPremiumUI else { return }
        let data = CollectibleItemInfoScreen.previewData(peer: peer, value: value, isPhone: isPhone, date: metadata.date, nanotons: metadata.nanotons)
        controller.push(CollectibleItemInfoScreen(context: context, initialData: data))
    })
}
