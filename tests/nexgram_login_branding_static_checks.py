#!/usr/bin/env python3
"""Source/resource checks only, not iOS builds or UI tests."""
from pathlib import Path
import json
from PIL import Image
root = Path('submodules/TelegramUI/Images.xcassets/Auth')
assert json.loads((root/'Contents.json').read_text())['properties']['provides-namespace'] is True
asset=root/'NexgramLoginLogo.imageset'
info=json.loads((asset/'Contents.json').read_text())
for item in info['images']:
    n=int(item['scale'][0]); assert Image.open(asset/item['filename']).size==(100*n,100*n)
    assert Image.open(asset/item['filename']).getpixel((50*n,10*n))[:3] == (42,171,238)
phone=Path('submodules/AuthorizationUI/Sources/AuthorizationSequencePhoneEntryControllerNode.swift').read_text()
assert 'UIImage(bundleImageName: "Auth/NexgramLoginLogo")' in phone
assert 'self.managedAnimationNode' not in phone
sphere=Image.open('Telegram/Telegram-iOS/Resources/intro/telegram_sphere@2x.png')
plane=Image.open('Telegram/Telegram-iOS/Resources/intro/telegram_plane1@2x.png')
assert sphere.size==(300,300) and plane.size==(143,208) and plane.getchannel('A').getbbox() is None
strings=Path('Telegram/Telegram-iOS/en.lproj/Localizable.strings').read_text()
assert '"Tour.Title1" = "Nexgram";' in strings
assert '"Application.Name" = "Nexgram";' in strings
assert '"Login.PhoneGenericEmailSubject" = "Nexgram iOS error: %@";' in strings
picker=Path('Swiftgram/SGSettingsUI/Sources/NexgramLogoPicker.swift').read_text()
assert '?? "duck"' in picker and '["duck", "blue", "violet", "dark", "app"]' in picker
assert 'nexgramInternalLogo()' in Path('Swiftgram/SGPeerInfoRows/Sources/SGPeerInfoRows.swift').read_text()
print('Login branding source and image checks passed (not iOS/UI).')
