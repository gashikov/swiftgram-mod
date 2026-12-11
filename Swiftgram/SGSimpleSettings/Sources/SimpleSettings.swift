import Foundation
import SGAppGroupIdentifier
import SGLogging

let APP_GROUP_IDENTIFIER = sgAppGroupIdentifier()

public class SGSimpleSettings {
    /// Reserved local-only profile palette identifier, not a Telegram color ID.
    /// In particular, zero remains a valid stored value and never means unset.
    public static let nexgramBlackProfileColor: Int32 = Int32.max
    
    public static let shared = SGSimpleSettings()
    
    private init() {
        setDefaultValues()
        migrate()
        preCacheValues()
    }
    
    private func setDefaultValues() {
        UserDefaults.standard.register(defaults: SGSimpleSettings.defaultValues)
        // Just in case group defaults will be nil
        UserDefaults.standard.register(defaults: SGSimpleSettings.groupDefaultValues)
        if let groupUserDefaults = UserDefaults(suiteName: APP_GROUP_IDENTIFIER) {
            groupUserDefaults.register(defaults: SGSimpleSettings.groupDefaultValues)
        }
    }
    
    private func migrate() {
        let showRepostToStoryMigrationKey = "migrated_\(Keys.showRepostToStory.rawValue)"
        if let groupUserDefaults = UserDefaults(suiteName: APP_GROUP_IDENTIFIER) {
            if !groupUserDefaults.bool(forKey: showRepostToStoryMigrationKey) {
                self.showRepostToStoryV2 = self.showRepostToStory
                groupUserDefaults.set(true, forKey: showRepostToStoryMigrationKey)
                SGLogger.shared.log("SGSimpleSettings", "Migrated showRepostToStory. \(self.showRepostToStory) -> \(self.showRepostToStoryV2)")
            }
        } else {
            SGLogger.shared.log("SGSimpleSettings", "Unable to migrate showRepostToStory. Shared UserDefaults suite is not available for '\(APP_GROUP_IDENTIFIER)'.")
        }

        let chatListLinesMigrationKey = "migrated_\(Keys.chatListLines.rawValue)"
        if !UserDefaults.standard.bool(forKey: chatListLinesMigrationKey) {
            let legacyCompactMessagePreviewKey = "compactMessagePreview"
            if UserDefaults.standard.object(forKey: legacyCompactMessagePreviewKey) != nil {
                if UserDefaults.standard.bool(forKey: legacyCompactMessagePreviewKey) {
                    self.chatListLines = ChatListLines.one.rawValue
                }
                UserDefaults.standard.removeObject(forKey: legacyCompactMessagePreviewKey)
                SGLogger.shared.log("SGSimpleSettings", "Migrated compactMessagePreview -> chatListLines. \(self.chatListLines)")
            }
            UserDefaults.standard.set(true, forKey: chatListLinesMigrationKey)
        }
    }
    
    private func preCacheValues() {
        // let dispatchGroup = DispatchGroup()

        let tasks = [
//            { let _ = self.allChatsFolderPositionOverride },
            { let _ = self.tabBarSearchEnabled },
            { let _ = self.allChatsHidden },
            { let _ = self.hideTabBar },
            { let _ = self.bottomTabStyle },
            { let _ = self.compactChatList },
            { let _ = self.chatListLines },
            { let _ = self.compactFolderNames },
            { let _ = self.disableSwipeToRecordStory },
            { let _ = self.rememberLastFolder },
            { let _ = self.quickTranslateButton },
            { let _ = self.stickerSize },
            { let _ = self.stickerTimestamp },
            { let _ = self.hideReactions },
            { let _ = self.disableGalleryCamera },
            { let _ = self.disableSendAsButton },
            { let _ = self.disableSnapDeletionEffect },
            { let _ = self.startTelescopeWithRearCam },
            { let _ = self.hideRecordingButton },
            { let _ = self.inputToolbar },
            { let _ = self.dismissedSGSuggestions },
            { let _ = self.customAppBadge }
        ]

        tasks.forEach { task in
            DispatchQueue.global(qos: .background).async(/*group: dispatchGroup*/) {
                task()
            }
        }

        // dispatchGroup.notify(queue: DispatchQueue.main) {}
    }
    
    public func synchronizeShared() {
        if let groupUserDefaults = UserDefaults(suiteName: APP_GROUP_IDENTIFIER) {
            groupUserDefaults.synchronize()
        }
    }
    
    public enum Keys: String, CaseIterable {
        case hidePhoneInSettings
        case showTabNames
        case startTelescopeWithRearCam
        case accountColorsSaturation
        case uploadSpeedBoost
        case downloadSpeedBoost
        case bottomTabStyle
        case rememberLastFolder
        case lastAccountFolders
        case ayuFolderColors
        case localDNSForProxyHost
        case sendLargePhotos
        case outgoingPhotoQuality
        case storyStealthMode
        case canUseStealthMode
        case disableSwipeToRecordStory
        case quickTranslateButton
        case outgoingLanguageTranslation
        case hideReactions
        case showRepostToStory
        case showRepostToStoryV2
        case contextShowSelectFromUser
        case contextShowSaveToCloud
        case contextShowRestrict
        // case contextShowBan
        case contextShowHideForwardName
        case contextShowReport
        case contextShowReply
        case contextShowPin
        case contextShowSaveMedia
        case contextShowMessageReplies
        case contextShowJson
        case disableScrollToNextChannel
        case disableScrollToNextTopic
        case disableChatSwipeOptions
        case disableDeleteChatSwipeOption
        case disableGalleryCamera
        case disableGalleryCameraPreview
        case disableSendAsButton
        case disableSnapDeletionEffect
        case stickerSize
        case stickerTimestamp
        case hideRecordingButton
        case hideTabBar
        case showDC
        case showCreationDate
        case showRegDate
        case regDateCache
        case compactChatList
        case chatListLines
        case compactFolderNames
        case allChatsTitleLengthOverride
//        case allChatsFolderPositionOverride
        case allChatsHidden
        case defaultEmojisFirst
        case messageDoubleTapActionOutgoing
        case wideChannelPosts
        case forceEmojiTab
        case forceBuiltInMic
        case secondsInMessages
        case hideChannelBottomButton
        case forceSystemSharing
        case confirmCalls
        case videoPIPSwipeDirection
        case legacyNotificationsFix
        case messageFilterKeywords
        case inputToolbar
        case pinnedMessageNotifications
        case mentionsAndRepliesNotifications
        case primaryUserId
        case status
        case dismissedSGSuggestions
        case duckyAppIconAvailable
        case transcriptionBackend
        case translationBackend
        case translatorLogsExpiration
        case customAppBadge
        case canUseNY
        case nyStyle
        case wideTabBar
        case tabBarSearchEnabled
        case hideStories
        case warnOnStoriesOpen
        case showProfileId
        case sendWithReturnKey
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
        case deletedBadgeText
        case deletedBadgeColor
        case saveEditHistory
        case bypassIOSRestrictions
        case hideSponsoredMessages
        case newLocalPremiumUI
        case hideBlockedUsers
    }
    
    public enum DownloadSpeedBoostValues: String, CaseIterable {
        case none
        case medium
        case maximum
    }
    
    public enum BottomTabStyleValues: String, CaseIterable {
        case telegram
        case ios
    }
    
    public enum AllChatsTitleLengthOverride: String, CaseIterable {
        case none
        case short
        case long
    }
    
    public enum AllChatsFolderPositionOverride: String, CaseIterable {
        case none
        case last
        case hidden
    }

    public enum ChatListLines: String, CaseIterable {
        case three = "3"
        case two = "2"
        case one = "1"

        public static let defaultValue: ChatListLines = .three
    }
    
    public enum MessageDoubleTapAction: String, CaseIterable {
        case `default`
        case none
        case edit
    }
    
    public enum VideoPIPSwipeDirection: String, CaseIterable {
        case up
        case down
        case none
    }

    public enum TranscriptionBackend: String, CaseIterable {
        case `default`
        case apple
    }

    public enum TranslationBackend: String, CaseIterable {
        case `default`
        case gtranslate
        case system
        // Make sure to update TranslationConfiguration
    }
        
    public enum PinnedMessageNotificationsSettings: String, CaseIterable {
        case `default`
        case silenced
        case disabled
    }
    
    public enum MentionsAndRepliesNotificationsSettings: String, CaseIterable {
        case `default`
        case silenced
        case disabled
    }

    public enum NYStyle: String, CaseIterable {
        case `default`
        case snow
        case lightning
    }
    
    public static let defaultValues: [String: Any] = [
        Keys.hidePhoneInSettings.rawValue: true,
        Keys.showTabNames.rawValue: true,
        Keys.startTelescopeWithRearCam.rawValue: false,
        Keys.accountColorsSaturation.rawValue: 100,
        Keys.uploadSpeedBoost.rawValue: false,
        Keys.downloadSpeedBoost.rawValue: DownloadSpeedBoostValues.none.rawValue,
        Keys.rememberLastFolder.rawValue: false,
        Keys.bottomTabStyle.rawValue: BottomTabStyleValues.telegram.rawValue,
        Keys.lastAccountFolders.rawValue: [:],
        Keys.ayuFolderColors.rawValue: [:],
        Keys.localDNSForProxyHost.rawValue: false,
        Keys.sendLargePhotos.rawValue: false,
        Keys.outgoingPhotoQuality.rawValue: 70,
        Keys.storyStealthMode.rawValue: false,
        Keys.canUseStealthMode.rawValue: true,
        Keys.disableSwipeToRecordStory.rawValue: false,
        Keys.quickTranslateButton.rawValue: false,
        Keys.outgoingLanguageTranslation.rawValue: [:],
        Keys.hideReactions.rawValue: false,
        Keys.showRepostToStory.rawValue: true,
        Keys.contextShowSelectFromUser.rawValue: true,
        Keys.contextShowSaveToCloud.rawValue: true,
        Keys.contextShowRestrict.rawValue: true,
        // Keys.contextShowBan.rawValue: true,
        Keys.contextShowHideForwardName.rawValue: true,
        Keys.contextShowReport.rawValue: true,
        Keys.contextShowReply.rawValue: true,
        Keys.contextShowPin.rawValue: true,
        Keys.contextShowSaveMedia.rawValue: true,
        Keys.contextShowMessageReplies.rawValue: true,
        Keys.contextShowJson.rawValue: false,
        Keys.disableScrollToNextChannel.rawValue: false,
        Keys.disableScrollToNextTopic.rawValue: false,
        Keys.disableChatSwipeOptions.rawValue: false,
        Keys.disableDeleteChatSwipeOption.rawValue: false,
        Keys.disableGalleryCamera.rawValue: false,
        Keys.disableGalleryCameraPreview.rawValue: false,
        Keys.disableSendAsButton.rawValue: false,
        Keys.disableSnapDeletionEffect.rawValue: false,
        Keys.stickerSize.rawValue: 100,
        Keys.stickerTimestamp.rawValue: true,
        Keys.hideRecordingButton.rawValue: false,
        Keys.hideTabBar.rawValue: false,
        Keys.showDC.rawValue: false,
        Keys.showCreationDate.rawValue: true,
        Keys.showRegDate.rawValue: false,
        Keys.regDateCache.rawValue: [:],
        Keys.compactChatList.rawValue: false,
        Keys.chatListLines.rawValue: ChatListLines.defaultValue.rawValue,
        Keys.compactFolderNames.rawValue: false,
        Keys.allChatsTitleLengthOverride.rawValue: AllChatsTitleLengthOverride.none.rawValue,
//        Keys.allChatsFolderPositionOverride.rawValue: AllChatsFolderPositionOverride.none.rawValue
        Keys.allChatsHidden.rawValue: false,
        Keys.defaultEmojisFirst.rawValue: false,
        Keys.messageDoubleTapActionOutgoing.rawValue: MessageDoubleTapAction.default.rawValue,
        Keys.wideChannelPosts.rawValue: false,
        Keys.forceEmojiTab.rawValue: false,
        Keys.hideChannelBottomButton.rawValue: false,
        Keys.secondsInMessages.rawValue: false,
        Keys.forceSystemSharing.rawValue: false,
        Keys.confirmCalls.rawValue: true,
        Keys.videoPIPSwipeDirection.rawValue: VideoPIPSwipeDirection.up.rawValue,
        Keys.messageFilterKeywords.rawValue: [],
        Keys.inputToolbar.rawValue: false,
        Keys.primaryUserId.rawValue: "",
        Keys.dismissedSGSuggestions.rawValue: [],
        Keys.duckyAppIconAvailable.rawValue: true,
        Keys.transcriptionBackend.rawValue: TranscriptionBackend.default.rawValue,
        Keys.translationBackend.rawValue: TranslationBackend.default.rawValue,
        Keys.translatorLogsExpiration.rawValue: 0.0,
        Keys.customAppBadge.rawValue: "",
        Keys.canUseNY.rawValue: false,
        Keys.nyStyle.rawValue: NYStyle.default.rawValue,
        Keys.wideTabBar.rawValue: false,
        Keys.tabBarSearchEnabled.rawValue: true,
        Keys.hideStories.rawValue: false,
        Keys.warnOnStoriesOpen.rawValue: false,
        Keys.showProfileId.rawValue: true,
        Keys.sendWithReturnKey.rawValue: false,
        Keys.videoControlsInFooter.rawValue: false,
    ]
    
    public static let groupDefaultValues: [String: Any] = [
        Keys.legacyNotificationsFix.rawValue: false,
        Keys.pinnedMessageNotifications.rawValue: PinnedMessageNotificationsSettings.default.rawValue,
        Keys.mentionsAndRepliesNotifications.rawValue: MentionsAndRepliesNotificationsSettings.default.rawValue,
        // MARK: Swiftgram Mod — Pro unlocked
        Keys.status.rawValue: 2,
        // MARK: Swiftgram Mod — anti-revoke + unrestricted saving on by default
        Keys.keepDeletedMessages.rawValue: true,
        Keys.ignoreProtectedContent.rawValue: true,
        Keys.ghostReadReceipts.rawValue: false,
        Keys.ghostTyping.rawValue: false,
        Keys.ghostOnlineStatus.rawValue: false,
        Keys.stealthViewOnce.rawValue: true,
        Keys.showDeletedBadge.rawValue: true,
        Keys.deletedBadgeText.rawValue: "deleted",
        Keys.deletedBadgeColor.rawValue: "red",
        Keys.saveEditHistory.rawValue: true,
        Keys.bypassIOSRestrictions.rawValue: false,
        Keys.hideSponsoredMessages.rawValue: false,
        Keys.newLocalPremiumUI.rawValue: false,
        Keys.hideBlockedUsers.rawValue: true,
        Keys.showRepostToStoryV2.rawValue: true,
        Keys.hideAccountInNotifications.rawValue: false,
    ]
    
    @UserDefault(key: Keys.hidePhoneInSettings.rawValue)
    public var hidePhoneInSettings: Bool
    
    @UserDefault(key: Keys.showTabNames.rawValue)
    public var showTabNames: Bool
    
    @UserDefault(key: Keys.startTelescopeWithRearCam.rawValue)
    public var startTelescopeWithRearCam: Bool
    
    @UserDefault(key: Keys.accountColorsSaturation.rawValue)
    public var accountColorsSaturation: Int32
    
    @UserDefault(key: Keys.uploadSpeedBoost.rawValue)
    public var uploadSpeedBoost: Bool
    
    @UserDefault(key: Keys.downloadSpeedBoost.rawValue)
    public var downloadSpeedBoost: String
    
    @UserDefault(key: Keys.rememberLastFolder.rawValue)
    public var rememberLastFolder: Bool
    
    // Disabled while Telegram is migrating to Glass
    // @UserDefault(key: Keys.bottomTabStyle.rawValue)
    public var bottomTabStyle: String {
        set {}
        get {
            return BottomTabStyleValues.ios.rawValue
        }
    }
    
    public var lastAccountFolders = UserDefaultsBackedDictionary<String, Int32>(userDefaultsKey: Keys.lastAccountFolders.rawValue, threadSafe: false)

    // Local UI overrides only; never written to ChatListFilterData.
    public static let ayuFolderColorsChanged = Notification.Name("AyuFolderColorsChanged")
    public var ayuFolderColors = UserDefaultsBackedDictionary<String, Int32>(userDefaultsKey: Keys.ayuFolderColors.rawValue, threadSafe: false)
    public func ayuFolderColorKey(accountId: Int64, folderId: Int32) -> String {
        return "\(accountId):\(folderId)"
    }
    public func setAyuFolderColor(accountId: Int64, folderId: Int32, color: Int32?) {
        self.ayuFolderColors[self.ayuFolderColorKey(accountId: accountId, folderId: folderId)] = color
        NotificationCenter.default.post(name: SGSimpleSettings.ayuFolderColorsChanged, object: nil)
    }
    
    @UserDefault(key: Keys.localDNSForProxyHost.rawValue)
    public var localDNSForProxyHost: Bool
    
    @UserDefault(key: Keys.sendLargePhotos.rawValue)
    public var sendLargePhotos: Bool
    
    @UserDefault(key: Keys.outgoingPhotoQuality.rawValue)
    public var outgoingPhotoQuality: Int32

    @UserDefault(key: Keys.hideStories.rawValue)
    public var hideStories: Bool

    @UserDefault(key: Keys.warnOnStoriesOpen.rawValue)
    public var warnOnStoriesOpen: Bool
    
    @UserDefault(key: Keys.storyStealthMode.rawValue)
    public var storyStealthMode: Bool
    
    @UserDefault(key: Keys.canUseStealthMode.rawValue)
    public var canUseStealthMode: Bool    
    
    @UserDefault(key: Keys.disableSwipeToRecordStory.rawValue)
    public var disableSwipeToRecordStory: Bool   
    
    @UserDefault(key: Keys.quickTranslateButton.rawValue)
    public var quickTranslateButton: Bool
    
    public var outgoingLanguageTranslation = UserDefaultsBackedDictionary<String, String>(userDefaultsKey: Keys.outgoingLanguageTranslation.rawValue, threadSafe: false)
    
    @UserDefault(key: Keys.hideReactions.rawValue)
    public var hideReactions: Bool

    // @available(*, deprecated, message: "Use showRepostToStoryV2 instead")
    @UserDefault(key: Keys.showRepostToStory.rawValue)
    public var showRepostToStory: Bool

    @UserDefault(key: Keys.showRepostToStoryV2.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var showRepostToStoryV2: Bool

    @UserDefault(key: Keys.contextShowRestrict.rawValue)
    public var contextShowRestrict: Bool

    /*@UserDefault(key: Keys.contextShowBan.rawValue)
    public var contextShowBan: Bool*/

    @UserDefault(key: Keys.contextShowSelectFromUser.rawValue)
    public var contextShowSelectFromUser: Bool

    @UserDefault(key: Keys.contextShowSaveToCloud.rawValue)
    public var contextShowSaveToCloud: Bool

    @UserDefault(key: Keys.contextShowHideForwardName.rawValue)
    public var contextShowHideForwardName: Bool

    @UserDefault(key: Keys.contextShowReport.rawValue)
    public var contextShowReport: Bool

    @UserDefault(key: Keys.contextShowReply.rawValue)
    public var contextShowReply: Bool

    @UserDefault(key: Keys.contextShowPin.rawValue)
    public var contextShowPin: Bool

    @UserDefault(key: Keys.contextShowSaveMedia.rawValue)
    public var contextShowSaveMedia: Bool

    @UserDefault(key: Keys.contextShowMessageReplies.rawValue)
    public var contextShowMessageReplies: Bool
    
    @UserDefault(key: Keys.contextShowJson.rawValue)
    public var contextShowJson: Bool
    
    @UserDefault(key: Keys.disableScrollToNextChannel.rawValue)
    public var disableScrollToNextChannel: Bool

    @UserDefault(key: Keys.disableScrollToNextTopic.rawValue)
    public var disableScrollToNextTopic: Bool

    @UserDefault(key: Keys.disableChatSwipeOptions.rawValue)
    public var disableChatSwipeOptions: Bool

    @UserDefault(key: Keys.disableDeleteChatSwipeOption.rawValue)
    public var disableDeleteChatSwipeOption: Bool

    @UserDefault(key: Keys.disableGalleryCamera.rawValue)
    public var disableGalleryCamera: Bool

    @UserDefault(key: Keys.disableGalleryCameraPreview.rawValue)
    public var disableGalleryCameraPreview: Bool

    @UserDefault(key: Keys.disableSendAsButton.rawValue)
    public var disableSendAsButton: Bool

    @UserDefault(key: Keys.disableSnapDeletionEffect.rawValue)
    public var disableSnapDeletionEffect: Bool
    
    @UserDefault(key: Keys.stickerSize.rawValue)
    public var stickerSize: Int32
    
    @UserDefault(key: Keys.stickerTimestamp.rawValue)
    public var stickerTimestamp: Bool    

    @UserDefault(key: Keys.hideRecordingButton.rawValue)
    public var hideRecordingButton: Bool
    
    @UserDefault(key: Keys.hideTabBar.rawValue)
    public var hideTabBar: Bool

    @UserDefault(key: Keys.showProfileId.rawValue)
    public var showProfileId: Bool
    
    @UserDefault(key: Keys.showDC.rawValue)
    public var showDC: Bool
    
    @UserDefault(key: Keys.showCreationDate.rawValue)
    public var showCreationDate: Bool

    @UserDefault(key: Keys.showRegDate.rawValue)
    public var showRegDate: Bool

    public var regDateCache = UserDefaultsBackedDictionary<String, Data>(userDefaultsKey: Keys.regDateCache.rawValue, threadSafe: false)
    
    @UserDefault(key: Keys.compactChatList.rawValue)
    public var compactChatList: Bool

    @UserDefault(key: Keys.chatListLines.rawValue)
    public var chatListLines: String

    @UserDefault(key: Keys.compactFolderNames.rawValue)
    public var compactFolderNames: Bool
    
    @UserDefault(key: Keys.allChatsTitleLengthOverride.rawValue)
    public var allChatsTitleLengthOverride: String
//    
//    @UserDefault(key: Keys.allChatsFolderPositionOverride.rawValue)
//    public var allChatsFolderPositionOverride: String
    @UserDefault(key: Keys.allChatsHidden.rawValue)
    public var allChatsHidden: Bool

    @UserDefault(key: Keys.defaultEmojisFirst.rawValue)
    public var defaultEmojisFirst: Bool
    
    @UserDefault(key: Keys.messageDoubleTapActionOutgoing.rawValue)
    public var messageDoubleTapActionOutgoing: String
    
    @UserDefault(key: Keys.wideChannelPosts.rawValue)
    public var wideChannelPosts: Bool

    @UserDefault(key: Keys.forceEmojiTab.rawValue)
    public var forceEmojiTab: Bool
    
    @UserDefault(key: Keys.forceBuiltInMic.rawValue)
    public var forceBuiltInMic: Bool
    
    @UserDefault(key: Keys.secondsInMessages.rawValue)
    public var secondsInMessages: Bool
    
    @UserDefault(key: Keys.hideChannelBottomButton.rawValue)
    public var hideChannelBottomButton: Bool

    @UserDefault(key: Keys.forceSystemSharing.rawValue)
    public var forceSystemSharing: Bool

    @UserDefault(key: Keys.confirmCalls.rawValue)
    public var confirmCalls: Bool
    
    @UserDefault(key: Keys.videoPIPSwipeDirection.rawValue)
    public var videoPIPSwipeDirection: String

    @UserDefault(key: Keys.legacyNotificationsFix.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var legacyNotificationsFix: Bool
    
    @UserDefault(key: Keys.status.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var status: Int64

    public var ephemeralStatus: Int64 = 2 // MARK: Swiftgram Mod — Pro unlocked

    // MARK: Swiftgram Mod
    @UserDefault(key: Keys.keepDeletedMessages.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var keepDeletedMessages: Bool

    @UserDefault(key: Keys.ignoreProtectedContent.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var ignoreProtectedContent: Bool

    @UserDefault(key: Keys.ghostReadReceipts.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var ghostReadReceipts: Bool

    @UserDefault(key: Keys.ghostTyping.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var ghostTyping: Bool

    @UserDefault(key: Keys.ghostOnlineStatus.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var ghostOnlineStatus: Bool

    @UserDefault(key: Keys.stealthViewOnce.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var stealthViewOnce: Bool

    @UserDefault(key: Keys.showDeletedBadge.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var showDeletedBadge: Bool

    @UserDefault(key: Keys.deletedBadgeText.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var deletedBadgeText: String

    @UserDefault(key: Keys.deletedBadgeColor.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var deletedBadgeColor: String

    @UserDefault(key: Keys.saveEditHistory.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var saveEditHistory: Bool

    @UserDefault(key: Keys.bypassIOSRestrictions.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var bypassIOSRestrictions: Bool

    @UserDefault(key: Keys.hideSponsoredMessages.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var hideSponsoredMessages: Bool

    // Display preference only. Never use this number for authentication, sharing or account mutations.
    private func nexLocalPhoneKey(accountId: Int64) -> String {
        return "nexgram.localPhone.\(accountId)"
    }

    public func nexLocalPhone(accountId: Int64) -> String? {
        return UserDefaults.standard.string(forKey: nexLocalPhoneKey(accountId: accountId))
    }

    @discardableResult
    public func setNexLocalPhone(_ input: String?, accountId: Int64) -> Bool {
        let key = nexLocalPhoneKey(accountId: accountId)
        guard let input else {
            UserDefaults.standard.removeObject(forKey: key)
            NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
            return true
        }
        let allowed = CharacterSet(charactersIn: "+0123456789 ()-")
        guard input.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return false }
        let compact = input.replacingOccurrences(of: " ", with: "").replacingOccurrences(of: "-", with: "").replacingOccurrences(of: "(", with: "").replacingOccurrences(of: ")", with: "")
        guard compact.hasPrefix("+888"), compact.count >= 5, compact.count <= 16,
              compact.dropFirst().allSatisfy({ $0 >= "0" && $0 <= "9" }) else { return false }
        UserDefaults.standard.set(compact, forKey: key)
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
        return true
    }

    /// Resets only the local profile overrides implemented for this account.
    /// Server profile data, other accounts, logs and shared settings are untouched.
    public func resetNexgramLocalProfile(accountId: Int64) {
        UserDefaults.standard.removeObject(forKey: nexLocalPhoneKey(accountId: accountId))
        for field in ["emoji", "nameColor", "profileColor", "profileBackgroundEmoji", "nameBackgroundEmoji", "giftStatus"] {
            UserDefaults.standard.removeObject(forKey: localAppearanceKey(field, accountId: accountId))
        }
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    // These keys are private to this installation and partitioned by account id.
    // They are display preferences, not Telegram entitlement or server profile fields.
    private func localAppearanceKey(_ field: String, accountId: Int64) -> String {
        return "nexgram.localAppearance.\(accountId).\(field)"
    }

    // Internal draft: local chat appearance rules, scoped to the account.
    // No Telegram account or payment data is changed by these methods.
    public static let nexgramGiftAppearanceRulesChanged = Notification.Name("SGNexgramGiftAppearanceRulesChanged")

    public func nexgramGiftAppearanceRulesData(accountId: Int64) -> Data? {
        return UserDefaults.standard.data(forKey: localAppearanceKey("giftAppearanceRulesV1", accountId: accountId))
    }

    public func setNexgramGiftAppearanceRulesData(_ data: Data, accountId: Int64) -> Bool {
        let defaults = UserDefaults.standard
        let key = localAppearanceKey("giftAppearanceRulesV1", accountId: accountId)
        let oldValue = defaults.data(forKey: key)
        defaults.set(data, forKey: key)
        guard defaults.synchronize(), defaults.data(forKey: key) == data else {
            if let oldValue { defaults.set(oldValue, forKey: key) } else { defaults.removeObject(forKey: key) }
            _ = defaults.synchronize()
            return false
        }
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: SGSimpleSettings.nexgramGiftAppearanceRulesChanged, object: NSNumber(value: accountId))
        }
        return true
    }

    /// Opaque local collection envelope. Callers serialize updates per account.
    public static let nexgramLocalGiftsChanged = Notification.Name("SGNexgramLocalGiftsChanged")

    public func nexgramLocalGiftsData(accountId: Int64) -> Data? {
        return UserDefaults.standard.data(forKey: localAppearanceKey("localGiftsV1", accountId: accountId))
    }

    /// A single encoded envelope contains both records and the migration marker.
    /// Do not delete the old Postbox data: it remains a recovery backup.
    public func setNexgramLocalGiftsData(_ data: Data, accountId: Int64) -> Bool {
        let defaults = UserDefaults.standard
        let key = localAppearanceKey("localGiftsV1", accountId: accountId)
        let oldValue = defaults.data(forKey: key)
        defaults.set(data, forKey: key)
        guard defaults.synchronize(), defaults.data(forKey: key) == data else {
            if let oldValue { defaults.set(oldValue, forKey: key) } else { defaults.removeObject(forKey: key) }
            _ = defaults.synchronize()
            return false
        }
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: SGSimpleSettings.nexgramLocalGiftsChanged, object: NSNumber(value: accountId))
        }
        return true
    }

    public func localEmojiStatus(accountId: Int64) -> Int64? {
        let value = UserDefaults.standard.object(forKey: localAppearanceKey("emoji", accountId: accountId)) as? NSNumber
        return value?.int64Value
    }

    public func setLocalEmojiStatus(_ value: Int64?, accountId: Int64) {
        let key = localAppearanceKey("emoji", accountId: accountId)
        UserDefaults.standard.removeObject(forKey: localAppearanceKey("giftStatus", accountId: accountId))
        if let value, value != 0 {
            UserDefaults.standard.set(value, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
        }
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    /// Encoded local-only PeerEmojiStatus, never sent to Telegram.
    public func localGiftStatusData(accountId: Int64) -> Data? {
        return UserDefaults.standard.data(forKey: localAppearanceKey("giftStatus", accountId: accountId))
    }

    public func setLocalGiftStatusData(_ data: Data?, accountId: Int64) {
        let defaults = UserDefaults.standard
        let key = localAppearanceKey("giftStatus", accountId: accountId)
        if let data {
            defaults.set(data, forKey: key)
            defaults.removeObject(forKey: localAppearanceKey("emoji", accountId: accountId))
            defaults.removeObject(forKey: localAppearanceKey("profileColor", accountId: accountId))
            defaults.removeObject(forKey: localAppearanceKey("profileBackgroundEmoji", accountId: accountId))
        } else {
            defaults.removeObject(forKey: key)
        }
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    public func localNameColor(accountId: Int64) -> Int32? {
        let value = UserDefaults.standard.object(forKey: localAppearanceKey("nameColor", accountId: accountId)) as? NSNumber
        return value?.int32Value
    }

    public func setLocalNameColor(_ value: Int32?, accountId: Int64) {
        let key = localAppearanceKey("nameColor", accountId: accountId)
        if let value, value >= 0 {
            UserDefaults.standard.set(value, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
        }
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    public func nexgramLocalBusinessEnabled(_ feature: String, accountId: Int64) -> Bool {
        return UserDefaults.standard.bool(forKey: localAppearanceKey("business." + feature, accountId: accountId))
    }

    public func setNexgramLocalBusinessEnabled(_ value: Bool, feature: String, accountId: Int64) {
        UserDefaults.standard.set(value, forKey: localAppearanceKey("business." + feature, accountId: accountId))
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    public func localProfileColor(accountId: Int64) -> Int32? {
        let value = UserDefaults.standard.object(forKey: localAppearanceKey("profileColor", accountId: accountId)) as? NSNumber
        // Ignore the retired synthetic black ID; do not erase existing stored data.
        guard let rawValue = value?.int32Value, rawValue != Self.nexgramBlackProfileColor else { return nil }
        return rawValue
    }

    public func setLocalProfileColor(_ value: Int32?, accountId: Int64) {
        let key = localAppearanceKey("profileColor", accountId: accountId)
        if let value, value >= 0 {
            UserDefaults.standard.set(value, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
        }
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    public func localProfileBackgroundEmoji(accountId: Int64) -> Int64? {
        return (UserDefaults.standard.object(forKey: localAppearanceKey("profileBackgroundEmoji", accountId: accountId)) as? NSNumber)?.int64Value
    }

    public func setLocalProfileBackgroundEmoji(_ value: Int64?, accountId: Int64) {
        let key = localAppearanceKey("profileBackgroundEmoji", accountId: accountId)
        if let value, value != 0 { UserDefaults.standard.set(value, forKey: key) }
        else { UserDefaults.standard.removeObject(forKey: key) }
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    public func localNameBackgroundEmoji(accountId: Int64) -> Int64? {
        return (UserDefaults.standard.object(forKey: localAppearanceKey("nameBackgroundEmoji", accountId: accountId)) as? NSNumber)?.int64Value
    }

    public func setLocalNameBackgroundEmoji(_ value: Int64?, accountId: Int64) {
        let key = localAppearanceKey("nameBackgroundEmoji", accountId: accountId)
        if let value, value != 0 { UserDefaults.standard.set(value, forKey: key) }
        else { UserDefaults.standard.removeObject(forKey: key) }
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    public func nexgramDeletionAlertsEnabled(accountId: Int64) -> Bool {
        let key = localAppearanceKey("deletionAlerts", accountId: accountId)
        return (UserDefaults.standard.object(forKey: key) as? NSNumber)?.boolValue ?? true
    }

    public func setNexgramDeletionAlertsEnabled(_ value: Bool, accountId: Int64) {
        UserDefaults.standard.set(value, forKey: localAppearanceKey("deletionAlerts", accountId: accountId))
    }

    // UI-only capability: never use this to authorize network requests or mutate a peer.
    /// Local viewing collection controls; never changes Telegram profile data.
    public func nexgramShowProfileAdd(accountId: Int64) -> Bool {
        let key = localAppearanceKey("showCollectionAdd", accountId: accountId)
        return (UserDefaults.standard.object(forKey: key) as? NSNumber)?.boolValue ?? true
    }

    public func setNexgramShowProfileAdd(_ value: Bool, accountId: Int64) {
        UserDefaults.standard.set(value, forKey: localAppearanceKey("showCollectionAdd", accountId: accountId))
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    public func nexgramLocalUsernames(accountId: Int64) -> [String] {
        return UserDefaults.standard.stringArray(forKey: localAppearanceKey("localUsernames", accountId: accountId)) ?? []
    }

    @discardableResult public func addNexgramLocalUsername(_ value: String, accountId: Int64) -> Bool {
        let name = value.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "@"))
        guard (4...32).contains(name.utf8.count), name.utf8.allSatisfy({ ($0 >= 65 && $0 <= 90) || ($0 >= 97 && $0 <= 122) || ($0 >= 48 && $0 <= 57) || $0 == 95 }) else { return false }
        var names = nexgramLocalUsernames(accountId: accountId)
        guard names.count < 100 else { return false }
        if !names.contains(where: { $0.lowercased() == name.lowercased() }) { names.append(name) }
        UserDefaults.standard.set(names, forKey: localAppearanceKey("localUsernames", accountId: accountId))
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
        return true
    }

    public func removeNexgramLocalUsername(_ value: String, accountId: Int64) {
        let names = nexgramLocalUsernames(accountId: accountId).filter { $0.lowercased() != value.lowercased() }
        UserDefaults.standard.set(names, forKey: localAppearanceKey("localUsernames", accountId: accountId))
        NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
    }

    /// Synthetic preview data, not a Fragment transaction or server ownership.
    public func nexgramCollectiblePreviewMetadata(value: String, isPhone: Bool, accountId: Int64) -> (date: Int32, nanotons: Int64) {
        let field = "collectiblePreview." + (isPhone ? "phone." : "username.") + value.lowercased()
        let key = localAppearanceKey(field, accountId: accountId)
        let defaults = UserDefaults.standard
        if let stored = defaults.dictionary(forKey: key), let date = stored["date"] as? NSNumber, let amount = stored["nanotons"] as? NSNumber {
            return (date.int32Value, amount.int64Value)
        }
        let date = Int32(clamping: Int(Date().timeIntervalSince1970))
        let amount: Int64 = 1_000_000_000
        defaults.set(["date": NSNumber(value: date), "nanotons": NSNumber(value: amount)], forKey: key)
        return (date, amount)
    }

    public static let localPremiumUIChanged = Notification.Name("SGLocalPremiumUIChanged")

    @UserDefault(key: Keys.newLocalPremiumUI.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var newLocalPremiumUI: Bool {
        didSet {
            if oldValue != newLocalPremiumUI {
                NotificationCenter.default.post(name: SGSimpleSettings.localPremiumUIChanged, object: nil)
            }
        }
    }

    public func allowsLocalPremiumUI(serverPremium: Bool) -> Bool {
        return serverPremium || newLocalPremiumUI
    }

    @UserDefault(key: Keys.hideBlockedUsers.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var hideBlockedUsers: Bool
    
    @UserDefault(key: Keys.messageFilterKeywords.rawValue)
    public var messageFilterKeywords: [String]
    
    @UserDefault(key: Keys.inputToolbar.rawValue)
    public var inputToolbar: Bool

    @UserDefault(key: Keys.sendWithReturnKey.rawValue)
    public var sendWithReturnKey: Bool
    
    @UserDefault(key: Keys.pinnedMessageNotifications.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var pinnedMessageNotifications: String
    
    @UserDefault(key: Keys.mentionsAndRepliesNotifications.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var mentionsAndRepliesNotifications: String
    
    @UserDefault(key: Keys.primaryUserId.rawValue)
    public var primaryUserId: String

    @UserDefault(key: Keys.dismissedSGSuggestions.rawValue)
    public var dismissedSGSuggestions: [String]

    @UserDefault(key: Keys.duckyAppIconAvailable.rawValue)
    public var duckyAppIconAvailable: Bool

    @UserDefault(key: Keys.transcriptionBackend.rawValue)
    public var transcriptionBackend: String

    @UserDefault(key: Keys.translationBackend.rawValue)
    public var translationBackend: String

    @UserDefault(key: Keys.translatorLogsExpiration.rawValue)
    private var translatorLogsExpiration: Double

    public var translatorLogsEnabled: Bool {
        if self.translatorLogsExpiration > Date().timeIntervalSince1970 {
            return true
        }
        if self.translatorLogsExpiration != 0.0 {
            self.translatorLogsExpiration = 0.0
        }
        return false
    }

    public func setTranslatorLogsEnabled(_ enabled: Bool) {
        self.translatorLogsExpiration = enabled ? Date().addingTimeInterval(24.0 * 60.0 * 60.0).timeIntervalSince1970 : 0.0
    }

    @UserDefault(key: Keys.customAppBadge.rawValue)
    public var customAppBadge: String

    @UserDefault(key: Keys.canUseNY.rawValue)
    public var canUseNY: Bool

    @UserDefault(key: Keys.nyStyle.rawValue)
    public var nyStyle: String

    @UserDefault(key: Keys.wideTabBar.rawValue)
    public var wideTabBar: Bool
    
    @UserDefault(key: Keys.tabBarSearchEnabled.rawValue)
    public var tabBarSearchEnabled: Bool

    @UserDefault(key: Keys.videoControlsInFooter.rawValue)
    public var videoControlsInFooter: Bool

    @UserDefault(key: Keys.hideAccountInNotifications.rawValue, userDefaults: UserDefaults(suiteName: APP_GROUP_IDENTIFIER) ?? .standard)
    public var hideAccountInNotifications: Bool
}

extension SGSimpleSettings {
    public var isStealthModeEnabled: Bool {
        return storyStealthMode && canUseStealthMode
    }
    
    public static func makeOutgoingLanguageTranslationKey(accountId: Int64, peerId: Int64) -> String {
        return "\(accountId):\(peerId)"
    }
}

extension SGSimpleSettings {
    public var translationBackendEnum: SGSimpleSettings.TranslationBackend {
        return TranslationBackend(rawValue: translationBackend) ?? .default
    }
    
    public var transcriptionBackendEnum: SGSimpleSettings.TranscriptionBackend {
        return TranscriptionBackend(rawValue: transcriptionBackend) ?? .default
    }
}

extension SGSimpleSettings {
    public var isNYEnabled: Bool {
        return canUseNY && NYStyle(rawValue: nyStyle) != .default
    }
}

public func getSGDownloadPartSize(_ default: Int64, fileSize: Int64?) -> Int64 {
    let currentDownloadSetting = SGSimpleSettings.shared.downloadSpeedBoost
    // Increasing chunk size for small files make it worse in terms of overall download performance
    let smallFileSizeThreshold = 1 * 1024 * 1024 // 1 MB
    switch (currentDownloadSetting) {
        case SGSimpleSettings.DownloadSpeedBoostValues.medium.rawValue:
            if let fileSize, fileSize <= smallFileSizeThreshold {
                return `default`
            }
            return 512 * 1024
        case SGSimpleSettings.DownloadSpeedBoostValues.maximum.rawValue:
            if let fileSize, fileSize <= smallFileSizeThreshold {
                return `default`
            }
            return 1024 * 1024
        default:
            return `default`
    }
}

public func getSGMaxPendingParts(_ default: Int) -> Int {
    let currentDownloadSetting = SGSimpleSettings.shared.downloadSpeedBoost
    switch (currentDownloadSetting) {
        case SGSimpleSettings.DownloadSpeedBoostValues.medium.rawValue:
            return 8
        case SGSimpleSettings.DownloadSpeedBoostValues.maximum.rawValue:
            return 12
        default:
            return `default`
    }
}

public func sgUseShortAllChatsTitle(_ default: Bool) -> Bool {
    let currentOverride = SGSimpleSettings.shared.allChatsTitleLengthOverride
    switch (currentOverride) {
        case SGSimpleSettings.AllChatsTitleLengthOverride.short.rawValue:
            return true
        case SGSimpleSettings.AllChatsTitleLengthOverride.long.rawValue:
            return false
        default:
            return `default`
    }
}
