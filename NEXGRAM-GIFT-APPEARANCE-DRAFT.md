# Incoming gift appearance — incomplete draft, not a release

Base: iOS test branch commit 4ea70078b8987e2f10f9fdf94f2156e97e245159.

Implemented only an unconnected rule data layer: account-keyed local preferences,
versioned encoding of the exact unique gift metadata, source gift ID, enabled
flag, transaction-serialized update/remove helpers, and a pure selection helper.
The rule store refuses to overwrite malformed data. The change is inert: no UI
or chat reads it, so existing messages continue to show the original gift.

Not implemented: rule settings, catalogue selection, link loading workflow,
side-by-side animation preview, message drawing override, details screen,
original action, immediate refresh, or forwarding verification. No complete
feature or IPA is provided. Do not present this draft as meeting the request.

Validation: whitespace and syntax parsing only; Python checks source text and
not behavior. No Swift typecheck, iOS build, simulator/device or UI tests ran.
UserDefaults persistence and account isolation are not runtime-proven; iOS
backups can copy local preferences. Storage may require future migration.
