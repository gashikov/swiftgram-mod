from pathlib import Path

core = Path('submodules/TelegramCore/Sources/TelegramEngine/SGMod/NexgramLocalGifts.swift').read_text()
settings = Path('Swiftgram/SGSimpleSettings/Sources/SimpleSettings.swift').read_text()
draft = core.split('// DRAFT ONLY: Rule storage', 1)[1]
assert 'sourceGiftId: Int64' in draft
assert '$0.enabled && $0.sourceGiftId == sourceGiftId' in draft
assert 'guard isIncoming else { return nil }' in draft
assert 'account.peerId.toInt64()' in draft
assert 'store.version == 1' in draft
assert 'ids.insert(rule.sourceGiftId).inserted' in draft
assert 'nexgramGiftAppearanceRulesLimit' in draft
assert 'giftAppearanceRulesV1' in settings
for forbidden in ['sendStarGift(', 'transferStarGift(', 'updateMessage(', 'deleteMessage(']:
    assert forbidden not in draft
print('PASS: draft source invariants (not a compilation or runtime test)')
