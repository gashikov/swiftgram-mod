import Foundation
import SGSimpleSettings
import TelegramCore
import UIKit

let settings = SGSimpleSettings.shared
let account: Int64 = 91919901
let other: Int64 = 91919902
let black = SGSimpleSettings.nexgramBlackProfileColor
if CommandLine.arguments.last == "write" {
    settings.setLocalProfileColor(black, accountId: account)
    settings.setLocalProfileColor(0, accountId: other)
    settings.setNexgramLocalBusinessEnabled(true, feature: "businessHours", accountId: account)
    precondition(!settings.nexgramLocalBusinessEnabled("businessHours", accountId: other))
    precondition(settings.localProfileColor(accountId: account) == nil)
    precondition(settings.localProfileColor(accountId: other) == 0)
    precondition(UserDefaults.standard.synchronize())
    print("Appearance write: retired black is ignored and zero remains a setting.")
} else {
    precondition(settings.localProfileColor(accountId: account) == nil, "retired black must not resolve after restart")
    precondition(settings.nexgramLocalBusinessEnabled("businessHours", accountId: account))
    precondition(!settings.nexgramLocalBusinessEnabled("businessHours", accountId: other))
    precondition(settings.localProfileColor(accountId: other) == 0, "zero is a setting, not nil")
    let palette = PeerNameColors.defaultValue
    precondition(palette.get(PeerNameColor(rawValue: 5)).main.rgb == 0x368ad1)
    settings.setLocalProfileColor(nil, accountId: account)
    precondition(settings.localProfileColor(accountId: account) == nil)
    precondition(settings.localProfileColor(accountId: other) == 0)
    print("Appearance restart: retired black is ignored; reset and account isolation passed. UIKit and TelegramCore are mocks.")
}
