# Incoming gift appearance — experimental iOS implementation

Base: test branch commit 4ea70078b8987e2f10f9fdf94f2156e97e245159.

This is source code for account-partitioned ID-keyed appearance rules, a UI
with catalogue, local collection and link selection, dual preview, local chat
rendering and an original-message action. It intentionally does not mutate the
underlying message or invoke gift purchase/transfer APIs. Source-level checks
only: there has been no Swift typecheck, iOS build, simulator or iPhone test.
The feature is therefore NOT VERIFIED and could fail to compile or work.

Required device checks: choose two source gifts with same price and verify ID
matching; preview and save a link; check the real model and backdrop in the
existing message, sender/date and congratulation; tap appearance then original;
toggle, edit source/appearance and delete; restart; two accounts; forwarding;
old and new messages; network unavailable and media-fetch errors. Check that no
other account, server message, real owner or Stars balance changes. Only the
real user/device can confirm these behaviors. UserDefaults can be included in
system backups and is not proof of binding to one physical device.
