# Иконки Nexgram

Фактические ассеты в commit-основе (имена файлов `Swiftgram.png` и `Swiftgram.icon` сохранены для совместимости ссылок проекта; содержимое уже заменено ранее). Существующие пользовательские изображения не перезаписываются этой инструкцией.

- `Telegram/Telegram-iOS/DefaultAppIcon.xcassets/AppIconLLC.appiconset/Swiftgram.png` — 1024×1024 px
- `Telegram/Telegram-iOS/SGBeta.alticon/SGBeta@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGBeta.alticon/SGBeta@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGBlack.alticon/SGBlack@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGBlack.alticon/SGBlack@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGDay.alticon/SGDay@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGDay.alticon/SGDay@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGDefault.alticon/SGDefault@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGDefault.alticon/SGDefault@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGDucky.alticon/SGDucky@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGDucky.alticon/SGDucky@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGGlass.alticon/SGGlass@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGGlass.alticon/SGGlass@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGGold.alticon/SGGold@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGGold.alticon/SGGold@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGInverted.alticon/SGInverted@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGInverted.alticon/SGInverted@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGLegacy.alticon/SGLegacy@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGLegacy.alticon/SGLegacy@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGNeon.alticon/SGNeon@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGNeon.alticon/SGNeon@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGNeonBlue.alticon/SGNeonBlue@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGNeonBlue.alticon/SGNeonBlue@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGNight.alticon/SGNight@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGNight.alticon/SGNight@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGPro.alticon/SGPro@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGPro.alticon/SGPro@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGSky.alticon/SGSky@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGSky.alticon/SGSky@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGSparkling.alticon/SGSparkling@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGSparkling.alticon/SGSparkling@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGTitanium.alticon/SGTitanium@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGTitanium.alticon/SGTitanium@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/SGWhite.alticon/SGWhite@2x.png` — 120×120 px
- `Telegram/Telegram-iOS/SGWhite.alticon/SGWhite@3x.png` — 180×180 px
- `Telegram/Telegram-iOS/Swiftgram.icon/Assets/NexgramArtwork.png` — 1024×1024 px
- `Telegram/Watch/App/Assets.xcassets/AppIcon.appiconset/Swiftgram.png` — 1024×1024 px
- `Telegram/WatchApp/tgwatch Watch App/Assets.xcassets/AppIcon.appiconset/Swiftgram.png` — 1024×1024 px

`Telegram/Telegram-iOS/Swiftgram.icon/icon.json` — конфигурация Icon Composer; `Telegram/Telegram-iOS/Swiftgram.icon/Assets/Default@3x 2.svg` — векторный слой без фиксированного размера в пикселях. Contents.json рядом с appiconset задают назначение 1024×1024. Каталоги демонстраций и third-party не являются иконками приложения.

## Пример генерации

Запускать в отдельной папке. Пример создаёт белую букву N на #2AABEE и варианты, не меняя ассеты проекта. Шрифт DejaVu Sans Bold должен быть установлен; на другой ОС замените `-font` на доступный.

```sh
magick -size 1024x1024 xc:'#2AABEE' -gravity center -font DejaVu-Sans-Bold -pointsize 760 -fill white -annotate +0+0 'N' icon-1024.png
magick icon-1024.png -resize 180x180 icon-180.png
magick icon-1024.png -resize 120x120 icon-120.png
```

Перед подстановкой используйте размеры из списка выше, сохраните исходники и настройте Icon Composer отдельно. Команды заменяют файлы с указанными выходными именами в текущей папке.
