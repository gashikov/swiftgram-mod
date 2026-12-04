import SGSimpleSettings
import SGStrings
import SGSettingsUI
import Foundation
import UIKit
import Display
import AccountContext
import SwiftSignalKit
import TelegramCore
import SettingsUI
import PeerInfoStoryGridScreen
import CallListUI
import PassportUI
import AccountUtils
import OverlayStatusController
import PremiumUI
import TelegramPresentationData
import PresentationDataUtils
import PasswordSetupUI
import InstantPageCache
import WalletContext
import UndoUI

extension PeerInfoScreenNode {
    func openSettings(section: PeerInfoSettingsSection) {
        let push: (ViewController) -> Void = { [weak self] c in
            guard let strongSelf = self, let navigationController = strongSelf.controller?.navigationController as? NavigationController else {
                return
            }
            
            if strongSelf.isMyProfile {
                navigationController.pushViewController(c)
            } else {
                var updatedControllers = navigationController.viewControllers
                for controller in navigationController.viewControllers.reversed() {
                    if controller !== strongSelf && !(controller is TabBarController) {
                        updatedControllers.removeLast()
                    } else {
                        break
                    }
                }
                updatedControllers.append(c)
                
                var animated = true
                if let validLayout = strongSelf.validLayout?.0, case .regular = validLayout.metrics.widthClass {
                    switch c.navigationPresentation {
                    case .default, .master:
                        animated = false
                    case .modal, .flatModal, .standaloneModal, .standaloneFlatModal, .modalInLargeLayout, .modalInCompactLayout:
                        break
                    }
                }
                navigationController.setViewControllers(updatedControllers, animated: animated)
            }
        }
        switch section {
        case .swiftgram:
            self.controller?.push(sgSettingsController(context: self.context))
        case .swiftgramPro:
            // The settings entry is not offered in this build.
            break
        case .avatar:
            self.controller?.openAvatarForEditing()
        case .edit:
            self.performNavigationButtonAction?(.edit, nil, nil)
        case .proxy:
            self.controller?.push(proxySettingsController(context: self.context))
        case .profile:
            self.controller?.push(PeerInfoScreenImpl(
                context: self.context,
                updatedPresentationData: self.controller?.updatedPresentationData,
                peerId: self.context.account.peerId,
                avatarInitiallyExpanded: false,
                isOpenedFromChat: false,
                reactionSourceMessageId: nil,
                callMessages: [],
                isMyProfile: true,
                profileGiftsContext: self.data?.profileGiftsContext
            ))
        case .stories:
            push(PeerInfoStoryGridScreen(context: self.context, peerId: self.context.account.peerId, scope: .saved))
        case .savedMessages:
            let _ = (self.context.engine.data.get(TelegramEngine.EngineData.Item.Peer.Peer(id: self.context.account.peerId))
            |> deliverOnMainQueue).startStandalone(next: { [weak self] peer in
                guard let self, let peer = peer else {
                    return
                }
                if let controller = self.controller, let navigationController = controller.navigationController as? NavigationController {
                    self.context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: self.context, chatLocation: .peer(peer)))
                }
            })
        case .recentCalls:
            push(CallListController(context: context, mode: .navigation))
        case .devices:
            let _ = (self.activeSessionsContextAndCount.get()
            |> take(1)
            |> deliverOnMainQueue).startStandalone(next: { [weak self] activeSessionsContextAndCount in
                if let strongSelf = self, let activeSessionsContextAndCount = activeSessionsContextAndCount {
                    let (activeSessionsContext, _, webSessionsContext) = activeSessionsContextAndCount
                    push(recentSessionsController(context: strongSelf.context, activeSessionsContext: activeSessionsContext, webSessionsContext: webSessionsContext, websitesOnly: false))
                }
            })
        case .chatFolders:
            let controller = self.context.sharedContext.makeFilterSettingsController(context: self.context, modal: false, scrollToTags: false, dismissed: nil)
            push(controller)
        case .notificationsAndSounds:
            if let settings = self.data?.globalSettings {
                push(notificationsAndSoundsController(context: self.context, exceptionsList: settings.notificationExceptions))
            }
        case .privacyAndSecurity:
            if let settings = self.data?.globalSettings {
                let _ = (combineLatest(self.blockedPeers.get(), self.hasTwoStepAuth.get())
                |> take(1)
                |> deliverOnMainQueue).startStandalone(next: { [weak self] blockedPeersContext, hasTwoStepAuth in
                    if let strongSelf = self {
                        let loginEmailPattern = strongSelf.twoStepAuthData.get() |> map { data -> String? in
                            return data?.loginEmailPattern
                        }
                        push(privacyAndSecurityController(context: strongSelf.context, initialSettings: settings.privacySettings, updatedSettings: { [weak self] settings in
                            self?.privacySettings.set(.single(settings))
                        }, updatedBlockedPeers: { [weak self] blockedPeersContext in
                            self?.blockedPeers.set(.single(blockedPeersContext))
                        }, updatedHasTwoStepAuth: { [weak self] hasTwoStepAuthValue in
                            self?.hasTwoStepAuth.set(.single(hasTwoStepAuthValue))
                        }, focusOnItemTag: nil, activeSessionsContext: settings.activeSessionsContext, webSessionsContext: settings.webSessionsContext, blockedPeersContext: blockedPeersContext, hasTwoStepAuth: hasTwoStepAuth, loginEmailPattern: loginEmailPattern, updatedTwoStepAuthData: { [weak self] in
                            if let strongSelf = self {
                                strongSelf.twoStepAuthData.set(
                                    strongSelf.context.engine.auth.twoStepAuthData()
                                    |> map(Optional.init)
                                    |> `catch` { _ -> Signal<TwoStepAuthData?, NoError> in
                                        return .single(nil)
                                    }
                                )
                            }
                        }, requestPublicPhotoSetup: { [weak self] completion in
                            if let self {
                                self.controller?.openAvatarForEditing(mode: .fallback, completion: completion)
                            }
                        }, requestPublicPhotoRemove: { [weak self] completion in
                            if let self {
                                self.controller?.openAvatarRemoval(mode: .fallback, completion: completion)
                            }
                        }))
                    }
                })
            }
        case .passwordSetup:
            DispatchQueue.main.asyncAfter(deadline: DispatchTime.now() + 0.6, execute: { [weak self] in
                guard let self else {
                    return
                }
                let _ = self.context.engine.notices.dismissServerProvidedSuggestion(suggestion: ServerProvidedSuggestion.setupPassword.id).startStandalone()
            })
            
            let controller = self.context.sharedContext.makeSetupTwoFactorAuthController(context: self.context)
            push(controller)
        case .dataAndStorage:
            push(dataAndStorageController(context: self.context))
        case .appearance:
            push(themeSettingsController(context: self.context))
        case .language:
            push(LocalizationListController(context: self.context))
        case .premium:
            if SGSimpleSettings.shared.newLocalPremiumUI, let parent = self.controller {
                let presentationData = self.context.sharedContext.currentPresentationData.with { $0 }
                let russian = presentationData.strings.baseLanguageCode.lowercased().hasPrefix("ru")
                let screen = NexgramLocalPremiumController(russian: russian)
                parent.present(UINavigationController(rootViewController: screen), animated: true)
            } else {
                let controller = self.context.sharedContext.makePremiumIntroController(context: self.context, source: .settings, forceDark: false, dismissed: nil)
                self.controller?.push(controller)
            }
        case .premiumGift:
            guard let controller = self.controller, !controller.presentAccountFrozenInfoIfNeeded() else {
                return
            }
            let _ = (self.context.account.stateManager.contactBirthdays
            |> take(1)
            |> deliverOnMainQueue).start(next: { [weak self] birthdays in
                guard let self else {
                    return
                }
                let giftsController = self.context.sharedContext.makePremiumGiftController(context: self.context, source: .settings(birthdays), completion: nil)
                self.controller?.push(giftsController)
            })
        case .stickers:
            if let settings = self.data?.globalSettings {
                push(installedStickerPacksController(context: self.context, mode: .general, archivedPacks: settings.archivedStickerPacks, updatedPacks: { [weak self] packs in
                    self?.archivedPacks.set(.single(packs))
                }))
            }
        case .passport:
            self.controller?.push(SecureIdAuthController(context: self.context, mode: .list))
        case .watch:
            push(watchSettingsController(context: self.context))
        case .support:
            let supportPeer = Promise<EnginePeer.Id?>()
            supportPeer.set(context.engine.peers.supportPeerId())
            
            self.controller?.present(textAlertController(context: self.context, updatedPresentationData: self.controller?.updatedPresentationData, title: nil, text: self.presentationData.strings.Settings_FAQ_Intro, actions: [
                TextAlertAction(type: .genericAction, title: presentationData.strings.Settings_FAQ_Button, action: { [weak self] in
                    self?.openFaq()
                }), TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: { [weak self] in
                    guard let self else {
                        return
                    }
                    self.supportPeerDisposable.set((supportPeer.get() |> take(1) |> deliverOnMainQueue).startStrict(next: { [weak self] peerId in
                        if let strongSelf = self, let peerId = peerId {
                            push(strongSelf.context.sharedContext.makeChatController(context: strongSelf.context, chatLocation: .peer(id: peerId), subject: nil, botStart: nil, mode: .standard(.default), params: nil))
                        }
                    }))
                })]), in: .window(.root))
        case .faq:
            self.openFaq()
        case .tips:
            self.openTips()
        case .phoneNumber:
            guard let controller = self.controller, !controller.presentAccountFrozenInfoIfNeeded() else {
                return
            }
            if case let .user(user) = self.data?.peer {
                let openChangeNumber: () -> Void = { [weak self] in
                    guard let self, let phoneNumber = user.phone else { return }
                    let intro = PrivacyIntroController(context: self.context, mode: .changePhoneNumber(phoneNumber), proceedAction: { [weak self] in
                        if let self, let navigationController = self.controller?.navigationController as? NavigationController {
                            navigationController.replaceTopController(ChangePhoneNumberController(context: self.context), animated: true)
                        }
                    })
                    push(intro)
                }
                if SGSimpleSettings.shared.newLocalPremiumUI && user.id == self.context.account.peerId {
                    let russian = self.presentationData.strings.baseLanguageCode.lowercased().hasPrefix("ru")
                    let sheet = UIAlertController(title: russian ? "Номер телефона" : "Phone number", message: nil, preferredStyle: .actionSheet)
                    if user.phone != nil {
                        sheet.addAction(UIAlertAction(title: russian ? "Изменить номер" : "Change number", style: .default, handler: { _ in openChangeNumber() }))
                    }
                    sheet.addAction(UIAlertAction(title: russian ? "Добавить номер (+888)" : "Add number (+888)", style: .default, handler: { [weak self, weak controller] _ in
                        guard let self, let controller, SGSimpleSettings.shared.newLocalPremiumUI, self.peerId == self.context.account.peerId else { return }
                        let accountId = self.context.account.peerId.toInt64()
                        let alert = UIAlertController(title: "+888", message: russian ? "Номер входа Telegram не изменится." : "Your Telegram login number will not change.", preferredStyle: .alert)
                        alert.addTextField { field in
                            field.keyboardType = .phonePad
                            field.placeholder = "+888"
                            field.text = SGSimpleSettings.shared.nexLocalPhone(accountId: accountId) ?? "+888"
                        }
                        alert.addAction(UIAlertAction(title: russian ? "Отмена" : "Cancel", style: .cancel))
                        alert.addAction(UIAlertAction(title: russian ? "Убрать" : "Remove", style: .destructive, handler: { _ in
                            SGSimpleSettings.shared.setNexLocalPhone(nil, accountId: accountId)
                        }))
                        alert.addAction(UIAlertAction(title: russian ? "Сохранить" : "Save", style: .default, handler: { [weak alert, weak controller] _ in
                            if !SGSimpleSettings.shared.setNexLocalPhone(alert?.textFields?.first?.text, accountId: accountId) {
                                let error = UIAlertController(title: nil, message: russian ? "Введите номер +888 и цифры." : "Enter +888 followed by digits.", preferredStyle: .alert)
                                error.addAction(UIAlertAction(title: "OK", style: .default))
                                controller?.present(error, animated: true)
                            }
                        }))
                        controller.present(alert, animated: true)
                    }))
                    sheet.addAction(UIAlertAction(title: russian ? "Отмена" : "Cancel", style: .cancel))
                    if let popover = sheet.popoverPresentationController {
                        popover.sourceView = controller.view
                        popover.sourceRect = CGRect(x: controller.view.bounds.midX, y: controller.view.bounds.midY, width: 1.0, height: 1.0)
                    }
                    controller.present(sheet, animated: true)
                } else {
                    openChangeNumber()
                }
            }
        case .username:
            guard let controller = self.controller, !controller.presentAccountFrozenInfoIfNeeded() else {
                return
            }
            let context = self.context
            guard SGSimpleSettings.shared.newLocalPremiumUI && self.peerId == context.account.peerId else {
                push(usernameSetupController(context: self.context))
                break
            }
            let russian = self.presentationData.strings.baseLanguageCode.lowercased().hasPrefix("ru")
            let menu = UIAlertController(title: russian ? "Имя пользователя" : "Username", message: nil, preferredStyle: .actionSheet)
            menu.addAction(UIAlertAction(title: russian ? "Изменить юзернейм" : "Change username", style: .default, handler: { _ in
                push(usernameSetupController(context: context))
            }))
            menu.addAction(UIAlertAction(title: russian ? "Добавить коллекционный юзернейм" : "Add collectible username", style: .default, handler: { [weak controller] _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    guard let controller else { return }
                    let input = UIAlertController(title: russian ? "Добавить юзернейм" : "Add username", message: russian ? "Локальный предпросмотр не подтверждает владение." : "A local preview does not establish ownership.", preferredStyle: .alert)
                    input.addTextField { $0.placeholder = "@username"; $0.autocapitalizationType = .none; $0.autocorrectionType = .no }
                    input.addAction(UIAlertAction(title: russian ? "Отмена" : "Cancel", style: .cancel))
                    input.addAction(UIAlertAction(title: russian ? "Добавить" : "Add", style: .default, handler: { [weak input, weak controller] _ in
                        let value = input?.textFields?.first?.text ?? ""
                        if !SGSimpleSettings.shared.addNexgramLocalUsername(value, accountId: context.account.peerId.toInt64()) {
                            let error = UIAlertController(title: nil, message: russian ? "Неверное имя или достигнут лимит." : "Invalid username or limit reached.", preferredStyle: .alert)
                            error.addAction(UIAlertAction(title: "OK", style: .default))
                            controller?.present(error, animated: true)
                        }
                    }))
                    controller.present(input, animated: true)
                }
            }))
            menu.addAction(UIAlertAction(title: russian ? "Отмена" : "Cancel", style: .cancel))
            if let popover = menu.popoverPresentationController {
                popover.sourceView = controller.view
                popover.sourceRect = CGRect(x: controller.view.bounds.midX, y: controller.view.bounds.midY, width: 1.0, height: 1.0)
            }
            controller.present(menu, animated: true)
        case .addAccount:
            let _ = (activeAccountsAndPeers(context: context)
            |> take(1)
            |> deliverOnMainQueue
            ).startStandalone(next: { [weak self] accountAndPeer, accountsAndPeers in
                guard let strongSelf = self else {
                    return
                }
                var maximumAvailableAccounts: Int = maximumSwiftgramNumberOfAccounts
                if accountAndPeer?.1.isPremium == true && !strongSelf.context.account.testingEnvironment {
                    maximumAvailableAccounts = maximumSwiftgramNumberOfAccounts
                }
                var count: Int = 1
                for (accountContext, peer, _) in accountsAndPeers {
                    if !accountContext.account.testingEnvironment {
                        if peer.isPremium {
                            maximumAvailableAccounts = maximumSwiftgramNumberOfAccounts
                        }
                        count += 1
                    }
                }
                
                if count >= maximumAvailableAccounts {
                    var replaceImpl: ((ViewController) -> Void)?
                    let controller = PremiumLimitScreen(context: strongSelf.context, subject: .accounts, count: Int32(count), action: {
                        let controller = PremiumIntroScreen(context: strongSelf.context, source: .accounts)
                        replaceImpl?(controller)
                        return true
                    })
                    replaceImpl = { [weak controller] c in
                        controller?.replace(with: c)
                    }
                    if let navigationController = strongSelf.context.sharedContext.mainWindow?.viewController as? NavigationController {
                        navigationController.pushViewController(controller)
                    }
                } else {
                    // MARK: Swiftgram
                    if count + 1 > maximumSafeNumberOfAccounts {
                        let presentationData = strongSelf.context.sharedContext.currentPresentationData.with { $0 }
                        let alertController = textAlertController(context: strongSelf.context, updatedPresentationData: strongSelf.controller?.updatedPresentationData, title: presentationData.strings.ChatList_DeleteSavedMessagesConfirmationTitle, text: i18n("Auth.AccountBackupReminder", presentationData.strings.baseLanguageCode), actions: [
                            TextAlertAction(type: .defaultAction, title: presentationData.strings.Common_OK, action: {
                                strongSelf.context.sharedContext.beginNewAuth(testingEnvironment: strongSelf.context.account.testingEnvironment)
                            })
                        ])
                        if let controller = strongSelf.controller {
                            controller.present(alertController, in: .window(.root))
                        } else {
                            strongSelf.context.sharedContext.beginNewAuth(testingEnvironment: strongSelf.context.account.testingEnvironment)
                        }
                    } else {
                        strongSelf.context.sharedContext.beginNewAuth(testingEnvironment: strongSelf.context.account.testingEnvironment)
                    }
                    //
                }
            })
        case .logout:
            if case let .user(user) = self.data?.peer, let phoneNumber = user.phone {
                if let controller = self.controller, let navigationController = controller.navigationController as? NavigationController {
                    self.controller?.push(logoutOptionsController(context: self.context, navigationController: navigationController, canAddAccounts: true, phoneNumber: phoneNumber))
                }
            }
        case .rememberPassword:
            let context = self.context
            let controller = TwoFactorDataInputScreen(sharedContext: self.context.sharedContext, engine: .authorized(self.context.engine), mode: .rememberPassword(doneText: self.presentationData.strings.TwoFactorSetup_Done_Action), stateUpdated: { _ in
            }, presentation: .modalInLargeLayout)
            controller.twoStepAuthSettingsController = { configuration in
                return twoStepVerificationUnlockSettingsController(context: context, mode: .access(intro: false, data: .single(TwoStepVerificationUnlockSettingsControllerData.access(configuration: TwoStepVerificationAccessConfiguration(configuration: configuration, password: nil)))))
            }
            controller.passwordRemembered = {
                let _ = context.engine.notices.dismissServerProvidedSuggestion(suggestion: ServerProvidedSuggestion.validatePassword.id).startStandalone()
            }
            push(controller)
        case .emojiStatus:
            self.headerNode.invokeDisplayPremiumIntro()
        case .profileColor:
            self.interaction.editingOpenNameColorSetup()
        case .powerSaving:
            push(energySavingSettingsScreen(context: self.context))
        case .businessSetup:
            guard let controller = self.controller, !controller.presentAccountFrozenInfoIfNeeded() else {
                return
            }
            push(self.context.sharedContext.makeBusinessSetupScreen(context: self.context))
        case .premiumManagement:
            guard let controller = self.controller else {
                return
            }
            let premiumConfiguration = PremiumConfiguration.with(appConfiguration: self.context.currentAppConfiguration.with { $0 })
            let url = premiumConfiguration.subscriptionManagementUrl
            guard !url.isEmpty else {
                return
            }
            self.context.sharedContext.openExternalUrl(context: self.context, urlContext: .generic, url: url, forceExternal: !url.hasPrefix("tg://") && !url.contains("?start="), presentationData: self.context.sharedContext.currentPresentationData.with({$0}), navigationController: controller.navigationController as? NavigationController, dismissInput: {})
        case .stars:
            if let starsContext = self.controller?.starsContext {
                push(self.context.sharedContext.makeStarsTransactionsScreen(context: self.context, starsContext: starsContext))
            }
        case .ton:
            if let tonContext = self.controller?.tonContext {
                push(self.context.sharedContext.makeStarsTransactionsScreen(context: self.context, starsContext: tonContext))
            }
        case .wallet:
            guard WalletConfiguration.with(appConfiguration: self.context.currentAppConfiguration.with { $0 }).isAvailable else {
                self.controller?.present(UndoOverlayController(presentationData: self.presentationData, content: .info(title: nil, text: self.presentationData.strings.Wallet_Unavailable, timeout: nil, customUndoText: nil), action: { _ in return false }), in: .window(.root))
                return
            }
            push(self.context.sharedContext.makeWalletScreen(context: self.context))
        }
    }

    func setupFaqIfNeeded() {
        if !self.didSetCachedFaq {
            self.cachedFaq.set(.single(nil) |> then(cachedFaqInstantPage(context: self.context) |> map(Optional.init)))
            self.didSetCachedFaq = true
        }
    }
    
    func openFaq(anchor: String? = nil) {
        self.setupFaqIfNeeded()
        
        let presentationData = self.presentationData
        let progressSignal = Signal<Never, NoError> { [weak self] subscriber in
            let controller = OverlayStatusController(theme: presentationData.theme, type: .loading(cancelled: nil))
            self?.controller?.present(controller, in: .window(.root))
            return ActionDisposable { [weak controller] in
                Queue.mainQueue().async() {
                    controller?.dismiss()
                }
            }
        }
        |> runOn(Queue.mainQueue())
        |> delay(0.15, queue: Queue.mainQueue())
        let progressDisposable = progressSignal.start()
        
        let _ = (self.cachedFaq.get()
        |> filter { $0 != nil }
        |> take(1)
        |> deliverOnMainQueue).start(next: { [weak self] resolvedUrl in
            progressDisposable.dispose()

            if let strongSelf = self, let resolvedUrl = resolvedUrl {
                var resolvedUrl = resolvedUrl
                if case let .instantView(webPage, _) = resolvedUrl, let customAnchor = anchor {
                    resolvedUrl = .instantView(webPage, customAnchor)
                }
                strongSelf.context.sharedContext.openResolvedUrl(resolvedUrl, context: strongSelf.context, urlContext: .generic, navigationController: strongSelf.controller?.navigationController as? NavigationController, forceExternal: false, forceUpdate: false, openPeer: { peer, navigation in
                }, sendFile: nil, sendSticker: nil, sendEmoji: nil, requestMessageActionUrlAuth: nil, joinVoiceChat: nil, present: { [weak self] controller, arguments in
                    self?.controller?.push(controller)
                }, dismissInput: {}, contentContext: nil, progress: nil, completion: nil)
            }
        })
    }
    
    private func openTips() {
        let controller = OverlayStatusController(theme: self.presentationData.theme, type: .loading(cancelled: nil))
        self.controller?.present(controller, in: .window(.root))
        
        let context = self.context
        let navigationController = self.controller?.navigationController as? NavigationController
        self.tipsPeerDisposable.set((self.context.engine.peers.resolvePeerByName(name: self.presentationData.strings.Settings_TipsUsername, referrer: nil)
        |> mapToSignal { result -> Signal<EnginePeer?, NoError> in
            guard case let .result(result) = result else {
                return .complete()
            }
            return .single(result)
        }
        |> deliverOnMainQueue).startStrict(next: { [weak controller] peer in
            controller?.dismiss()
            if let peer = peer, let navigationController = navigationController {
                context.sharedContext.navigateToChatController(NavigateToChatControllerParams(navigationController: navigationController, context: context, chatLocation: .peer(peer)))
            }
        }))
    }
}

// Presentation only: never changes Telegram's premium flag or entitlements.
private final class NexgramLocalPremiumController: UIViewController {
    private let russian: Bool
    init(russian: Bool) {
        self.russian = russian
        super.init(nibName: nil, bundle: nil)
        self.title = "Premium"
    }
    required init?(coder: NSCoder) { preconditionFailure() }
    override func viewDidLoad() {
        super.viewDidLoad()
        self.view.backgroundColor = .systemGroupedBackground
        self.navigationItem.rightBarButtonItem = UIBarButtonItem(title: self.russian ? "Закрыть" : "Close", style: .done, target: self, action: #selector(self.close))
        let star = UILabel()
        star.text = "★"
        star.font = .systemFont(ofSize: 92.0, weight: .bold)
        star.textColor = .systemPurple
        star.textAlignment = .center
        let title = UILabel()
        title.text = self.russian ? "Оформление Premium" : "Premium appearance"
        title.font = .preferredFont(forTextStyle: .title2)
        title.textAlignment = .center
        title.numberOfLines = 0
        let description = UILabel()
        description.text = self.russian ? "Предпросмотр оформления. Подписка, оплата и права Telegram Premium не изменены." : "Appearance preview. Your Telegram Premium subscription, payments and entitlements are unchanged."
        description.font = .preferredFont(forTextStyle: .body)
        description.textColor = .secondaryLabel
        description.textAlignment = .center
        description.numberOfLines = 0
        let features = UILabel()
        features.text = self.russian ? "★  Статус и оформление профиля\n★  Цвета и фон профиля\n★  Коллекция подарков для просмотра" : "★  Profile status and appearance\n★  Profile colors and background\n★  Gift viewing collection"
        features.font = .preferredFont(forTextStyle: .body)
        features.textAlignment = .left
        features.numberOfLines = 0
        if !UIAccessibility.isReduceMotionEnabled {
            UIView.animate(withDuration: 1.6, delay: 0.0, options: [.autoreverse, .repeat, .allowUserInteraction], animations: {
                star.transform = CGAffineTransform(scaleX: 1.08, y: 1.08)
            })
        }
        let stack = UIStackView(arrangedSubviews: [star, title, features, description])
        stack.axis = .vertical
        stack.spacing = 20.0
        stack.translatesAutoresizingMaskIntoConstraints = false
        self.view.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.leadingAnchor, constant: 28.0),
            stack.trailingAnchor.constraint(equalTo: self.view.safeAreaLayoutGuide.trailingAnchor, constant: -28.0)
        ])
    }
    @objc private func close() { self.dismiss(animated: true) }
}
