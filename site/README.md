# Ayna landing page

A static, self-contained, trilingual (English, Arabic, Persian) site. No build
step, no dependencies, no external fonts, scripts or trackers.

## Files

- `index.html`: the landing page.
- `privacy.html`: the privacy policy in all three languages on one page, each
  in its own `<section id="en|ar|fa" lang=".." dir="..">`, with a small
  language nav at the top. Stores need a public policy URL; this is that page.
- `assets/site.css`: the styles shared by both pages (light and dark mode,
  reduced motion, right-to-left support).
- `assets/*.svg`: copies of the SVGs from `../brand/`; re-copy them if the
  brand files change (`cd app && dart run tool/make_brand_assets.dart`).

## Preview

Open `index.html` in a browser, or from this folder run

```
python -m http.server 8080 --bind 127.0.0.1
```

and visit http://127.0.0.1:8080/ (and http://127.0.0.1:8080/privacy.html).

## Languages

- English is the default and is what shows with scripts off.
- With scripts on, a language switch (three buttons, `aria-pressed`) in the
  header changes the page between English (`lang="en" dir="ltr"`), Arabic
  (`lang="ar" dir="rtl"`) and Persian (`lang="fa" dir="rtl"`). The choice is
  kept in the browser's `localStorage` on the visitor's own device (key
  `ayna-lang`); nothing is sent anywhere.
- `index.html?lang=ar` and `index.html?lang=fa` open the page directly in that
  language (and `?lang=en` in English). The URL takes priority over the stored
  choice.
- Arabic text uses Arabic letters (ي ك), Persian text Persian letters (ی ک).
  Keep it that way when editing.

## Privacy policy

- The privacy links on `index.html` point at `privacy.html#en`, `#ar` and
  `#fa`.
- **`privacy.html` is converted by hand from the markdown policies**
  (`../docs/legal/privacy-policy-en.md`, `-ar.md`, `-fa.md`). When a markdown
  policy changes, regenerate or edit the matching section of `privacy.html`
  yourself; nothing does it automatically.
- **The policy must be final before it is published.** It is currently a draft
  awaiting legal review, with `[OWNER: ...]` placeholders (effective date,
  provider, contact, hosting, jurisdiction) still to fill. Do not publish the
  page, or give its URL to a store, until a lawyer has reviewed it, the
  placeholders are filled and the draft banner is removed.

## Other notes

- Download buttons are disabled placeholders ("Coming soon").
- All `[OWNER: ...]` texts in the footer are for the owner to fill in.
