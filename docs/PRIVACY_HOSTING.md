# Hosting the Privacy Policy (HTTPS)

Play Console requires a public HTTPS URL for the privacy policy.

1. Fill in your details:
   - `scripts/data/PublisherConfig.gd`: `PUBLISHER_NAME` and `CONTACT_EMAIL` (the in-game copy fills its `{publisher}` and `{contact}` tokens from these).
   - `docs/privacy-host/index.html`: replace `[PUBLISHER NAME]` and `[CONTACT EMAIL]` with the same values. `docs/PRIVACY_POLICY.md` / `.txt` are the same text for reference.
   - If you change the package name, update the `App ID` line in `resources/PRIVACY_POLICY.txt` and the hosted page.
2. Host `index.html` on any static host, for example GitHub Pages (public repo, Settings > Pages > deploy from `main`), Netlify, Cloudflare Pages or your own site.
3. Paste the URL into Play Console > App content > Privacy policy.

Keep the hosted page, `resources/PRIVACY_POLICY.txt` and the Data safety answers in sync whenever the game's data handling changes (for example when ads go live).
