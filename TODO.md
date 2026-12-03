# Nexgram — статус задач

> Первый раздел — историческая запись предыдущего заказа; актуальное состояние текущего запроса приведено ниже. Галочки этого раздела не подтверждают работоспособность на новом SHA.

- [x] A: убрать вход в Swiftgram Pro, сохранить код и настройки функций.
- [x] A: видимые локализованные названия и заголовок Nexgram; display name без изменения Bundle ID.
- [x] A: ICONS.md: пути и размеры AppIcon и команды ImageMagick.
- [x] B: trash.fill в цвете destructive в статусе сообщения и журнале.
- [ ] C1: локальный emoji-статус и пикер, только свой аккаунт и без сети.
- [ ] C2: локальный цвет имени и штатный градиент, только свой аккаунт и без сети.
- [x] C3: локальный номер +888 без изменений сервера.
- [ ] C4: локальное коллекционное оформление username без сети.
- [ ] C5: локальная коллекция подарков без сети, надеть, до 6 закреплений, просмотр.
- [x] D: локальные цвета вкладок папок без изменения синхронизируемого фильтра, максимум 4 файла.
- [x] Виджеты: безопасный реализуемый объём без изменения серверных данных.
- [x] Финальный бинарный патч ba70f1b1..HEAD подготовлен и проверен на применимость.
- [ ] Push ветки nexgram: нет авторизации GitHub (см. SKIPPED.md).

Пропущенные или непроверенные пункты и причины — в SKIPPED.md. Галочка означает только выполненную реализацию, а не проверку сборкой.

## Запрос BUG-1…FIX-L: актуальный статус

Все пункты остаются открытыми: grep подтверждает наличие кода, но не сборку, UI или полное соответствие. Текущие изменения находятся в отдельных локальных коммитах; новая сборка и устройство не проверены.

- [ ] BUG-1: часть русских/английских подписей заменена, но полный аудит всех экранов и локализаций не завершён. Примеры: `Swiftgram/SGSettingsUI/Sources/NexgramCollectionController.swift:49`, `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreenSettingsActions.swift:235`.
- [ ] BUG-2: QR подписывается на обновления своего peer `submodules/TelegramUI/Components/Chat/ChatQrCodeScreen/Sources/ChatQrCodeScreen.swift:1682,1820,1900`; профиль, список чатов, карточка и кэш в целом не диагностированы и не проверены.
- [ ] BUG-3: реализована оценка по таблице в `Swiftgram/SGPeerInfoRows/Sources/SGPeerInfoRows.swift:14,57,131`; прежний вызов даты отключён в `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoData.swift:1591`. Для ID за границами таблицы нет оценки; сборка и UI не проверены.
- [ ] FIX-D: экран настроек ещё не переделан целиком на родные компоненты Telegram.
- [ ] FIX-E: видимые дубли управления оформлением убраны из Nexgram; штатный вход `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreen.swift:4181,4186`. Полное отсутствие сети при редактировании и соответствие UX не доказаны.
- [ ] FIX-F: меню изменения номера и сохранение `+888` добавлены в `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoScreenSettingsActions.swift:222,234,235,246,249`; проверка пересоздания профиля, всех сценариев и сборки не выполнена.
- [ ] FIX-G: один альтернативный пункт SGDucky в `submodules/TelegramUI/Sources/AppDelegate.swift:1041`; системную default-иконку и работу выбора необходимо проверить.
- [ ] FIX-H: карточка остаётся собственной, а не штатной; сохранение подарков в Postbox и сетевой каталог не отвечают общему ограничению. Возможности и атрибуты нужно проверить на устройстве.
- [ ] FIX-I: внесён офлайн-конструктор `submodules/TelegramUI/Components/Settings/CollectibleItemInfoScreen/Sources/CollectibleItemInfoScreen.swift:301,306,433,730`; собственные значения и флаг проверяются в `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoProfileItems.swift:181,192,202,208`. Цена вымышленная, дата — добавления, не покупки, не подтверждают владение. Полноценные оформление/блеск, сборка и UI не проверены.
- [ ] FIX-J: кольцо и переподписка `submodules/TelegramUI/Components/PeerInfo/PeerInfoCoverComponent/Sources/PeerInfoGiftsCoverComponent.swift:287,325`; ограничения отображения `submodules/TelegramUI/Components/PeerInfo/PeerInfoScreen/Sources/PeerInfoHeaderNode.swift:2519`, `submodules/TelegramUI/Components/PeerInfo/PeerInfoVisualMediaPaneNode/Sources/GiftsListView.swift:1151`. Визуальная раскладка и количество не проверены; музыкальная синхронизация сохранена.
- [ ] FIX-K: обновление аватара QR в исходниках (см. BUG-2), но подарки и их добавление из QR не реализованы.
- [ ] FIX-L: экспорт NFT-карточки профиля не реализован.
- [ ] Общее: полный аудит рендеринга своего peerId/флага и отсутствия сети не завершён. Существующий каталог/Fragment использует сеть, подарки хранятся в Postbox, а не SGSimpleSettings.
- [ ] Push `nexgram`: авторизация с правом записи недоступна; новые коммиты только локальные.
- [ ] Проверки: нет Xcode/Swift/iPhone; tree-sitter и `git diff --check` не являются typecheck или UI-тестом. Тест скриншотов — на iPhone не проверено.
