#!/usr/bin/env python3
"""Regression checks for source paths only: not UI, iOS compilation or network tracing."""
from pathlib import Path

def read(path): return Path(path).read_text()
shared = read('submodules/TelegramUI/Sources/SharedAccountContext.swift')
qr = read('submodules/TelegramUI/Components/QrStudioScreen/Sources/QrStudioScreen.swift')
export = read('submodules/TelegramUI/Components/QrStudioScreen/Sources/QrStudioExportRenderer.swift')
settings = read('Swiftgram/SGSettingsUI/Sources/SGSettingsController.swift')
row = read('Swiftgram/SGPeerInfoRows/Sources/SGPeerInfoRows.swift')
collection = read('Swiftgram/SGSettingsUI/Sources/NexgramCollectionController.swift')
profile = read('submodules/TelegramUI/Components/PeerInfo/PeerInfoVisualMediaPaneNode/Sources/GiftsListView.swift')
store = read('submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift')
gift = read('submodules/TelegramUI/Components/Gifts/GiftViewScreen/Sources/GiftViewScreen.swift')
assert 'return QrStudioScreen(context: context, peer: peer, threadId: threadId, temporary: temporary)' in shared
assert 'nexgramLocalGifts(account: component.context.account)' in qr
assert 'qrStudioMergeUniqueGifts(loadedGifts, local' in qr
assert 'gifts: self.look.gifts, isLoaded: self.areGiftsLoaded' in qr
assert 'self.look.selectGift(id: id)' in qr
assert 'self.nexgramGiftsLoaded' in qr and 'selected.reference == nil' in qr
assert 'self.nexgramGifts.contains(where:' in qr and 'setShareTheme(peerId:' in qr
assert 'self.nexgramGifts.filter({ $0.pinned && $0.visibleInProfile })' in qr
assert 'frame.maxY <= 0.0 || frame.minY >= scene.screenCard.height' in export
assert 'icon: nexgramInternalLogo()' in row
assert '?? "duck"' in read("Swiftgram/SGSettingsUI/Sources/NexgramLogoPicker.swift")
assert 'Показывать удалённые сообщения' in settings and 'Локальный Premium' in settings
assert 'Папки с чатами' not in settings and 'Список чатов' not in settings
assert 'getUniqueStarGift(slug: slug)' in collection
assert 'nexgramLocalGiftSlug(from:' in collection and 'NexgramGiftImportPreviewController' in collection
assert 'nexgramSaveLocalGift(account:' in collection and 'openGift(gift, self)' in collection
assert 'url.host?.lowercased() == "nft"' in store and 'query[0].name == "slug"' in store
assert 'nexgramShowProfileAdd(accountId:' in profile
assert 'self.localGiftsCatalogButton.isHidden = !showLocal' in profile
for x in ['Gift_View_Context_CopyLink', 'Gift_View_Context_Share', 'nexgramSetLocalGiftPinned', 'nexgramSetLocalGiftVisible']:
    assert x in gift[gift.index('private func openLocalMore'):gift.index('func openLocalCollectionOwner')]
print('Integration source checks passed; no iOS UI, network tracing or device test was performed.')
