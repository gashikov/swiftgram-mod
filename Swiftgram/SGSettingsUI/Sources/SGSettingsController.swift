// MARK: Swiftgram
import SGLogging
import SGSimpleSettings
import SGStrings
import SGAPIToken

import SGItemListUI
import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import MtProtoKit
import MessageUI
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import PresentationDataUtils
import OverlayStatusController
import AccountContext
import AppBundle
import WebKit
import PeerNameColorScreen
import UndoUI
import EntityKeyboard
import EmojiStatusSelectionComponent


private enum SGControllerSection: Int32, SGItemListSection {
    case search
    case trending
    case content
    case tabs
    case folders
    case chatList
    case profiles
    case stories
    case translation
    case voiceMessages
    case calls
    case photo
    case stickers
    case videoNotes
    case contextMenu
    case accountColors
    case other
    case mod
    case modGifts
    case modPersonalization
    case modStatistics
    case modDeleted
    case modContent
    case modPremium
    case modGhost
}

private enum SGBoolSetting: String {
    case hidePhoneInSettings
    case showTabNames
    case showContactsTab
    case showCallsTab
    case wideTabBar
    case foldersAtBottom
    case startTelescopeWithRearCam
    case hideStories
    case uploadSpeedBoost
    case showProfileId
    case warnOnStoriesOpen
    case sendWithReturnKey
    case rememberLastFolder
    case sendLargePhotos
    case storyStealthMode
    case disableSwipeToRecordStory
    case disableDeleteChatSwipeOption
    case quickTranslateButton
    case hideReactions
    case showRepostToStory
    case contextShowSelectFromUser
    case contextShowSaveToCloud
    case contextShowHideForwardName
    case contextShowRestrict
    case contextShowReport
    case contextShowReply
    case contextShowPin
    case contextShowSaveMedia
    case contextShowMessageReplies
    case contextShowJson
    case disableScrollToNextChannel
    case disableScrollToNextTopic
    case disableChatSwipeOptions
    case disableGalleryCamera
    case disableGalleryCameraPreview
    case disableSendAsButton
    case disableSnapDeletionEffect
    case stickerTimestamp
    case hideRecordingButton
    case hideTabBar
    case showDC
    case showCreationDate
    case showRegDate
    case compactChatList
    case compactMessagePreview
    case compactFolderNames
    case allChatsHidden
    case defaultEmojisFirst
    case messageDoubleTapActionOutgoingEdit
    case wideChannelPosts
    case forceEmojiTab
    case forceBuiltInMic
    case secondsInMessages
    case hideChannelBottomButton
    case confirmCalls
    case swipeForVideoPIP
    case enableVoipTcp
    case nyStyleSnow
    case nyStyleLightning
    case tabBarSearchEnabled
    case videoControlsInFooter
    case hideAccountInNotifications
    // MARK: Swiftgram Mod
    case keepDeletedMessages
    case ignoreProtectedContent
    case ghostReadReceipts
    case ghostTyping
    case ghostOnlineStatus
    case stealthViewOnce
    case showDeletedBadge
    case saveEditHistory
    case bypassIOSRestrictions
    case hideSponsoredMessages
    case newLocalPremiumUI
    case nexgramDeletionAlerts
    case ghostModeAll
    case hideBlockedUsers
}

private enum SGOneFromManySetting: String {
    case nyStyle
    case bottomTabStyle
    case downloadSpeedBoost
    case allChatsTitleLengthOverride
//    case allChatsFolderPositionOverride
    case translationBackend
    case transcriptionBackend
    // MARK: Swiftgram Mod
    case deletedBadgeText
    case deletedBadgeColor
}

private enum SGSliderSetting: String {
    case accountColorsSaturation
    case outgoingPhotoQuality
    case stickerSize
}

private enum SGDisclosureLink: String {
    case contentSettings
    case languageSettings
    case localPhoneNumber
    case nexgramCollection
    case nexgramStatistics
    case nexgramLogo
    case resetLocalProfile
    case localAdvancedFeatures
    case localEmojiStatus
    case resetLocalEmojiStatus
    case localProfileColor
    case localNameColor
    case deletedMessagesLog // MARK: Swiftgram Mod
}

private struct PeerNameColorScreenState: Equatable {
    var updatedNameColor: PeerNameColor?
    var updatedBackgroundEmojiId: Int64?
}

private struct SGSettingsControllerState: Equatable {
    var searchQuery: String?
}

private typealias SGControllerEntry = SGItemListUIEntry<SGControllerSection, SGBoolSetting, SGSliderSetting, SGOneFromManySetting, SGDisclosureLink, AnyHashable>

private func SGControllerEntries(presentationData: PresentationData, callListSettings: CallListSettings, experimentalUISettings: ExperimentalUISettings, appConfiguration: AppConfiguration, nameColors: PeerNameColors, accountId: Int64, state: SGSettingsControllerState) -> [SGControllerEntry] {
    
    let lang = presentationData.strings.baseLanguageCode
    let strings = presentationData.strings
    var entries: [SGControllerEntry] = []
    
    let id = SGItemListCounter()
    
    entries.append(.searchInput(id: id.count, section: .search, title: NSAttributedString(string: "🔍"), text: state.searchQuery ?? "", placeholder: strings.Common_Search))
    
    
    // MARK: Swiftgram Mod
    entries.append(.header(id: id.count, section: .mod, text: i18n("Settings.Mod.Header", lang), badge: nil))
    let ru = lang.lowercased().hasPrefix("ru")
    entries.append(.header(id: id.count, section: .modGifts, text: ru ? "Подарки" : "Gifts", badge: nil))
    entries.append(.disclosure(id: id.count, section: .modGifts, link: .nexgramCollection, text: ru ? "NFT-подарки" : "NFT gifts"))
    entries.append(.disclosure(id: id.count, section: .modGifts, link: .nexgramCollection, text: ru ? "Коллекционные @имена" : "Collectible usernames"))
    entries.append(.header(id: id.count, section: .modPersonalization, text: ru ? "Персонализация" : "Personalization", badge: nil))
    entries.append(.disclosure(id: id.count, section: .modPersonalization, link: .localPhoneNumber, text: ru ? "Локальный номер +888" : "Local +888 number"))
    entries.append(.disclosure(id: id.count, section: .modPersonalization, link: .localNameColor, text: ru ? "Цвет имени" : "Name color"))
    entries.append(.disclosure(id: id.count, section: .modPersonalization, link: .localProfileColor, text: ru ? "Оформление профиля" : "Profile appearance"))
    entries.append(.disclosure(id: id.count, section: .modStatistics, link: .nexgramStatistics, text: ru ? "Личная статистика" : "Personal statistics"))
    entries.append(.disclosure(id: id.count, section: .modPersonalization, link: .nexgramLogo, text: i18n("Nexgram.Logo.Title", lang)))
    if SGSimpleSettings.shared.newLocalPremiumUI {
        entries.append(.disclosure(id: id.count, section: .modPersonalization, link: .resetLocalProfile, text: i18n("Nexgram.ResetLocalProfile.Title", lang)))
    } else {
        id.increment(1)
    }
    entries.append(.toggle(id: id.count, section: .modDeleted, settingName: .keepDeletedMessages, value: SGSimpleSettings.shared.keepDeletedMessages, text: i18n("Settings.Mod.KeepDeleted", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modDeleted, text: i18n("Settings.Mod.KeepDeleted.Notice", lang)))
    entries.append(.toggle(id: id.count, section: .modDeleted, settingName: .nexgramDeletionAlerts, value: SGSimpleSettings.shared.nexgramDeletionAlertsEnabled(accountId: accountId), text: i18n("Nexgram.DeletionAlerts.Title", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modDeleted, text: i18n("Nexgram.DeletionAlerts.Notice", lang)))
    entries.append(.disclosure(id: id.count, section: .modDeleted, link: .deletedMessagesLog, text: i18n("DeletedLog.Title", lang)))
    entries.append(.toggle(id: id.count, section: .modContent, settingName: .ignoreProtectedContent, value: SGSimpleSettings.shared.ignoreProtectedContent, text: i18n("Settings.Mod.IgnoreProtected", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modContent, text: i18n("Settings.Mod.IgnoreProtected.Notice", lang)))
    entries.append(.toggle(id: id.count, section: .modContent, settingName: .stealthViewOnce, value: SGSimpleSettings.shared.stealthViewOnce, text: i18n("Settings.Mod.StealthViewOnce", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modContent, text: i18n("Settings.Mod.StealthViewOnce.Notice", lang)))
    entries.append(.toggle(id: id.count, section: .modContent, settingName: .showDeletedBadge, value: SGSimpleSettings.shared.showDeletedBadge, text: i18n("Settings.Mod.DeletedBadge", lang), enabled: true))
    entries.append(.oneFromManySelector(id: id.count, section: .modContent, settingName: .deletedBadgeText, text: i18n("Settings.Mod.DeletedBadge.Label", lang), value: i18n("Settings.Mod.DeletedBadge.Label.\(SGSimpleSettings.shared.deletedBadgeText)", lang), enabled: SGSimpleSettings.shared.showDeletedBadge))
    entries.append(.oneFromManySelector(id: id.count, section: .modContent, settingName: .deletedBadgeColor, text: i18n("Settings.Mod.DeletedBadge.Color", lang), value: i18n("Settings.Mod.DeletedBadge.Color.\(SGSimpleSettings.shared.deletedBadgeColor)", lang), enabled: SGSimpleSettings.shared.showDeletedBadge))
    entries.append(.toggle(id: id.count, section: .modContent, settingName: .saveEditHistory, value: SGSimpleSettings.shared.saveEditHistory, text: i18n("Settings.Mod.EditHistory", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modContent, text: i18n("Settings.Mod.EditHistory.Notice", lang)))
    entries.append(.toggle(id: id.count, section: .modContent, settingName: .bypassIOSRestrictions, value: SGSimpleSettings.shared.bypassIOSRestrictions, text: i18n("Settings.Mod.BypassRestrictions", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modContent, text: i18n("Settings.Mod.BypassRestrictions.Notice", lang)))
    entries.append(.toggle(id: id.count, section: .modContent, settingName: .hideSponsoredMessages, value: SGSimpleSettings.shared.hideSponsoredMessages, text: i18n("Settings.Mod.HideSponsored", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modContent, text: i18n("Settings.Mod.HideSponsored.Notice", lang)))
    entries.append(.toggle(id: id.count, section: .modContent, settingName: .hideBlockedUsers, value: SGSimpleSettings.shared.hideBlockedUsers, text: i18n("Settings.Mod.HideBlocked", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modContent, text: i18n("Settings.Mod.HideBlocked.Notice", lang)))
    entries.append(.toggle(id: id.count, section: .modPremium, settingName: .newLocalPremiumUI, value: SGSimpleSettings.shared.newLocalPremiumUI, text: i18n("Settings.Mod.LocalPremiumUI", lang), enabled: true))
    entries.append(.notice(id: id.count, section: .modPremium, text: i18n("Settings.Mod.LocalPremiumUI.Notice", lang)))
    
    return filterSGItemListUIEntrires(entries: entries, by: state.searchQuery)
}

public func sgSettingsController(context: AccountContext/*, focusOnItemTag: Int? = nil*/) -> ViewController {
    var presentControllerImpl: ((ViewController, ViewControllerPresentationArguments?) -> Void)?
    var pushControllerImpl: ((ViewController) -> Void)?
    var presentLocalPhoneInput: (() -> Void)?
    var presentNexgramCollection: (() -> Void)?
    var presentNexgramLogo: (() -> Void)?
//    var getRootControllerImpl: (() -> UIViewController?)?
//    var getNavigationControllerImpl: (() -> NavigationController?)?
    var askForRestart: (() -> Void)?
    
    let initialState = SGSettingsControllerState()
    let statePromise = ValuePromise(initialState, ignoreRepeated: true)
    let stateValue = Atomic(value: initialState)
    let updateState: ((SGSettingsControllerState) -> SGSettingsControllerState) -> Void = { f in
        statePromise.set(stateValue.modify { f($0) })
    }
    
//    let sliderPromise = ValuePromise(SGSimpleSettings.shared.accountColorsSaturation, ignoreRepeated: true)
//    let sliderStateValue = Atomic(value: SGSimpleSettings.shared.accountColorsSaturation)
//    let _: ((Int32) -> Int32) -> Void = { f in
//        sliderPromise.set(sliderStateValue.modify( {f($0)}))
//    }
    
    let simplePromise = ValuePromise(true, ignoreRepeated: false)
    
    let arguments = SGItemListArguments<SGBoolSetting, SGSliderSetting, SGOneFromManySetting, SGDisclosureLink, AnyHashable>(
        context: context,
        /*updatePeerColor: { color in
          updateState { state in
              var updatedState = state
              updatedState.updatedNameColor = color
              return updatedState
          }
        },*/ setBoolValue: { setting, value in
        switch setting {
        case .hidePhoneInSettings:
            SGSimpleSettings.shared.hidePhoneInSettings = value
            askForRestart?()
        case .showTabNames:
            SGSimpleSettings.shared.showTabNames = value
            askForRestart?()
        case .showContactsTab:
            let _ = (
                updateCallListSettingsInteractively(
                    accountManager: context.sharedContext.accountManager, { $0.withUpdatedShowContactsTab(value) }
                )
            ).start()
        case .showCallsTab:
            let _ = (
                updateCallListSettingsInteractively(
                    accountManager: context.sharedContext.accountManager, { $0.withUpdatedShowTab(value) }
                )
            ).start()
        case .tabBarSearchEnabled:
            SGSimpleSettings.shared.tabBarSearchEnabled = value
        case .wideTabBar:
            SGSimpleSettings.shared.wideTabBar = value
            askForRestart?()
        case .foldersAtBottom:
            let _ = (
                updateExperimentalUISettingsInteractively(accountManager: context.sharedContext.accountManager, { settings in
                        var settings = settings
                        settings.foldersTabAtBottom = value
                        return settings
                    }
                )
            ).start()
        case .startTelescopeWithRearCam:
            SGSimpleSettings.shared.startTelescopeWithRearCam = value
        case .hideStories:
            SGSimpleSettings.shared.hideStories = value
        case .showProfileId:
            SGSimpleSettings.shared.showProfileId = value
        case .warnOnStoriesOpen:
            SGSimpleSettings.shared.warnOnStoriesOpen = value
        case .sendWithReturnKey:
            SGSimpleSettings.shared.sendWithReturnKey = value
        case .rememberLastFolder:
            SGSimpleSettings.shared.rememberLastFolder = value
        case .sendLargePhotos:
            SGSimpleSettings.shared.sendLargePhotos = value
        case .storyStealthMode:
            SGSimpleSettings.shared.storyStealthMode = value
            simplePromise.set(true) // MARK: Swiftgram Mod — refresh the Ghost Mode master toggle
        case .disableSwipeToRecordStory:
            SGSimpleSettings.shared.disableSwipeToRecordStory = value
        case .quickTranslateButton:
            SGSimpleSettings.shared.quickTranslateButton = value
        case .uploadSpeedBoost:
            SGSimpleSettings.shared.uploadSpeedBoost = value
        case .hideReactions:
            SGSimpleSettings.shared.hideReactions = value
        case .showRepostToStory:
            SGSimpleSettings.shared.showRepostToStoryV2 = value
        case .contextShowSelectFromUser:
            SGSimpleSettings.shared.contextShowSelectFromUser = value
        case .contextShowSaveToCloud:
            SGSimpleSettings.shared.contextShowSaveToCloud = value
        case .contextShowRestrict:
            SGSimpleSettings.shared.contextShowRestrict = value
        case .contextShowHideForwardName:
            SGSimpleSettings.shared.contextShowHideForwardName = value
        case .disableScrollToNextChannel:
            SGSimpleSettings.shared.disableScrollToNextChannel = !value
        case .disableScrollToNextTopic:
            SGSimpleSettings.shared.disableScrollToNextTopic = !value
        case .disableChatSwipeOptions:
            SGSimpleSettings.shared.disableChatSwipeOptions = !value
            simplePromise.set(true) // Trigger update for 'enabled' field of other toggles
            askForRestart?()
        case .disableDeleteChatSwipeOption:
            SGSimpleSettings.shared.disableDeleteChatSwipeOption = !value
            askForRestart?()
        case .disableGalleryCamera:
            SGSimpleSettings.shared.disableGalleryCamera = !value
            simplePromise.set(true)
        case .disableGalleryCameraPreview:
            SGSimpleSettings.shared.disableGalleryCameraPreview = !value
        case .disableSendAsButton:
            SGSimpleSettings.shared.disableSendAsButton = !value
        case .disableSnapDeletionEffect:
            SGSimpleSettings.shared.disableSnapDeletionEffect = !value
        case .contextShowReport:
            SGSimpleSettings.shared.contextShowReport = value
        case .contextShowReply:
            SGSimpleSettings.shared.contextShowReply = value
        case .contextShowPin:
            SGSimpleSettings.shared.contextShowPin = value
        case .contextShowSaveMedia:
            SGSimpleSettings.shared.contextShowSaveMedia = value
        case .contextShowMessageReplies:
            SGSimpleSettings.shared.contextShowMessageReplies = value
        case .stickerTimestamp:
            SGSimpleSettings.shared.stickerTimestamp = value
        case .contextShowJson:
            SGSimpleSettings.shared.contextShowJson = value
        case .hideRecordingButton:
            SGSimpleSettings.shared.hideRecordingButton = !value
        case .hideTabBar:
            SGSimpleSettings.shared.hideTabBar = value
            simplePromise.set(true) // Trigger update for 'enabled' field of other toggles
            askForRestart?()
        case .showDC:
            SGSimpleSettings.shared.showDC = value
        case .showCreationDate:
            SGSimpleSettings.shared.showCreationDate = value
        case .showRegDate:
            SGSimpleSettings.shared.showRegDate = value
        case .compactChatList:
            SGSimpleSettings.shared.compactChatList = value
            askForRestart?()
        case .compactMessagePreview:
            SGSimpleSettings.shared.chatListLines = value ? SGSimpleSettings.ChatListLines.one.rawValue : SGSimpleSettings.ChatListLines.three.rawValue
            askForRestart?()
        case .compactFolderNames:
            SGSimpleSettings.shared.compactFolderNames = value
            askForRestart?()
        case .allChatsHidden:
            SGSimpleSettings.shared.allChatsHidden = value
            askForRestart?()
        case .defaultEmojisFirst:
            SGSimpleSettings.shared.defaultEmojisFirst = value
        case .messageDoubleTapActionOutgoingEdit:
            SGSimpleSettings.shared.messageDoubleTapActionOutgoing = value ? SGSimpleSettings.MessageDoubleTapAction.edit.rawValue : SGSimpleSettings.MessageDoubleTapAction.default.rawValue
        case .wideChannelPosts:
            SGSimpleSettings.shared.wideChannelPosts = value
        case .forceEmojiTab:
            SGSimpleSettings.shared.forceEmojiTab = value
        case .forceBuiltInMic:
            SGSimpleSettings.shared.forceBuiltInMic = value
        case .hideChannelBottomButton:
            SGSimpleSettings.shared.hideChannelBottomButton = !value
        case .secondsInMessages:
            SGSimpleSettings.shared.secondsInMessages = value
        case .confirmCalls:
            SGSimpleSettings.shared.confirmCalls = value
        case .swipeForVideoPIP:
            SGSimpleSettings.shared.videoPIPSwipeDirection = value ? SGSimpleSettings.VideoPIPSwipeDirection.up.rawValue : SGSimpleSettings.VideoPIPSwipeDirection.none.rawValue
        case .enableVoipTcp:
            let _ = (
                updateExperimentalUISettingsInteractively(accountManager: context.sharedContext.accountManager, { settings in
                        var settings = settings
                        settings.enableVoipTcp = value
                        return settings
                    }
                )
            ).start()
        case .nyStyleSnow:
            SGSimpleSettings.shared.nyStyle = value ? SGSimpleSettings.NYStyle.snow.rawValue : SGSimpleSettings.NYStyle.default.rawValue
            simplePromise.set(true) // Trigger update for 'enabled' field of other toggles
        case .nyStyleLightning:
            SGSimpleSettings.shared.nyStyle = value ? SGSimpleSettings.NYStyle.lightning.rawValue : SGSimpleSettings.NYStyle.default.rawValue
            simplePromise.set(true) // Trigger update for 'enabled' field of other toggles
        case .videoControlsInFooter:
            SGSimpleSettings.shared.videoControlsInFooter = value
        case .hideAccountInNotifications:
            SGSimpleSettings.shared.hideAccountInNotifications = value
            SGSimpleSettings.shared.synchronizeShared()
        // MARK: Swiftgram Mod
        case .keepDeletedMessages:
            SGSimpleSettings.shared.keepDeletedMessages = value
        case .nexgramDeletionAlerts:
            SGSimpleSettings.shared.setNexgramDeletionAlertsEnabled(value, accountId: context.account.peerId.toInt64())
            simplePromise.set(true)
        case .ignoreProtectedContent:
            SGSimpleSettings.shared.ignoreProtectedContent = value
            simplePromise.set(true)
        case .stealthViewOnce:
            SGSimpleSettings.shared.stealthViewOnce = value
            SGSimpleSettings.shared.synchronizeShared()
            simplePromise.set(true)
        case .showDeletedBadge:
            SGSimpleSettings.shared.showDeletedBadge = value
            SGSimpleSettings.shared.synchronizeShared()
        case .ghostReadReceipts:
            SGSimpleSettings.shared.ghostReadReceipts = value
            SGSimpleSettings.shared.synchronizeShared()
            simplePromise.set(true) // Refresh the Ghost Mode master toggle
        case .ghostTyping:
            SGSimpleSettings.shared.ghostTyping = value
            SGSimpleSettings.shared.synchronizeShared()
            simplePromise.set(true) // Refresh the Ghost Mode master toggle
        case .ghostOnlineStatus:
            SGSimpleSettings.shared.ghostOnlineStatus = value
            SGSimpleSettings.shared.synchronizeShared()
            simplePromise.set(true) // Refresh the Ghost Mode master toggle
        case .saveEditHistory:
            SGSimpleSettings.shared.saveEditHistory = value
        case .bypassIOSRestrictions:
            SGSimpleSettings.shared.bypassIOSRestrictions = value
        case .hideSponsoredMessages:
            SGSimpleSettings.shared.hideSponsoredMessages = value
        case .newLocalPremiumUI:
            SGSimpleSettings.shared.newLocalPremiumUI = value
            SGSimpleSettings.shared.synchronizeShared()
            simplePromise.set(true)
        case .hideBlockedUsers:
            SGSimpleSettings.shared.hideBlockedUsers = value
        case .ghostModeAll:
            SGSimpleSettings.shared.ghostReadReceipts = value
            SGSimpleSettings.shared.ghostTyping = value
            SGSimpleSettings.shared.ghostOnlineStatus = value
            SGSimpleSettings.shared.storyStealthMode = value
            SGSimpleSettings.shared.stealthViewOnce = value
            // The base screenshot interception is coupled to unrestricted saving.
            SGSimpleSettings.shared.ignoreProtectedContent = value
            SGSimpleSettings.shared.synchronizeShared()
            simplePromise.set(true) // Refresh the individual ghost toggles
        }
    }, updateSliderValue: { setting, value in
        switch (setting) {
            case .accountColorsSaturation:
                if SGSimpleSettings.shared.accountColorsSaturation != value {
                    SGSimpleSettings.shared.accountColorsSaturation = value
                    simplePromise.set(true)
                }
            case .outgoingPhotoQuality:
                if SGSimpleSettings.shared.outgoingPhotoQuality != value {
                    SGSimpleSettings.shared.outgoingPhotoQuality = value
                    simplePromise.set(true)
                }
            case .stickerSize:
                if SGSimpleSettings.shared.stickerSize != value {
                    SGSimpleSettings.shared.stickerSize = value
                    simplePromise.set(true)
                }
        }

    }, setOneFromManyValue: { setting in
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let actionSheet = ActionSheetController(presentationData: presentationData)
        var items: [ActionSheetItem] = []
        
        switch (setting) {
            case .downloadSpeedBoost:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.downloadSpeedBoost = value
                    
                    let enableDownloadX: Bool
                    switch (value) {
                        case SGSimpleSettings.DownloadSpeedBoostValues.none.rawValue:
                            enableDownloadX = false
                        default:
                            enableDownloadX = true
                    }
                    
                    // Updating controller
                    simplePromise.set(true)

                    let _ = updateNetworkSettingsInteractively(postbox: context.account.postbox, network: context.account.network, { settings in
                        var settings = settings
                        settings.useExperimentalDownload = enableDownloadX
                        return settings
                    }).start(completed: {
                        Queue.mainQueue().async {
                            askForRestart?()
                        }
                    })
                }

                for value in SGSimpleSettings.DownloadSpeedBoostValues.allCases {
                    items.append(ActionSheetButtonItem(title: i18n("Settings.DownloadsBoost.\(value.rawValue)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value.rawValue)
                    }))
                }
            case .bottomTabStyle:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.bottomTabStyle = value
                    simplePromise.set(true)
                }

                for value in SGSimpleSettings.BottomTabStyleValues.allCases {
                    items.append(ActionSheetButtonItem(title: i18n("Settings.Folders.BottomTabStyle.\(value.rawValue)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value.rawValue)
                    }))
                }
            case .allChatsTitleLengthOverride:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.allChatsTitleLengthOverride = value
                    simplePromise.set(true)
                }

                for value in SGSimpleSettings.AllChatsTitleLengthOverride.allCases {
                    let title: String
                    switch (value) {
                        case SGSimpleSettings.AllChatsTitleLengthOverride.short:
                            title = "\"\(presentationData.strings.ChatList_Tabs_All)\""
                        case SGSimpleSettings.AllChatsTitleLengthOverride.long:
                            title = "\"\(presentationData.strings.ChatList_Tabs_AllChats)\""
                        default:
                            title = i18n("Settings.Folders.AllChatsTitle.none", presentationData.strings.baseLanguageCode)
                    }
                    items.append(ActionSheetButtonItem(title: title, color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value.rawValue)
                    }))
                }
//        case .allChatsFolderPositionOverride:
//            let setAction: (String) -> Void = { value in
//                SGSimpleSettings.shared.allChatsFolderPositionOverride = value
//                simplePromise.set(true)
//            }
//
//            for value in SGSimpleSettings.AllChatsFolderPositionOverride.allCases {
//                items.append(ActionSheetButtonItem(title: i18n("Settings.Folders.AllChatsTitle.\(value)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
//                    actionSheet?.dismissAnimated()
//                    setAction(value.rawValue)
//                }))
//            }
            case .translationBackend:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.translationBackend = value
                    simplePromise.set(true)
                }

                for value in SGSimpleSettings.TranslationBackend.allCases {
                    if value == .system {
                        if #available(iOS 18.0, *) {
                        } else {
                            continue // System translation is not available on iOS 17 and below
                        }
                    }
                    items.append(ActionSheetButtonItem(title: i18n("Settings.Translation.Backend.\(value.rawValue)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value.rawValue)
                    }))
                }
            case .transcriptionBackend:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.transcriptionBackend = value
                    simplePromise.set(true)
                }

                for value in SGSimpleSettings.TranscriptionBackend.allCases {
                    if #available(iOS 13.0, *) {
                    } else {
                        if value == .apple {
                            continue // Apple recognition is not available on iOS 12
                        }
                    }
                    items.append(ActionSheetButtonItem(title: i18n("Settings.Transcription.Backend.\(value.rawValue)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value.rawValue)
                    }))
                }
            case .nyStyle:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.nyStyle = value
                    simplePromise.set(true)
                }

                for value in SGSimpleSettings.NYStyle.allCases {
                    items.append(ActionSheetButtonItem(title: i18n("Settings.NY.Style.\(value.rawValue)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value.rawValue)
                    }))
                }
            // MARK: Swiftgram Mod
            case .deletedBadgeText:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.deletedBadgeText = value
                    simplePromise.set(true)
                }

                for value in ["deleted", "unsent", "removed", "voided"] {
                    items.append(ActionSheetButtonItem(title: i18n("Settings.Mod.DeletedBadge.Label.\(value)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value)
                    }))
                }
            case .deletedBadgeColor:
                let setAction: (String) -> Void = { value in
                    SGSimpleSettings.shared.deletedBadgeColor = value
                    simplePromise.set(true)
                }

                for value in ["red", "orange", "green", "gray", "none"] {
                    items.append(ActionSheetButtonItem(title: i18n("Settings.Mod.DeletedBadge.Color.\(value)", presentationData.strings.baseLanguageCode), color: .accent, action: { [weak actionSheet] in
                        actionSheet?.dismissAnimated()
                        setAction(value)
                    }))
                }
        }
        
        actionSheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
            ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak actionSheet] in
                actionSheet?.dismissAnimated()
            })
        ])])
        presentControllerImpl?(actionSheet, ViewControllerPresentationArguments(presentationAnimation: .modalSheet))
    }, openDisclosureLink: { [weak context] link in
        guard let context else {
            return
        }
        switch (link) {
            case .languageSettings:
                pushControllerImpl?(context.sharedContext.makeLocalizationListController(context: context))
            // MARK: Swiftgram Mod
            case .nexgramCollection:
                presentNexgramCollection?()
            case .nexgramStatistics:
                pushControllerImpl?(nexgramLocalStatisticsController(context: context))
            case .nexgramLogo:
                presentNexgramLogo?()
            case .localPhoneNumber:
                guard SGSimpleSettings.shared.newLocalPremiumUI else { return }
                presentLocalPhoneInput?()
            case .resetLocalProfile:
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                let lang = presentationData.strings.baseLanguageCode
                let accountId = context.account.peerId.toInt64()
                presentControllerImpl?(textAlertController(context: context, title: i18n("Nexgram.ResetLocalProfile.Title", lang), text: i18n("Nexgram.ResetLocalProfile.Confirm", lang), actions: [
                    TextAlertAction(type: .genericAction, title: presentationData.strings.Common_Cancel, action: {}),
                    TextAlertAction(type: .destructiveAction, title: i18n("Nexgram.ResetLocalProfile.Action", lang), action: {
                        SGSimpleSettings.shared.resetNexgramLocalProfile(accountId: accountId)
                        simplePromise.set(true)
                    })
                ]), nil)
            case .deletedMessagesLog:
                pushControllerImpl?(sgDeletedMessagesLogController(context: context))
            case .localAdvancedFeatures:
                break // Pro entry is hidden; underlying settings and data remain intact.
            case .resetLocalEmojiStatus:
                guard SGSimpleSettings.shared.newLocalPremiumUI else { return }
                SGSimpleSettings.shared.setLocalEmojiStatus(nil, accountId: context.account.peerId.toInt64())
                simplePromise.set(true)
            case .localEmojiStatus:
                // Disabled until a picker can guarantee fully offline asset access.
                break
            case .localProfileColor, .localNameColor:
                guard SGSimpleSettings.shared.newLocalPremiumUI else { return }
                let isNameColor = link == .localNameColor
                let presentationData = context.sharedContext.currentPresentationData.with { $0 }
                let lang = presentationData.strings.baseLanguageCode
                let sheet = ActionSheetController(presentationData: presentationData)
                let accountId = context.account.peerId.toInt64()
                var items: [ActionSheetItem] = []
                let keys = ["red", "orange", "violet", "green", "cyan", "blue", "pink"]
                for (index, key) in keys.enumerated() {
                    items.append(ActionSheetButtonItem(title: i18n("Nexgram.LocalAppearance.Color.\(key)", lang), color: .accent, action: { [weak sheet] in
                        sheet?.dismissAnimated()
                        guard SGSimpleSettings.shared.newLocalPremiumUI else { return }
                        if isNameColor {
                            SGSimpleSettings.shared.setLocalNameColor(Int32(index), accountId: accountId)
                        } else {
                            SGSimpleSettings.shared.setLocalProfileColor(Int32(index), accountId: accountId)
                        }
                        simplePromise.set(true)
                    }))
                }
                items.append(ActionSheetButtonItem(title: i18n(isNameColor ? "Nexgram.LocalAppearance.ResetNameColor" : "Nexgram.LocalAppearance.ResetColor", lang), color: .destructive, action: { [weak sheet] in
                    sheet?.dismissAnimated()
                    if isNameColor {
                        SGSimpleSettings.shared.setLocalNameColor(nil, accountId: accountId)
                    } else {
                        SGSimpleSettings.shared.setLocalProfileColor(nil, accountId: accountId)
                    }
                    simplePromise.set(true)
                }))
                sheet.setItemGroups([ActionSheetItemGroup(items: items), ActionSheetItemGroup(items: [
                    ActionSheetButtonItem(title: presentationData.strings.Common_Cancel, color: .accent, font: .bold, action: { [weak sheet] in sheet?.dismissAnimated() })
                ])])
                presentControllerImpl?(sheet, ViewControllerPresentationArguments(presentationAnimation: .modalSheet))
            case .contentSettings:
                let _ = (getSGSettingsURL(context: context) |> deliverOnMainQueue).start(next: { [weak context] url in
                    guard let strongContext = context else {
                        return
                    }
                    strongContext.sharedContext.applicationBindings.openUrl(url)
                })
        }
    }, searchInput: { searchQuery in
        updateState { state in
            var updatedState = state
            updatedState.searchQuery = searchQuery
            return updatedState
        }
    })
    
    let sharedData = context.sharedContext.accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.callListSettings, ApplicationSpecificSharedDataKeys.experimentalUISettings])
    let preferences = context.engine.data.subscribe(TelegramEngine.EngineData.Item.Configuration.App())
    let updatedContentSettingsConfiguration = contentSettingsConfiguration(network: context.account.network)
    |> map(Optional.init)
    let contentSettingsConfiguration = Promise<ContentSettingsConfiguration?>()
    contentSettingsConfiguration.set(.single(nil)
    |> then(updatedContentSettingsConfiguration))
    
    let signal = combineLatest(simplePromise.get(), /*sliderPromise.get(),*/ statePromise.get(), context.sharedContext.presentationData, sharedData, preferences, contentSettingsConfiguration.get(),
        context.engine.accountData.observeAvailableColorOptions(scope: .replies),
        context.engine.accountData.observeAvailableColorOptions(scope: .profile)
    )
    |> map { _, /*sliderValue,*/ state, presentationData, sharedData, appConfiguration, contentSettingsConfiguration, availableReplyColors, availableProfileColors ->  (ItemListControllerState, (ItemListNodeState, Any)) in
        
        let callListSettings: CallListSettings = sharedData.entries[ApplicationSpecificSharedDataKeys.callListSettings]?.get(CallListSettings.self) ?? CallListSettings.defaultSettings
        let experimentalUISettings: ExperimentalUISettings = sharedData.entries[ApplicationSpecificSharedDataKeys.experimentalUISettings]?.get(ExperimentalUISettings.self) ?? ExperimentalUISettings.defaultSettings
        
        let entries = SGControllerEntries(presentationData: presentationData, callListSettings: callListSettings, experimentalUISettings: experimentalUISettings, appConfiguration: appConfiguration, nameColors: PeerNameColors.with(availableReplyColors: availableReplyColors, availableProfileColors: availableProfileColors), accountId: context.account.peerId.toInt64(), state: state)
        
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text("Nexgram"), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        
        // TODO(swiftgram): focusOnItemTag support
        /* var index = 0
        var scrollToItem: ListViewScrollToItem?
         if let focusOnItemTag = focusOnItemTag {
            for entry in entries {
                if entry.tag?.isEqual(to: focusOnItemTag) ?? false {
                    scrollToItem = ListViewScrollToItem(index: index, position: .top(0.0), animated: false, curve: .Default(duration: 0.0), directionHint: .Up)
                }
                index += 1
            }
        } */
        
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: entries, style: .blocks, ensureVisibleItemTag: /*focusOnItemTag*/ nil, initialScrollToItem: nil /* scrollToItem*/ )
        
        return (controllerState, (listState, arguments))
    }
    
    let controller = ItemListController(context: context, state: signal)
    let updateNexgramHeader: () -> Void = { [weak controller] in
        guard let controller else { return }
        let imageView = UIImageView(image: nexgramInternalLogo(size: 25.0))
        imageView.contentMode = .scaleAspectFit
        imageView.widthAnchor.constraint(equalToConstant: 25.0).isActive = true
        imageView.heightAnchor.constraint(equalToConstant: 25.0).isActive = true
        let title = UILabel()
        title.text = "Nexgram"
        title.font = .systemFont(ofSize: 17.0, weight: .semibold)
        let header = UIStackView(arrangedSubviews: [imageView, title])
        header.axis = .horizontal
        header.alignment = .center
        header.spacing = 7.0
        controller.navigationItem.titleView = header
    }
    controller.afterTransactionCompleted = { updateNexgramHeader() }
    controller.didAppear = { _ in updateNexgramHeader() }
    presentNexgramLogo = { [weak controller, weak context] in
        guard let controller, let context else { return }
        let russian = context.sharedContext.currentPresentationData.with { $0 }.strings.baseLanguageCode.lowercased().hasPrefix("ru")
        controller.present(UINavigationController(rootViewController: NexgramLogoPicker(russian: russian, selected: { updateNexgramHeader() })), animated: true)
    }
    presentNexgramCollection = { [weak controller, weak context] in
        guard let controller, let context else { return }
        controller.present(UINavigationController(rootViewController: NexgramCollectionController(context: context)), animated: true)
    }
    presentLocalPhoneInput = { [weak controller, weak context] in
        guard let controller, let context else { return }
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        let lang = presentationData.strings.baseLanguageCode
        let accountId = context.account.peerId.toInt64()
        let alert = UIAlertController(title: i18n("Nexgram.LocalPhone.Title", lang), message: i18n("Nexgram.LocalPhone.Notice", lang), preferredStyle: .alert)
        alert.addTextField { field in
            field.keyboardType = .phonePad
            field.placeholder = "+888"
            field.text = SGSimpleSettings.shared.nexLocalPhone(accountId: accountId) ?? "+888"
        }
        alert.addAction(UIAlertAction(title: presentationData.strings.Common_Cancel, style: .cancel))
        alert.addAction(UIAlertAction(title: i18n("Nexgram.LocalPhone.Server", lang), style: .default, handler: { _ in
            SGSimpleSettings.shared.setNexLocalPhone(nil, accountId: accountId)
            simplePromise.set(true)
        }))
        alert.addAction(UIAlertAction(title: i18n("Nexgram.LocalPhone.Save", lang), style: .default, handler: { [weak alert, weak controller, weak context] _ in
            guard let controller, let context else { return }
            let value = alert?.textFields?.first?.text ?? ""
            if SGSimpleSettings.shared.setNexLocalPhone(value, accountId: accountId) {
                simplePromise.set(true)
            } else {
                let current = context.sharedContext.currentPresentationData.with { $0 }
                let error = UIAlertController(title: i18n("Nexgram.LocalPhone.InvalidTitle", current.strings.baseLanguageCode), message: i18n("Nexgram.LocalPhone.Invalid", current.strings.baseLanguageCode), preferredStyle: .alert)
                error.addAction(UIAlertAction(title: current.strings.Common_OK, style: .default))
                controller.present(error, animated: true)
            }
        }))
        controller.present(alert, animated: true)
    }
    presentControllerImpl = { [weak controller] c, a in
        controller?.present(c, in: .window(.root), with: a)
    }
    pushControllerImpl = { [weak controller] c in
        (controller?.navigationController as? NavigationController)?.pushViewController(c)
    }
//    getRootControllerImpl = { [weak controller] in
//        return controller?.view.window?.rootViewController
//    }
//    getNavigationControllerImpl = { [weak controller] in
//        return controller?.navigationController as? NavigationController
//    }
    askForRestart = { [weak context] in
        guard let context = context else {
            return
        }
        let presentationData = context.sharedContext.currentPresentationData.with { $0 }
        presentControllerImpl?(
            UndoOverlayController(
                presentationData: presentationData, 
                content: .info(title: nil, // i18n("Common.RestartRequired", presentationData.strings.baseLanguageCode),
                    text: i18n("Common.RestartRequired", presentationData.strings.baseLanguageCode),
                    timeout: nil,
                    customUndoText: i18n("Common.RestartNow", presentationData.strings.baseLanguageCode) //presentationData.strings.Common_Yes
                ),
                elevatedLayout: false,
                action: { action in if action == .undo { exit(0) }; return true }
            ),
            nil
        )
    }
    return controller

}
