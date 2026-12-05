# Current device report C1–C10

- [ ] C4: local `GiftViewScreen` uses the native single owner row for the account; stored and server NFT ownership are unchanged. Remaining: native visual/attribute equivalence and device test.
- [ ] C9, C1–C3, C5–C10: follow subsequent commits and test results. Do not claim completion without iOS build/device evidence.

---

# Build failure reported after a026c2e

- [ ] iOS build 47328316856 stopped at `PeerInfoScreen.swift:7344`: `preheatQrCode` not in scope. Added direct `import QrCode` and qualified the public function; the BUILD target already depends on `//submodules/QrCode`. Source checks and Linux syntax parsing are not an Xcode build: user must run a new build to confirm this fix and expose any subsequent errors. Do not push or launch Actions.

---

# Latest continuation from fa978e84 — device verification required

- [ ] **Pinned local gifts:** settings and own profile now pass the same account-scoped `nexgramLocalGifts` subscription into the gifts cover, including when server gifts are empty. Unpin changes the pin flag, not collection membership; QR uses the same store. Verify live updates, ring positions, older records, account switching, and offline on iPhone. The inherited server-pinned source on QR still reads only its first page.
- [ ] **Gift sheet:** grid, cover and own-profile fallback route stored records to `GiftViewScreen.localGift`; the sheet adds a separately labeled local collection owner from the live self peer and leaves the actual NFT owner untouched. Verify animation, properties, pin actions, current avatar and navigation on device. It does not claim server ownership.
- [ ] **QR:** settings' native QR is back on the left; when the tab bar is hidden a separate back action is on the right. Normal QR sharing is restored. Gift decorations are behind and outside the opaque card. Before exporting own QR, Core Image attempts decoding the exact link and retries with black glyphs; failure aborts sharing. The actual iOS rendering, decoder behavior, multiple devices, button placement and privacy-token flow require device tests.
- [ ] **Black:** local appearance editor has an explicit `#000000` option and maps a pure-black profile swatch to a reserved local profile color ID; this ID resolves to black in the profile palettes. The account-scoped store distinguishes zero from nil. The selection is local-only, and NFT attributes are not modified. Verify the preview, Apply, settings/profile header, restart and actual swatches on iPhone.
- [ ] **Validation:** Linux Swift parser and static checks are not an iOS build/typecheck. Swift harnesses run with mocked TelegramCore, UIKit, Postbox and/or MediaBox; the black harness uses the real settings and palette source with mock UIKit/core and verifies persistence across two Linux processes. A successful Xcode build and iPhone checks remain necessary.
- [ ] **Publishing:** current instruction explicitly forbids assistant push and Actions. Deliver only a verified bundle; user controls upload and build.

---

# Device report: latest request (BUG-2 first)

- [ ] BUG-2: settings navigation QR moved to the right; the requested native `ProfileQrCodeScreen` is not present in this repository (tree search found `ChatQrCodeScreen` and generic `QrCodeScreen`). Do not claim a native 1:1 profile screen exists; the current profile action still calls `makeChatQrCodeScreen`. Background behind the card, owner styling and actual device behavior remain unresolved.
- [ ] BUG-1: removed the custom profile-card action and exporter; the existing QR controller hides its export button for the owner's own profile, preserving other chat QR sharing. The requested replacement native profile QR screen is still unavailable; needs device testing.
- [ ] BUG-3: profile header now uses the profile palette for local profile colors, rather than the unrelated reply/name palette (whose unknown IDs fall back to blue). Own non-forwarded reply previews now also use the local name palette, scoped to the signed-in peer; verify persistence, QR, avatars, all chat rendering and refresh/contrast on device. This remains a partial fix.
- [ ] BUG-4 and BUG-5: pinned gift management and native collection screens remain unfinished; no device or Xcode available here.

---

# Nexgram — current continuation status after d835bec

Source changes below have been parsed with Linux Swift and partially exercised with mocks; they have NOT been typechecked against the iOS SDK, built, or tested on a phone. Keep acceptance boxes open until an actual Xcode build and device tests.

- [ ] **Statistics:** added a real `nexgramStatistics` profile pane, not the previous tab-shaped navigation action. It draws stacked incoming/outgoing bars, provides week/month selection, counts period messages and active chats, lists outgoing media over all available history and ranks outgoing chats. It scans only the available local chat-list history, so numbers may be incomplete; the full scan is still one Postbox transaction and may block a large account. Screenshot, scroll, accessibility, theme and period behavior need iOS validation.
- [ ] **Offline gifts:** on successful local save, fetch and persist only that gift's model and pattern in the private account directory; restore them to MediaBox when local gifts are read. A bounded queue attempts to backfill older saved records (once per app run); re-add to retry sooner. If fetch fails, times out or attributes are incomplete, the record is retained but the user is explicitly told the media is not yet available offline. Remove the backup when removing the record; disk operations and removal are serialized. This implementation and cache-eviction behavior require real iOS/network/restart testing. A full catalogue is never downloaded for this purpose.
- [ ] **QR:** in addition to visible locally pinned gifts, the editor uses visible pinned server gifts from the first profile-gifts page and creates transparent hit targets to open the corresponding local or server card; static PNG includes the same decorations. Hidden gifts are filtered. The server source is the first 36 results, so it is not proven that every pinned item is present on unusual accounts. Neither tapping, scans nor export has been device-tested.
- [ ] **Other acceptance:** public link fetch now has a timeout; username/+888 details and catalog pagination from previous continuation still require iOS UI/network testing. The catalogue shows public resale listings, not every NFT. No ownership is inferred.
- [ ] **Validation/publishing:** Linux Swift syntax parsing, static checks, and mocked gift-storage/offline-media/statistics harnesses are not iOS typecheck, real Postbox/MediaBox tests or Xcode/phone tests. Historical instruction superseded by the latest device report: attempt a non-forced push to origin nexgram; do not launch GitHub Actions.

---

# Historical continuation status after 50072099 (superseded above)

All items remain open: no Xcode/iOS SDK or iPhone is available here. The following describes source work, not a verified build or completed acceptance.

- [ ] **QR:** native settings QR stays on the left, back action moved right when the tab bar is hidden. The editor restores its local-gift management button; PNG export checks recognition of the actual public username or real phone link. Its faint background currently includes only local pinned visible gifts, not server pinned gifts; gift thumbnails are not tappable through the QR overlay. Layout, contrast, scanning, management and saving need device testing.
- [ ] **Gifts:** exact uncached t.me/nft slug now attempts Telegram retrieval before saving; mismatch rejected. The catalog paginates public resale offers for a type, not all existing NFTs. Locally saved records and hidden labels are preserved, no clear action; actual model/pattern resources are not pinned for durable offline use and may disappear with cache eviction. Card behavior/network/large pagination need iOS testing.
- [ ] **Usernames/+888:** local username add action is in the main username editor, additional names are the smaller clickable row, including when there is no main username. Local phone/card entry points check the current account. Metadata request for the selected value uses Telegram/Fragment data or explicitly says no data; ownership is not claimed. Live refresh and UI not tested on iOS.
- [ ] **Statistics:** a profile action and a tab-shaped entry open the local statistics screen; it is not a true embedded swipeable profile pane. Text bars are not a graphical chart. Week/month, outgoing/incoming totals, media, active chats, ranking and refresh use locally indexed Postbox history and can be incomplete. Totals are overall, not filtered by period. One transaction scans history and may block the database; batch/cancel it. Snapshot is cached only while screen is open.
- [ ] **Validation:** Linux swiftc parser and mocked storage/statistics harnesses, static checks and diff whitespace check only; they do not provide iOS typecheck/build or UI/network/device evidence. Test with real accounts, offline after cache eviction, QR camera, accessibility, Photos permissions, privacy settings and restarts.
- [ ] **Publication:** user explicitly forbids assistant push or GitHub Actions. Deliver local work for user review only; user controls any test-branch push and workflow run.

---

# Historical device report — superseded by current status above

Base: tested branch `nexgram-ipa-test`, commit `0c435bc8be29993bb795d40de6a54d5e20de2c48`. Scope: local display and account-scoped state only; do not represent local previews as ownership or fictitious metadata as real.

- [ ] **BUG-QR** — Code changed: settings QR moved to the trailing native button set; locally pinned, visible gift thumbnails drawn at low opacity on the white card behind QR glyphs; extra management button hidden. Need iOS build, check screen layout and scanning/sharing on device, and assess native 1:1 appearance. This covers local preview gifts, not server pinned gifts.
- [ ] **BUG-UN** — Code changed: real additional usernames separated into rows, local previews grouped after the main username, main username opens username options with a local add flow. Need iOS build, live refresh, native visual comparison and correct native collectible card behavior/real available metadata. Current local cards explicitly use fictional example prices, not real Fragment data.
- [ ] **BUG-GIFT1** — Partial code: catalog uses cached Telegram generic types and their star/upgrade prices; instance list and exact link lookup use locally saved gifts and cached chat messages, without refresh/resale/unique-gift network calls. It cannot resolve an uncached instance or guarantee a full catalogue, and grade attributes are not displayed. Chat-list coverage/cache may be incomplete; no iOS typecheck or runtime test. Offline media and other native gift screens may still fetch. Do not claim complete/offline coverage.
- [ ] **BUG-GIFT2** — Code changed: owner list retains hidden gifts with hidden badge and native hidden icon; QR omits hidden gifts; account-peer guard remains. Need actual iOS test of owner visibility, label, persistence, account isolation and the other-user surfaces.
- [ ] **BUG-GIFT3** — Code changed: removed clear button and handler from local collection. Remaining: verify actual native collectible item info path/initialData and self peer ownership, local-only behavior, appearance and no server actions/network. Existing gift preview opens GiftViewScreen, not requested CollectibleItemInfoScreen.
- [ ] **BUG-888** — Not implemented for true Fragment/client price and purchase date or native Collectible #N presentation. Existing local preview is intentionally labeled fictional; do not describe it as real.
- [ ] **FIX-D1** — Partial: Nexgram settings use native ItemList headers/rows with separate Gifts, Personalization, Statistics and existing Ghost sections. Collection/catalogue still use UIKit controllers; icons, complete layout and 1:1 styling require a native UI audit and iOS testing.
- [ ] **FIX-STAT** — Draft code: Postbox scan of locally indexed chat-list histories and native ItemList screen, totals, media categories, 7/30 calendar days, active chat union, top five, most active day, textual daily bars and refresh. Snapshot cached only for the open screen; a persistent SGSimpleSettings/Postbox cache and graphical UIKit bar chart are not implemented. History holes/unindexed chats limit counts. Scanning an entire account in one Postbox transaction can block the database; batch it and add cancellation. No iOS typecheck, performance or runtime verification; do not claim feature complete.
- [ ] Build and runtime verification: iOS SDK/Xcode unavailable here. Build, run on device, test offline after clearing caches, scanning, two accounts and persistence. Linux Swift 6 parsed the changed files and ran isolated gift/statistics logic harnesses with mocked Postbox; these are not iOS typecheck or runtime evidence.
- [ ] Publish: ordinary push to `origin nexgram` failed: `fatal: could not read Username for 'https://github.com': terminal prompts disabled`. Remote at check was `3fef76a64d400f367476790e0d04b04e75e8b1a2`, an ancestor of this work. No force push. The changes remain unbuilt and incomplete.

---

# Архив предыдущего TODO (исторические утверждения могут устареть)

# Nexgram — статус задач

> Первый раздел — историческая запись предыдущего заказа; актуальное состояние текущего запроса приведено ниже. Пункты здесь оставлены открытыми до повторной проверки на новом SHA.

- [ ] A: убрать вход в Swiftgram Pro, сохранить код и настройки функций.
- [ ] A: видимые локализованные названия и заголовок Nexgram; display name без изменения Bundle ID.
- [ ] A: ICONS.md: пути и размеры AppIcon и команды ImageMagick.
- [ ] B: trash.fill в цвете destructive в статусе сообщения и журнале.
- [ ] C1: локальный emoji-статус и пикер, только свой аккаунт и без сети.
- [ ] C2: локальный цвет имени и штатный градиент, только свой аккаунт и без сети.
- [ ] C3: локальный номер +888 без изменений сервера.
- [ ] C4: локальное коллекционное оформление username без сети.
- [ ] C5: локальная коллекция подарков без сети, надеть, до 6 закреплений, просмотр.
- [ ] D: локальные цвета вкладок папок без изменения синхронизируемого фильтра, максимум 4 файла.
- [ ] Виджеты: безопасный реализуемый объём без изменения серверных данных.
- [ ] Финальный бинарный патч ba70f1b1..HEAD подготовлен и проверен на применимость.
- [ ] Push ветки nexgram: нет авторизации GitHub (см. SKIPPED.md).

Пропущенные или непроверенные пункты и причины — в SKIPPED.md. Галочка означает только выполненную реализацию, а не проверку сборкой.

## Запрос BUG-1…FIX-L: актуальный статус

Все пункты остаются открытыми: grep подтверждает наличие кода, но не сборку, UI или полное соответствие. Текущие изменения находятся в отдельных локальных коммитах; новая сборка и устройство не проверены.

- [ ] BUG-1: часть русских/английских подписей заменена, но полный аудит всех экранов и локализаций не завершён. Примеры: `Swiftgram/SGSettingsUI/Sources/NexgramCollectionController.swift:49`, `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreenSettingsActions.swift:235`.
- [ ] BUG-2: QR подписывается на обновления своего peer `submodules/TelegramUI/Components/Chat/ChatQrCodeScreen/Sources/ChatQrCodeScreen.swift:1716,1862,1962`; профиль, список чатов, карточка и кэш в целом не диагностированы и не проверены.
- [ ] BUG-3: реализована оценка по таблице в `Swiftgram/SGPeerInfoRows/Sources/SGPeerInfoRows.swift:14,57,131`; прежний вызов даты отключён в `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoData.swift:1591`. Для ID за границами таблицы нет оценки; сборка и UI не проверены.
- [ ] FIX-D: экран использует родные `ItemListSwitchItem` / `ItemListDisclosureItem` (`Swiftgram/SGItemListUI/Sources/SGItemListUI.swift:188,194`), новые блоки разделены секциями `Swiftgram/SGSettingsUI/Sources/SGSettingsController.swift:48,374,376`; точное соответствие 1:1 не проверено.
- [ ] FIX-E: видимые дубли оформления убраны, штатный профильный вход сохранён. В `submodules/TelegramUI/Components/Settings/PeerNameColorScreen/Sources/UserApperanceScreen.swift:513,1179,1224` закрыты пути покупки и части запросов в режиме предпросмотра; полный offline-аудит пикера и соответствие UX не доказаны.
- [ ] FIX-F: меню и сохранение `+888` — `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreenSettingsActions.swift:222,234,237,248,251`; отображение в своих настройках — `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoSettingsItems.swift:490`. Проверка сценариев и сборки не выполнена.
- [ ] FIX-G: один бесплатный пункт и default `submodules/TelegramUI/Sources/AppDelegate.swift:1041`; графика утки помещена в `Telegram/Telegram-iOS/Swiftgram.icon/Assets/NexgramArtwork.png` и `Telegram/Telegram-iOS/DefaultAppIcon.xcassets/AppIconLLC.appiconset/Swiftgram.png` (1024×1024). Источник 180×180 увеличен, оригинал высокого разрешения не найден; сборка и реальный выбор не проверены.
- [ ] FIX-H: карточка остаётся собственной, а не штатной. В `submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift:9,150,155` введён лимит шести закреплений. Выбор из каталога больше не делает повторную загрузку (`Swiftgram/SGSettingsUI/Sources/NexgramGiftCatalog.swift:210`), однако сам каталог и ввод ссылки пока используют сеть, хранилище — Postbox.
- [ ] FIX-I: внесён офлайн-конструктор `submodules/TelegramUI/Components/Settings/CollectibleItemInfoScreen/Sources/CollectibleItemInfoScreen.swift:301,306,433,730`; собственные значения и флаг проверяются в `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoProfileItems.swift:181,192,202,208`. Цена вымышленная, дата — добавления, не покупки, не подтверждают владение. Полноценные оформление/блеск, сборка и UI не проверены.
- [ ] FIX-J: переподписка и раскладка с учётом изменения геометрии и наиболее разнесённых точек — `submodules/TelegramUI/Components/PeerInfo/PeerInfoCoverComponent/Sources/PeerInfoGiftsCoverComponent.swift:287,308,338`. Условия отображения в `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoHeaderNode.swift:2519`, `submodules/TelegramUI/Components/PeerInfo/PeerInfoVisualMediaPaneNode/Sources/GiftsListView.swift:1151`. Визуальная раскладка и анимация не проверены на устройстве; синхронизация с музыкой сохранена.
- [ ] FIX-K: QR отображает закреплённые записи предпросмотра и позволяет менять закрепление существующих записей (`submodules/TelegramUI/Components/Chat/ChatQrCodeScreen/Sources/ChatQrCodeScreen.swift:1246,1901,1986,2112`). Используются встроенные миниатюры или заглушка, без дополнительной загрузки. Не добавляет новый экземпляр из сети и пока не показывает серверные закреплённые подарки; компиляция/сканирование и UX не проверены.
- [ ] FIX-L: добавлен черновой экспорт изображения в системный share/save (`submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoProfileItems.swift:215`, `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreen.swift:4862,4872,4877,4920`). Нужен реальный публичный username; защита копирования не обходится. Снимок зависит от текущего состояния шапки, а корректность всех элементов/подарков и сохранения не проверена.
- [ ] Общее: полный аудит рендеринга своего peerId/флага и отсутствия сети не завершён. Существующий каталог/Fragment использует сеть, подарки хранятся в Postbox, а не SGSimpleSettings.
- [ ] Push `nexgram`: авторизация с правом записи недоступна; новые коммиты только локальные.
- [ ] Проверки: нет Xcode/Swift/iPhone; `tests/nexgram_profile_static_checks.py`, tree-sitter и `git diff --check` не являются typecheck или UI-тестом. Тест скриншотов — на iPhone не проверено.

## Продолжение после `25e128e0`: по-прежнему открыто

- [ ] Штатный `GiftViewScreen` для точного локального экземпляра и безопасные действия: не реализованы. Его текущие пути рендеринга и инициализации могут запускать сетевые загрузки; локальное владение подделывать нельзя.
- [ ] Надёжная идемпотентная миграция Postbox → SGSimpleSettings с сохранением порядка, состояния и времени: не реализована, старые данные не изменялись.
- [ ] QR: прямое открытие точного экземпляра, гарантированное изображение и сканирование на устройстве не реализованы/не проверены. Статический экспорт QR переключён с JPEG на PNG, добавлена обработка ошибок записи; это не равно сохранению в Фото или проверке сканирования.
- [ ] Орбита и пульсация с учётом музыки: не реализованы, прежний hover/wiggle остаётся частичной анимацией.
- [ ] Финальная iOS-сборка и тесты на iPhone, включая offline и миграцию: не выполнены.

Linux Swift 6.0.3 установлен только для синтаксического `swiftc -frontend -parse`, это не typecheck, Xcode или iOS-сборка.

## Продолжение после `439dbd31` — исходники, без iOS-проверки

- [ ] Штатный экран: добавлен режим `localGift` и локальное меню, профиль и QR передают сохранённый экземпляр. Серверные действия в этом режиме заблокированы. Зависимости ресурсов анимации от MediaBox и сетевых загрузок не устранены; гарантии показа модели и узора после очистки кэша без сети нет.
- [ ] Миграция: написаны версионированный blob в SGSimpleSettings, однократное чтение Postbox с проверкой декодирования и порядка, резерв старой коллекции и сериализация операций через транзакции Postbox. Проверено только на Swift-моделях с подставными Postbox/SGSimpleSettings, не на настоящей базе и не после перезапуска iOS.
- [ ] QR: добавлены открытие точного экземпляра, обновление закреплений, сохранение PNG в Фото и проверка распознавания URL через Core Image; на iOS не проверено. Для своего профиля без публичного username экспорт не выполняется.
- [ ] Анимация: написаны вращение и пульсация с сохранением фазы при паузе; не проверено на iPhone и не синхронизировано с BPM трека. На полном круге подарки могут пересекать кнопки и текст.
- [ ] Xcode typecheck, сборка IPA, Photos permissions, сканирование внешней камерой, две перезагрузки и offline с очищенным кэшем не проверены.

## Отчёт C1–C10 — незавершённая работа, продолжать с C9

- [ ] C4: отображение локального владельца переведено в одну штатную строку. Полное соответствие карточки и работа на устройстве не подтверждены.
- [ ] C9: переключатели Ghost Mode перенесены в штатный экран конфиденциальности. Пункт Nexgram и остальные самодельные экраны ещё существуют: не удалять вход до переноса сохраняемых функций и подарков.
- [ ] C1: убран искусственный чёрный цвет, старое сохранённое значение не стирается, но игнорируется. Остальные поверхности и подлинность всей палитры не проверены.
- [ ] C2: кнопка QR не переведена на штатный список полной локальной коллекции.
- [ ] C3: убрана самодельная кнопка добавления имени из профиля, переход имени ведёт в штатную настройку. iOS не проверена.
- [ ] C5: статистика ещё находится в профиле и модовом меню; не переносить на другой экран ценой потери существующего графика.
- [ ] C6–C7: действующие реализации Premium/Business не удовлетворяют требованиям; локальное сохранение бизнес-переключателей и отсутствие серверных запросов не доказаны.
- [ ] C8: неизвестная цена на карточке предпросмотра скрыта, но формат и перенос управления не завершены.
- [ ] C10: Wear/Transfer/Sell/Pin/Hide и их единое хранилище не соответствуют полному ТЗ и не проверены.
- [ ] Сборка iOS и проверка на устройстве отсутствуют. Статический grep и Linux Swift parser/mock harness не являются iOS typecheck или тестом.
- [ ] Push в origin/nexgram отклонён из-за отсутствия учётных данных; ветка не обновлена.

## Продолжение C1–C10: HEAD после локальных правок

Ни один пункт не объявляется закрытым без iOS typecheck, сборки и проверки на устройстве; перечислены исходники, не доказательство работающего UI.

- C1: убран синтетический чёрный и глобальное изменение насыщенности; local palette также отражён обводкой QR-аватара. Нужны проверка всех reply/name/profile поверхностей, контраста QR и штатных emoji-фонов.
- C2: QR открывает штатный список собственных подарков, местный список использует общее хранилище; проверить пустую коллекцию, фильтры, прокрутку и открытие конкретного объекта.
- C3: удалён самодельный add-username; переход направлен в штатный username setup. Проверить тап и отсутствие прежней строки на устройстве.
- C4: для локального предмета используется штатная единственная строка owner с текущим peer. Проверить все поля, редкость и нативную карточку на устройстве; серверный объект не менялся.
- C5: вход в графический экран перенесён в настройки, профильная вкладка не добавляется; проверить графики и существующие переходы.
- C6/C7: экран Premium/Business переключён на штатный с защитами сетевых действий и локальными business toggles. Не доказано полное отсутствие косвенной сети, сборка и отображение; проверить подписочный вид и цену на устройстве. Переключатели не включают серверные возможности.
- C8: неизвестная цена скрывается; проверить штатный экран Fragment, дату и копирование, сценарий изменения номера.
- C9: общий модовый вход скрыт, Ghost и переключатель preview в Privacy, статистика — в Settings. Проверить, что все требуемые пути перенесены и модовые вкладки отсутствуют, а штатные не затронуты.
- C10: местные Wear, Transfer, TON Sell, Pin/Unpin и Hide подключены к штатной карточке и локальному хранилищу. Проверить glitter, метку скрытого, общий лимит с настоящими подарками, работу штатных переходов и отсутствие косвенных запросов. Записи не удалялись.

## Nexgram / импорт / настоящий QR Studio — проверка на устройстве

- Строка Nexgram восстановлена с утиным изображением; экраны папок, списка чатов, историй и перевода в этот раздел не возвращались. Записи коллекции и пользовательские настройки не сбрасывались.
- Добавление из настроек валидирует HTTPS и `tg://nft?slug=...`, запрашивает конкретный slug и показывает artwork перед сохранением. Ошибки и таймаут имеют сообщения; реальный ответ Telegram и UI не проверены.
- Переключатель влияет только на кнопку добавления в подарках профиля. Локальный список и каталог не скрываются; проверить оба положения на устройстве.
- Ветка настроек открывает `QrStudioScreen`; его панель объединяет серверные и локальные уникальные подарки, блокирует серверный share-theme для локального предмета, расположение миниатюр вынесено за пределы карточки. Сохранение копирует миниатюры с экрана: если ресурс ещё не отрисован, в изображении может оказаться пустая миниатюра. Медиа и QR необходимо проверить на iPhone и вторым сканером. Серверные подарки загружаются штатно, по страницам; модель/узор отсутствующих метаданных не могут быть показаны в QR.
- Сохранённый локальный предмет открывается через `GiftViewScreen`; управление и повторное открытие проверить после перезапуска. Владение не меняется. Если соединение отсутствует, сохранение модели/узора офлайн может завершиться частично.
- Swift parser, статические проверки и отдельные Linux-тесты логики с моками не являются iOS typecheck, IPA, реальными сетевыми запросами, проверкой интерфейса, перезапуска или сканирования.
