from pathlib import Path

core = Path('submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift').read_text()
settings = Path('Swiftgram/SGSimpleSettings/Sources/SimpleSettings.swift').read_text()
menu = Path('Swiftgram/SGSettingsUI/Sources/SGSettingsController.swift').read_text()
ui = Path('Swiftgram/SGSettingsUI/Sources/NexgramGiftAppearanceController.swift').read_text()
bubble = Path('submodules/TelegramUI/Components/Chat/ChatMessageGiftBubbleContentNode/Sources/ChatMessageGiftBubbleContentNode.swift').read_text()
screen = Path('submodules/TelegramUI/Components/Gifts/GiftViewScreen/Sources/GiftViewScreen.swift').read_text()
build = Path('submodules/TelegramUI/Components/Chat/ChatMessageGiftBubbleContentNode/BUILD').read_text()
added = core.split('// Local-only rules.', 1)[1]
assert 'sourceGiftId: Int64' in added
assert '$0.enabled && $0.sourceGiftId == sourceGiftId' in added
assert 'guard isIncoming else { return nil }' in added
assert 'account.peerId.toInt64()' in added
assert 'store.version == 1' in added
assert 'ids.insert(rule.sourceGiftId).inserted' in added
assert 'nexgramGiftAppearanceRulesLimit' in added
assert 'nexgramReplaceGiftAppearanceRule' in added
assert 'giftAppearanceRulesV1' in settings
assert 'Как показывать подарки в чате' in menu
for marker in ('cachedStarGifts()', 'nexgramLocalGifts(account:', 'getUniqueStarGift(slug:', 'NexgramGiftAppearancePreview', 'nexgramSetGiftAppearanceRule', 'nexgramReplaceGiftAppearanceRule'):
    assert marker in ui, marker
for marker in ('item.message.forwardInfo == nil', 'item.message.effectivelyIncoming', 'sourceGiftId: original.id', 'nexgramGiftAppearanceChangedNotification', 'requestMessageUpdate(item.message.id', 'case let .model(_, file', 'case let .backdrop(', 'case let .pattern(_, file', 'giftMessageText = giftText', '.standalone(media: file)', 'patternView.view?.removeFromSuperview()'):
    assert marker in bubble, marker
assert 'Показать оригинал' in bubble and 'current.controllerInteraction.openMessage(current.message' in bubble
assert 'GiftViewScreen(context: item.context, subject: .localGift(gift, message), customAction: action)' in bubble
assert 'item.controllerInteraction.presentController(preview, nil)' in bubble
assert 'UINavigationController(rootViewController:' not in bubble
assert 'Notification_StarsGift_Transfer(senderName)' in bubble
assert 'TelegramTextAttributes.PeerMention: TelegramPeerMention' in bubble
assert 'case localGift(StarGift.UniqueGift, EngineMessage?)' in screen
assert 'original.text, original.entities' in screen
assert 'if let message = subject.sourceMessage' in screen
assert 'message: sourceMessage' in screen
assert 'subject.isChatAppearance || giftMessageNameHidden' in screen
assert '!subject.isChatAppearance && (state.isLocalPreview' in screen
assert 'subject.isChatAppearance ? uniqueGift.owner' in screen
assert 'state.subject.isChatAppearance { state.dismiss(animated: true)' in screen
assert 'Только оформление. Настоящий подарок' in screen
assert '//submodules/TelegramUI/Components/Gifts/GiftViewScreen' in build
for forbidden in ['sendStarGift(', 'transferStarGift(', 'updateMessage(', 'deleteMessage(']:
    assert forbidden not in added and forbidden not in ui and forbidden not in screen[screen.index("case localGift(StarGift.UniqueGift, EngineMessage?)"):screen.index("public struct CustomAction")]
print('PASS: source-shape checks only; not compilation, runtime, UI or isolation tests')
