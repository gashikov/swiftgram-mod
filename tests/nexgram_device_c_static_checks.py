#!/usr/bin/env python3
"""Source-shape regression checks only: these do not compile or run the iOS UI."""
from pathlib import Path

def read(p):
    return Path(p).read_text()

gift = read('submodules/TelegramUI/Components/Gifts/GiftViewScreen/Sources/GiftViewScreen.swift')
qr = read('submodules/TelegramUI/Components/Chat/ChatQrCodeScreen/Sources/ChatQrCodeScreen.swift')
settings = read('submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoSettingsItems.swift')
actions = read('submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreenSettingsActions.swift')
data = read('submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoData.swift')
privacy = read('submodules/SettingsUI/Sources/Privacy and Security/PrivacyAndSecurityController.swift')
store = read('submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift')
profile = read('submodules/TelegramUI/Components/PeerInfo/PeerInfoVisualMediaPaneNode/Sources/GiftsListView.swift')
premium = read('submodules/PremiumUI/Sources/PremiumIntroScreen.swift')
simple = read('Swiftgram/SGSimpleSettings/Sources/SimpleSettings.swift')

assert 'sgPeerInfoSettingsItems(context:' not in settings
assert 'interaction.openSettings(.nexgramStatistics)' in settings
assert 'push(NexgramStatisticsScreen(context: self.context))' in actions
assert 'availablePanes?.append(.nexgramStatistics)' not in data
assert 'entries.append(.ghostSwitch(35,' in privacy and 'case 42: ghost.newLocalPremiumUI = value' in privacy
assert 'mode: .myProfileGifts' in qr and 'nexgramLocalGifts(account:' in qr and 'nexgramLocalGifts(account:' in profile
assert 'state.isLocalPreview ? .peerId(component.context.account.peerId) : uniqueGift.owner' in gift
assert 'id: "local_collection_owner"' not in gift
assert 'displaysHeaderButtons = state.isLocalPreview' in gift
for func, end in [('openLocalTransfer', 'openLocalSale'), ('openLocalSale', 'openLocalMore')]:
    body = gift[gift.index('private func ' + func):gift.index('private func ' + end)]
    assert 'engine.payments' not in body and 'transferStarGift(' not in body and 'updateStarGiftResalePrice' not in body
assert 'makeContactSelectionController' in gift and 'giftSaleAlertController' in gift and 'price.currency == .ton' in gift
assert 'Передача недоступна' in gift and 'Продажа недоступна' in gift
assert 'nexgramSetLocalGiftPinned(account:' in gift and 'nexgramSetLocalGiftVisible(account:' in gift
assert 'setLocalGiftStatusData(encoded' in gift and 'guard pinnedCount < nexgramLocalPinnedGiftsLimit' in store
assert 'setNexgramLocalGiftsData(data, accountId: accountId)' in store
assert 'if !self.localOnly, let context = screenContext.context' in premium
assert 'guard !self.localOnly else { return }' in premium
assert 'setNexgramLocalBusinessEnabled(value, feature: perk.identifier' in premium
assert 'UserDefaults.standard.set(value, forKey: localAppearanceKey("business." + feature, accountId: accountId))' in simple
print('C-device source-shape checks passed; this is not iOS typechecking, runtime, network tracing, or device validation.')
