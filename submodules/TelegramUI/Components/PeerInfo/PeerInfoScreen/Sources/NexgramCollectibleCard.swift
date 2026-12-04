import Foundation
import AccountContext
import Display
import TelegramCore
import SGSimpleSettings
import CollectibleItemInfoScreen
import SwiftSignalKit

// Resolve public metadata for the explicitly selected value; local state does not establish ownership.
func nexgramPresentCollectibleCard(context: AccountContext, controller: ViewController, value: String, isPhone: Bool) {
    guard SGSimpleSettings.shared.newLocalPremiumUI else { return }
    let accountId = context.account.peerId.toInt64()
    let settings = SGSimpleSettings.shared
    if isPhone {
        guard settings.nexLocalPhone(accountId: accountId) == value else { return }
    } else {
        guard settings.nexgramLocalUsernames(accountId: accountId).contains(where: { $0.lowercased() == value.lowercased() }) else { return }
    }
    // Resolve only this explicitly selected public item; never infer ownership.
    let source: Signal<TelegramCollectibleItemInfo?, NoError>
    if isPhone {
        source = context.engine.peers.getCollectiblePhoneNumberInfo(phoneNumber: value.hasPrefix("+") ? String(value.dropFirst()) : value)
    } else {
        source = context.engine.peers.getCollectibleUsernameInfo(username: value)
    }
    let _ = (source
    |> timeout(4.0, queue: Queue.mainQueue(), alternate: .single(nil))
    |> deliverOnMainQueue).startStandalone(next: { [weak controller] metadata in
        guard let controller else { return }
        let data = CollectibleItemInfoScreen.previewData(peer: nil, value: value, isPhone: isPhone, metadata: metadata)
        controller.push(CollectibleItemInfoScreen(context: context, initialData: data))
    })
}
