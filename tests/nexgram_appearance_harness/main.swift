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
    precondition(settings.localProfileColor(accountId: account) == black)
    precondition(settings.localProfileColor(accountId: other) == 0)
    precondition(UserDefaults.standard.synchronize())
    print("Appearance write: black and zero are distinct stored values.")
} else {
    precondition(settings.localProfileColor(accountId: account) == black, "black must survive process restart")
    precondition(settings.localProfileColor(accountId: other) == 0, "zero is a setting, not nil")
    let palette = PeerNameColors.defaultValue
    let selected = PeerNameColor(rawValue: black)
    for dark in [false, true] {
        for subject in [PeerNameColors.Subject.background, .palette, .stories] {
            precondition(palette.getProfile(selected, dark: dark, subject: subject).main.rgb == 0)
        }
    }
    precondition(palette.get(PeerNameColor(rawValue: 5)).main.rgb == 0x368ad1)
    settings.setLocalProfileColor(nil, accountId: account)
    precondition(settings.localProfileColor(accountId: account) == nil)
    precondition(settings.localProfileColor(accountId: other) == 0)
    print("Appearance restart: local black resolves to #000000 in all profile palettes; reset and account isolation passed. UIKit and TelegramCore are mocks.")
}
