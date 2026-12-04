#!/usr/bin/env python3
"""Offline source/asset regression checks; these do NOT compile or run iOS code."""
from datetime import date
from pathlib import Path
import re
import struct

root = Path(__file__).resolve().parents[1]

def read(path):
    return (root / path).read_text(encoding="utf-8")

def png_size(path):
    with (root / path).open("rb") as f:
        header = f.read(24)
    assert header[:8] == b"\x89PNG\r\n\x1a\n" and header[12:16] == b"IHDR", path
    return struct.unpack(">II", header[16:24])

rows = read("Swiftgram/SGPeerInfoRows/Sources/SGPeerInfoRows.swift")
section = rows.split("let milestones:", 1)[1].split("guard let first", 1)[0]
points = [(int(i.replace("_", "")), date(int(y), int(m), int(d))) for i, y, m, d in re.findall(r"\(([\d_]+),\s*(\d+),\s*(\d+),\s*(\d+)\)", section)]
assert len(points) >= 20
assert all(a[0] < b[0] and a[1] < b[1] for a, b in zip(points, points[1:]))
assert points[0] == (100000, date(2013, 8, 14))
assert points[-1] == (9400000000, date(2026, 10, 1))
assert "userId >= first.0, userId <= last.0 else { return nil }" in rows

settings = read("Swiftgram/SGSimpleSettings/Sources/SimpleSettings.swift")
assert 'compact.hasPrefix("+888")' in settings
assert "compact.dropFirst().allSatisfy" in settings
profile = read("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoProfileItems.swift")
assert "isMyProfile && user.id == context.account.peerId && SGSimpleSettings.shared.newLocalPremiumUI" in profile
preview = read("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/NexgramCollectibleCard.swift")
assert "newLocalPremiumUI" in preview and "previewData(peer: nil" in preview
assert "getCollectibleUsernameInfo" in preview and "getCollectiblePhoneNumberInfo" in preview
native = read("submodules/TelegramUI/Components/Settings/CollectibleItemInfoScreen/Sources/CollectibleItemInfoScreen.swift")
assert "if !component.initialData.isPreview" in native
assert "Preview does not confirm ownership." in native

gifts = read("submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift")
assert "nexgramLocalPinnedGiftsLimit = 6" in gifts
assert "guard pinnedCount < nexgramLocalPinnedGiftsLimit" in gifts
assert "nexgramReadLocalGiftStore" in gifts and "getOrderedListItems" in gifts
assert "getOrderedListItemIds" in gifts and "SGSimpleSettings.shared.setNexgramLocalGiftsData" in gifts
assert "transaction.removeOrderedItemListItem" not in gifts
local_lookup = gifts.split("public func nexgramLocallyKnownUniqueGifts", 1)[1].split("public func nexgramLocalGifts", 1)[0]
assert "transaction.withAllMessages" in local_lookup and "account.postbox.transaction" in local_lookup
assert "_internal_getUniqueStarGift" in local_lookup
for path in ("Swiftgram/SGSettingsUI/Sources/NexgramGiftCatalog.swift", "submodules/TelegramUI/Components/PeerInfo/PeerInfoVisualMediaPaneNode/Sources/NexgramGiftCatalog.swift"):
    catalog = read(path)
    assert "ResaleGiftsContext" in catalog and "gift.price" in catalog
    assert "self.resaleContext.loadMore()" in catalog
gifts_list = read("submodules/TelegramUI/Components/PeerInfo/PeerInfoVisualMediaPaneNode/Sources/GiftsListView.swift")
assert "self.localGifts = gifts" in gifts_list
assert 'record.visibleInProfile ? "" : (russian ? "Скрыт" : "Hidden")' in gifts_list
assert "localGiftsClearButton" not in gifts_list
assert "interaction.openSettings(.username)" in profile
assert "let additionalNames =" in profile
assert "nexgramPresentCollectibleCard(context: context" in profile
stats = read("submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalStatistics.swift")
assert "account.postbox.transaction" in stats and "transaction.withAllMessages" in stats
assert "transaction.chatListGetAllPeerIds" in stats and "account.network" not in stats
stats_ui = read("Swiftgram/SGSettingsUI/Sources/NexgramLocalStatisticsController.swift")
assert "nexgramLocalStatistics(account: context.account)" in stats_ui
assert "days.flatMap { $0.activePeerIds }" in stats_ui and ".prefix(5)" in stats_ui
native_gift = read("submodules/TelegramUI/Components/Gifts/GiftViewScreen/Sources/GiftViewScreen.swift")
assert "case localGift(StarGift.UniqueGift)" in native_gift
assert "subject: .localGift(record.gift)" in native_gift
assert "if self.isLocalPreview { return }" in native_gift
cover = read("submodules/TelegramUI/Components/PeerInfo/PeerInfoCoverComponent/Sources/PeerInfoGiftsCoverComponent.swift")
assert "CADisplayLink" in cover and "self.orbitElapsed += " in cover
assert "self.orbitLastTimestamp = nil" in cover and "layer.setMusicPulse(pulse)" in cover
qr = read("submodules/TelegramUI/Components/Chat/ChatQrCodeScreen/Sources/ChatQrCodeScreen.swift")
assert "self.avatarPeerDisposable?.dispose()" in qr
assert "decodeTinyThumbnail(data: data)" in qr
assert "doneButtonView.isHidden = true" not in qr
assert "Save PNG" not in qr
assert "$0.pinned && $0.visibleInProfile" in qr
assert "$0.pinnedToTop && $0.savedToProfile" in qr
assert "self?.openServerGift(gift)" in qr
assert "self.previewGiftHitViews[index].frame = view.frame" in qr
assert "insertSubview(imageView, belowSubview: self.codeBackgroundNode.view)" in qr
assert "imageView.alpha = 0.65" in qr
assert "self?.openPreviewGift(record)" in qr
assert "content.peerId == self.context.account.peerId, SGSimpleSettings.shared.newLocalPremiumUI" in qr
export = read("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreen.swift")
assert 'navigationSets.normal.right.insert(.back, at: 0)' in export
assert 'navigationSets.normal.right.insert(.qrCode, at: 0)' not in export
assert "exportNexgramProfileCard" not in export
assert "interaction.exportProfileCard()" not in profile

icons = read("submodules/TelegramUI/Sources/AppDelegate.swift")
assert 'PresentationAppIcon(name: "SGDucky", imageName: "SGDucky", isDefault: true)' in icons
for path in ("Telegram/Telegram-iOS/DefaultAppIcon.xcassets/AppIconLLC.appiconset/Swiftgram.png", "Telegram/Telegram-iOS/Swiftgram.icon/Assets/NexgramArtwork.png"):
    assert png_size(path) == (1024, 1024)
print(f"Static source and PNG checks passed; {len(points)} registration milestones. No Swift/iOS runtime was exercised.")

# These are structural checks, not an iOS runtime or build.
panes = read("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoPaneContainerNode.swift")
stats_pane = read("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/Panes/NexgramStatisticsPaneNode.swift")
offline = read("submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramOfflineGiftMedia.swift")
assert "case .nexgramStatistics:" in panes and "NexgramStatisticsPaneNode(context: context)" in panes
assert "NexgramStatisticsChart" in stats_pane and "selector.addTarget" in stats_pane
assert "data.write(to: url, options: .atomic)" in offline and "nexgramRestoreOfflineGiftMedia" in offline

# Local profile colors are profile palette identifiers, not reply-color IDs.
header = Path("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoHeaderNode.swift").read_text()
assert "localColor != nil ? self.context.peerNameColors.get(profileColor" not in header
assert "self.context.peerNameColors.getProfile(profileColor, dark: presentationData.theme.overallDarkAppearance)" in header

reply = Path("submodules/TelegramUI/Components/Chat/ChatMessageReplyInfoNode/Sources/ChatMessageReplyInfoNode.swift").read_text()
assert "author?.id == arguments.context.account.peerId" in reply
assert "peerNameColors.get(localReplyColor" in reply

# Settings and own profile share the account-scoped local pin subscription.
assert "showLocalGifts: (self.isSettings || self.isMyProfile) && peer.id == self.context.account.peerId" in header
data_source = Path("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoData.swift").read_text()
settings_data = data_source[data_source.index("func peerInfoScreenSettingsData("):data_source.index("private func peerInfoFirstWelcomeMessageText(")]
assert "profileGiftsContext: profileGiftsContext" in settings_data
cover = Path("submodules/TelegramUI/Components/PeerInfo/PeerInfoCoverComponent/Sources/PeerInfoGiftsCoverComponent.swift").read_text()
assert "nexgramLocalGifts(account: component.context.account)" in cover
assert "$0.pinned && $0.visibleInProfile" in cover

gift_screen = Path("submodules/TelegramUI/Components/Gifts/GiftViewScreen/Sources/GiftViewScreen.swift").read_text()
assert 'id: "local_collection_owner"' not in gift_screen
assert 'let displayOwner: StarGift.UniqueGift.Owner? = state.isLocalPreview ? .peerId(component.context.account.peerId) : uniqueGift.owner' in gift_screen
assert 'context.engine.data.subscribe(items)' in gift_screen
assert 'presentingController.push(profile)' in gift_screen

assert "CIDetectorTypeQRCode" in qr and "copyNode.expectedCodeLink" in qr
assert "card.minX - 4.0 - iconSize" in qr and "card.maxX + 4.0" in qr

settings = Path("Swiftgram/SGSimpleSettings/Sources/SimpleSettings.swift").read_text()
appearance = Path("submodules/TelegramUI/Components/Settings/PeerNameColorScreen/Sources/UserApperanceScreen.swift").read_text()
palette = Path("submodules/AccountContext/Sources/PeerNameColors.swift").read_text()
assert "nexgramBlackProfileColor: Int32 = Int32.max" in settings
assert "nexgramBlackProfileColor" not in palette
assert "nexgramBlackProfileColor" not in appearance and "setLocalProfileColor(resolvedState.profileColor?.rawValue" in appearance
assert "rawValue != Self.nexgramBlackProfileColor" in settings

assert "!self.temporary || self.token != nil" in qr

# The preheater is public in QrCode (not QrCodeUI), and must be imported directly.
assert "import QrCode\n" in export
assert "QrCode.preheatQrCode()" in export
assert '"//submodules/QrCode"' in read("submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/BUILD")
