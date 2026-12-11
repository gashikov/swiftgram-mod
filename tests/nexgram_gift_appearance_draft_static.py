from pathlib import Path

core = Path('submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift').read_text()
settings = Path('Swiftgram/SGSimpleSettings/Sources/SimpleSettings.swift').read_text()
menu = Path('Swiftgram/SGSettingsUI/Sources/SGSettingsController.swift').read_text()
ui = Path('Swiftgram/SGSettingsUI/Sources/NexgramGiftAppearanceController.swift').read_text()
bubble = Path('submodules/TelegramUI/Components/Chat/ChatMessageGiftBubbleContentNode/Sources/ChatMessageGiftBubbleContentNode.swift').read_text()
card = Path('submodules/TelegramUI/Components/Chat/ChatMessageGiftBubbleContentNode/Sources/NexgramChatGiftAppearanceCard.swift').read_text()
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
assert 'Показать оригинал' in card and 'self.showOriginal' in card
for forbidden in ['sendStarGift(', 'transferStarGift(', 'updateMessage(', 'deleteMessage(']:
    assert forbidden not in added and forbidden not in ui and forbidden not in card
print('PASS: source-shape checks only; not compilation, runtime, UI or isolation tests')
