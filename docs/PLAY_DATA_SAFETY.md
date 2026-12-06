# Play Console Data safety answers: Realm Idle Legends

These answers match `resources/PRIVACY_POLICY.txt` (the in-game policy) and the shipped code. Game code makes no network calls; the Python harness enforces this (no HTTPRequest, HTTPClient, sockets or WebSocket in shipping scripts).

Play's rule: data that is processed only on the device and never sent off it is **not** "collected". Everything the game itself stores is in that category:
- the save and backups
- settings
- purchase tokens remembered for de-duplication
- the optional on-device play-stat counters (Settings > Privacy & data, which the player can view, clear or turn off)

## A. As shipped (ADS_LIVE = false)
**Does your app collect or share any of the required user data types?** **No.**
- No data collected, no data shared.
- Purchases go through Google Play Billing, which Google handles under its own policies. The game receives the purchase record, verifies it on the device and never transmits it.
- Security section: not applicable. You may still state that users can delete their data: Settings > Reset all progress, or uninstalling, removes it.

## B. After rewarded ads go live (ADS_LIVE = true, Google AdMob)
Update the form **before** releasing that build. Google AdMob's own disclosure guidance applies. Typical answers:

**Collected: Yes. Shared: Yes** (by the AdMob SDK, with Google).

| Data type | Collected | Shared | Purposes | Optional? |
|---|---|---|---|---|
| Device or other IDs (advertising ID, app set ID) | Yes | Yes | Advertising or marketing, Analytics, Fraud prevention, security and compliance | Players can reset or delete the advertising ID in Android settings. Ads themselves are opt-in. |
| Approximate location (derived from IP) | Yes | Yes | Advertising or marketing, Fraud prevention | — |
| App interactions (ad views and taps) | Yes | Yes | Advertising or marketing, Analytics | — |
| Diagnostics (crash logs and performance for the ads SDK) | Yes | Yes | Analytics, Fraud prevention | — |

Also required:
- Data is encrypted in transit: **Yes** (the SDK uses HTTPS).
- **Ads declaration:** "Contains ads" = Yes.
- **Consent:** UMP / GDPR messages are configured in AdMob and shown before any ad request where required (see MONETIZATION_SETUP.md section 4).

## C. What is never collected
Name, email, phone, precise location, contacts, photos or videos, audio, files, calendar, health, financial info (Google processes payments), web history and messages. The game has no accounts, chat or multiplayer.

## Kids / target audience
13+. Not directed at children under 13. If this ever changes, the Families policy and AdMob child-directed settings apply.

## Privacy policy URL
Host `docs/privacy-host/index.html` over HTTPS (see `docs/PRIVACY_HOSTING.md`) and paste the URL into Play Console > App content > Privacy policy.
