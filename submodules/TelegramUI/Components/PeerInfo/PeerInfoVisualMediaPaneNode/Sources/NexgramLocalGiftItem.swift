import UIKit
import AccountContext
import GiftItemComponent
import TelegramCore
import TelegramPresentationData

/// Builds a display-only local gift tile. Its caller must mark the surrounding
/// section as local and supply an action that opens a local-only detail view.
/// This factory never creates a SavedStarGift reference or an ownership action.
func nexgramLocalGiftItemComponent(
    context: AccountContext,
    presentationData: PresentationData,
    record: NexgramLocalGift,
    localBadge: String,
    openLocalDetails: @escaping () -> Void
) -> GiftItemComponent {
    var ribbonColor: GiftItemComponent.Ribbon.Color = .blue
    for attribute in record.gift.attributes {
        if case let .backdrop(_, _, innerColor, outerColor, _, _, _) = attribute {
            ribbonColor = .custom(outerColor, innerColor)
            break
        }
    }
    return GiftItemComponent(
        context: context,
        style: .glass,
        theme: presentationData.theme,
        strings: presentationData.strings,
        peer: nil,
        subject: .uniqueGift(gift: record.gift, price: nil),
        ribbon: GiftItemComponent.Ribbon(text: "#\(record.gift.number)", font: .monospaced, color: ribbonColor),
        badge: localBadge,
        resellPrice: nil,
        isHidden: !record.visibleInProfile,
        isSelected: false,
        isPinned: record.pinned,
        isEditing: false,
        mode: .profile,
        allowAnimations: !UIAccessibility.isReduceMotionEnabled,
        action: openLocalDetails,
        contextAction: nil
    )
}
