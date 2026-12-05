import SGSettingsUI
import SGSimpleSettings
import SGStrings
import CountrySelectionUI
import Foundation
import UIKit
import AccountContext
import TelegramPresentationData
import TelegramCore
import TelegramStringFormatting

// Approximate offline estimate based on the public milestones in AyuGramm-iOS PR #6.
// IDs outside the known interval are intentionally not extrapolated.
private func nexgramEstimatedRegistrationDate(_ userId: Int64) -> Date? {
    let milestones: [(Int64, Int, Int, Int)] = [
        (100_000, 2013, 8, 14), (5_000_000, 2014, 1, 1), (20_000_000, 2014, 6, 1),
        (50_000_000, 2015, 1, 1), (100_000_000, 2015, 6, 1), (180_000_000, 2016, 1, 1),
        (250_000_000, 2016, 6, 1), (330_000_000, 2017, 1, 1), (400_000_000, 2017, 6, 1),
        (500_000_000, 2018, 1, 1), (600_000_000, 2018, 6, 1), (750_000_000, 2019, 1, 1),
        (900_000_000, 2019, 6, 1), (1_050_000_000, 2020, 1, 1), (1_250_000_000, 2020, 6, 1),
        (1_550_000_000, 2021, 1, 1), (1_850_000_000, 2021, 6, 1), (5_100_000_000, 2022, 1, 1),
        (5_450_000_000, 2022, 6, 1), (5_900_000_000, 2023, 1, 1), (6_300_000_000, 2023, 6, 1),
        (6_744_993_914, 2023, 10, 31), (6_950_000_000, 2024, 1, 1), (7_300_000_000, 2024, 6, 1),
        (7_800_000_000, 2025, 1, 1), (8_300_000_000, 2025, 6, 1), (8_800_000_000, 2026, 1, 1),
        (9_400_000_000, 2026, 10, 1)
    ]
    guard let first = milestones.first, let last = milestones.last, userId >= first.0, userId <= last.0 else { return nil }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    for index in 0..<(milestones.count - 1) {
        let a = milestones[index], b = milestones[index + 1]
        if userId >= a.0 && userId <= b.0,
           let start = calendar.date(from: DateComponents(year: a.1, month: a.2, day: a.3)),
           let end = calendar.date(from: DateComponents(year: b.1, month: b.2, day: b.3)) {
            let fraction = Double(userId - a.0) / Double(b.0 - a.0)
            return start.addingTimeInterval(end.timeIntervalSince(start) * fraction)
        }
    }
    return nil
}

func sgPeerInfoProfileItems(nearestChatParticipant: (String?, Int32?), data: PeerInfoScreenData, context: AccountContext, presentationData: PresentationData, interaction: PeerInfoInteraction, isMyProfile: Bool) -> [PeerInfoScreenItem] {
    var items: [PeerInfoScreenItem] = []
    var itemId = 0
    var idText = ""
    var isMutualContact = false

    if case let .user(user) = data.peer {
        idText = String(user.id.id._internalGetInt64Value())
        isMutualContact = user.flags.contains(.mutualContact)
    } else if case let .channel(channel) = data.peer {
        idText = "-100" + String(channel.id.id._internalGetInt64Value())
    } else if case let .legacyGroup(group) = data.peer {
        idText = String(group.id.id._internalGetInt64Value())
    }

    if SGSimpleSettings.shared.showProfileId || (data.peer?.id.namespace == Namespaces.Peer.CloudUser) {
        items.append(PeerInfoScreenLabeledValueItem(id: itemId, label: "id: \(idText)", text: "", textColor: .primary, action: nil, longTapAction: { sourceNode in
            interaction.openPeerInfoContextMenu(.copy(idText), sourceNode, nil)
        }, requestLayout: { _ in
            interaction.requestLayout(false)
        }))
        itemId += 1
    }

    if SGSimpleSettings.shared.showDC {
        var dcId: Int? = nil
        var phoneCountryText = ""
        var dcLabel = ""
        var dcText = ""

        if let cachedData = data.cachedData as? CachedUserData, let phoneCountry = cachedData.peerStatusSettings?.phoneCountry {
            var countryName = ""
            let countriesConfiguration = context.currentCountriesConfiguration.with { $0 }
            if let country = countriesConfiguration.countries.first(where: { $0.id == phoneCountry }) {
                countryName = country.localizedName ?? country.name
            } else if phoneCountry == "FT" {
                countryName = presentationData.strings.Chat_NonContactUser_AnonymousNumber
            } else if phoneCountry == "TS" {
                countryName = "Test"
            }
            phoneCountryText = emojiFlagForISOCountryCode(phoneCountry) + " " + countryName
        }
        if let peer = data.peer, let smallProfileImage = peer.smallProfileImage, let cloudResource = smallProfileImage.resource as? CloudPeerPhotoSizeMediaResource {
            dcId = cloudResource.datacenterId
        }

        if let dcId = dcId {
            dcLabel = "dc: \(dcId)"
            if !phoneCountryText.isEmpty {
                dcText = phoneCountryText
            }
        } else if !phoneCountryText.isEmpty {
            dcLabel = "dc: ?"
            dcText = phoneCountryText
        }

        if !dcText.isEmpty || !dcLabel.isEmpty {
            items.append(PeerInfoScreenLabeledValueItem(id: itemId, label: dcLabel, text: dcText, textColor: .primary, action: nil, longTapAction: { sourceNode in
                interaction.openPeerInfoContextMenu(.aboutDC, sourceNode, nil)
            }, requestLayout: { _ in
                interaction.requestLayout(false)
            }))
            itemId += 1
        }
    }

    if SGSimpleSettings.shared.showCreationDate, let channelCreationTimestamp = data.channelCreationTimestamp {
        let creationDateString = stringForDate(timestamp: channelCreationTimestamp, strings: presentationData.strings)
        items.append(PeerInfoScreenLabeledValueItem(id: itemId, label: i18n("Chat.Created", presentationData.strings.baseLanguageCode, creationDateString), text: "", action: nil, longTapAction: { sourceNode in
            interaction.openPeerInfoContextMenu(.copy(creationDateString), sourceNode, nil)
        }, requestLayout: { _ in
            interaction.requestLayout(false)
        }))
        itemId += 1
    }

    if let invitedAt = nearestChatParticipant.1 {
        let joinedDateString = stringForDate(timestamp: invitedAt, strings: presentationData.strings)
        items.append(PeerInfoScreenLabeledValueItem(id: itemId, label: i18n("Chat.JoinedDateTitle", presentationData.strings.baseLanguageCode, nearestChatParticipant.0 ?? "chat"), text: joinedDateString, action: nil, longTapAction: { sourceNode in
            interaction.openPeerInfoContextMenu(.copy(joinedDateString), sourceNode, nil)
        }, requestLayout: { _ in
            interaction.requestLayout(false)
        }))
        itemId += 1
    }

    if case let .user(user) = data.peer {
        let russian = presentationData.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        let text: String
        if let estimate = nexgramEstimatedRegistrationDate(user.id.id._internalGetInt64Value()) {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: presentationData.strings.baseLanguageCode)
            formatter.dateStyle = .medium
            formatter.timeStyle = .none
            text = "≈ " + formatter.string(from: estimate)
        } else {
            text = russian ? "Нет оценки для этого ID" : "No estimate for this ID"
        }
        items.append(PeerInfoScreenLabeledValueItem(id: itemId, label: russian ? "Примерная дата регистрации" : "Approximate registration date", text: text, action: nil, longTapAction: { sourceNode in
            interaction.openPeerInfoContextMenu(.copy(text), sourceNode, nil)
        }, requestLayout: { _ in interaction.requestLayout(false) }))
        itemId += 1
    }
    if isMutualContact && !isMyProfile {
        items.append(PeerInfoScreenLabeledValueItem(id: itemId, label: i18n("MutualContact.Label", presentationData.strings.baseLanguageCode), text: "", action: nil, longTapAction: { _ in }, requestLayout: { _ in
            interaction.requestLayout(false)
        }))
    }

    return items
}

func sgPeerInfoSettingsProfileIdItems(data: PeerInfoScreenData, interaction: PeerInfoInteraction) -> [PeerInfoScreenItem] {
    guard SGSimpleSettings.shared.showProfileId else {
        return []
    }

    let idText = data.peer.map { String($0.id.id._internalGetInt64Value()) } ?? ""
    return [PeerInfoScreenActionItem(id: 100, text: "ID: \(idText)", color: .accent, action: {
        UIPasteboard.general.string = idText
        interaction.notifyTextCopied()
    })]
}

func sgPeerInfoSettingsItems(context: AccountContext, paymentsEnabled: Bool, presentationData: PresentationData, interaction: PeerInfoInteraction) -> [PeerInfoScreenItem] {
    let hasNewFeatures = {
        return false
    }
    let swiftgramLabel: PeerInfoScreenDisclosureItem.Label
    if hasNewFeatures() {
        swiftgramLabel = .titleBadge(presentationData.strings.Settings_New, presentationData.theme.list.itemAccentColor)
    } else {
        swiftgramLabel = .none
    }

    var items: [PeerInfoScreenItem] = []
    items.append(PeerInfoScreenDisclosureItem(id: 1, label: swiftgramLabel, text: "Nexgram", icon: nexgramInternalLogo(choice: "duck"), action: {
        interaction.openSettings(.swiftgram)
    }))
    return items
}
