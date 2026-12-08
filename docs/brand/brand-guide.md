# Ayna: brand guide

Status: first version, written for the owner to accept or change. Nothing here
has been checked with a lawyer, a trademark office or a domain registrar.

## 1. The name

**Ayna** (written آینا in Persian and آينا in Arabic) is the Turkish word for "mirror". It comes from Persian آینه (āyene), which Urdu has as آئینہ (āina), so speakers of Persian, Urdu and the Turkic languages hear "mirror" in it; Arabic speakers do not (Arabic says مرآة). The Persian and Arabic spellings are brand spellings, not the everyday word. The Latin spelling "Ayna" stays the brand in every language and script.

Why it fits:

- A mirror shows you yourself, as you are. The app is a record you keep of
  your own device, to look at honestly. It is not a window onto someone else.
- A mirror stands in the open. The app is built the same way: it never hides,
  and it shows a sign while it records.
- It is short (two syllables, four letters) and easy to say: "AY-na" in
  English, «آینا» in Persian, «آينا» in Arabic. It needs no explanation of
  spelling in any of the three.

### The name in Arabic

In Arabic the name is written «آينا», with Arabic yeh (ي), not the Persian
yeh (ی) used in «آینا». Keep Arabic text in Arabic orthography throughout.

Take care with the spelling. «أينا» (with hamza on the alef, no madda) is an
ordinary Arabic word meaning "which of us". The spelling with madda, «آينا»,
is what makes the name read as a name; do not drop the madda in titles, store
listings or logos.

`[OWNER: have a native Arabic speaker confirm that «آينا» reads well and has
no unwanted association in each target market, before the name is final.]`

The name, the trademark and the domain have **not** been checked. That is the
owner's decision (section 9).

### Alternatives considered

Openly, Daybook, Logbook, Tally, Glance. They were considered and set aside in
favour of Ayna. Nothing is claimed here about whether any of them, or Ayna
itself, is available as a name, a trademark, a store listing or a domain.

## 2. Positioning, in one sentence

Ayna is an open, consent-based record of a device's screen, kept sealed on the
device itself, for people who want to audit their own device or one whose user
knows and agrees.

## 3. Taglines

Primary:

- EN: **An open record of your screen, kept on your device.**
- FA: **سابقه‌ای آشکار از صفحه‌ی شما، فقط روی دستگاه خودتان.**
- AR: **سجلٌّ واضح لشاشتك، يبقى على جهازك.**

Alternatives (EN):

- A mirror for your screen. Visible, private, yours.
- See what your device did, without anyone else seeing it.
- Recording that never hides.

Alternatives (FA):

- آینه‌ای برای صفحه‌ی شما؛ آشکار، خصوصی، مال خودتان.
- ببینید دستگاهتان چه کرده است، بی‌آنکه کس دیگری ببیند.
- ثبتی که هیچ‌وقت پنهان نیست.

Alternatives (AR):

- مرآة لشاشتك؛ واضحة وخاصة وملكك.
- اطّلع على ما فعله جهازك، دون أن يراه أحد غيرك.
- تسجيلٌ لا يختبئ أبدًا.

## 4. Colours

| Name | Hex | Use |
| --- | --- | --- |
| Teal | `#1F6F6B` | Brand colour and the app theme's seed colour. Icon background, buttons, headings on paper. |
| Paper | `#F7F3EA` | Warm background; the mirror ring and glare strokes; text on teal. |
| Coral | `#FF7A59` | The "recording light" dot, and small graphic accents. Never text. |
| Deep teal | `#0E2F2D` | Body text on paper, the mono logo on light backgrounds, dark-mode background. |

### Contrast (WCAG 2.x relative luminance, computed)

| Pair (foreground on background) | Ratio | Verdict |
| --- | --- | --- |
| Paper `#F7F3EA` on teal `#1F6F6B` | **5.35 : 1** | Passes AA for body text (4.5 : 1) |
| White `#FFFFFF` on teal | 5.92 : 1 | Passes AA |
| White `#FFFFFF` on coral `#FF7A59` | **2.57 : 1** | Fails AA for text (needs 4.5; 3.0 even for large text) |
| Deep teal `#0E2F2D` on coral | 5.59 : 1 | Passes AA, if text on coral is ever unavoidable |
| Deep teal on paper | 12.96 : 1 | Passes AAA |
| Teal on paper | 5.35 : 1 | Passes AA |
| Coral on paper | 2.32 : 1 | Fails for text and thin lines |
| Coral on teal | 2.31 : 1 | Fails for text; acceptable only for the icon's dot, a graphic |

Rules that follow:

- **Coral never carries text**, in either direction (white on coral, coral on
  paper or teal). If a coral surface ever needs a label, use deep teal.
- The coral dot is a symbol, not a message. It must never be the only thing
  that says "recording"; words and the system's own sign say it too.
- Teal text on paper passes, but deep teal is more comfortable for long
  reading.

## 5. Typography

- **The app bundles Vazirmatn** (Regular, Medium and Bold), an open-source
  typeface released under the SIL Open Font License. The files and the licence
  text (`OFL.txt`) are in `packages/auditor_lib/assets/fonts/` and are declared
  in that package's `pubspec.yaml`. They ship with the app, so no screen
  fetches a font from the network.
- One family covers all three languages: Latin letters and digits, Arabic
  letters and digits, and Persian letters and digits. Use it for English,
  Arabic and Persian alike.
- The landing page (`site/`) is different: it uses system fonts only and loads
  no font file, so it makes no font download. That stays true.
- Headings: semibold, sentence case. Arabic and Persian have no case,
  so no capitals trick there.
- Persian text uses the zero-width non-joiner where the language needs it
  («می‌شود», «صفحه‌ی»). Write Arabic with Arabic letters only (ي ك ة), never
  the Persian forms (ی ک).

## 6. Logo

Files, all in `brand/`:

| File | Use |
| --- | --- |
| `ayna-icon.svg`, `ayna-icon-1024.png` | The full icon: the mark on a teal rounded square. App icons, store listings, avatars, a website header. |
| `ayna-mark.svg`, `ayna-mark-1024.png` | The mark alone, in paper colour, for placing on teal or deep teal. It is invisible on a light background. |
| `ayna-mark-mono-dark.svg` | One-colour mark in deep teal, for light backgrounds, print, stamps. |
| `ayna-mark-mono-light.svg` | One-colour mark in a light colour, for dark or photographic backgrounds. |
| `store/play-icon-512.png` | The 512 x 512 icon Google Play asks for. |

The mark: a warm-white ring (the mirror) with two short glare strokes, and a
coral dot at the upper right, outside the ring: the recording light that shows
the mirror is on.

- **Clear space:** keep a margin at least as wide as the coral dot's diameter
  (about one fifth of the mark's width) on every side.
- **Minimum size:** 16 px wide. At that size prefer the full icon or a
  one-colour version, where the glare strokes would blur.
- **Do:** put the full icon or the paper mark on teal or deep teal; use the
  mono files for one-colour print.
- **Do not:** recolour the dot; remove the dot (it carries the meaning);
  rotate, stretch, outline or add shadows; put the paper mark on a light or
  busy background; add a lock, an eye or a magnifier; use it in a way that
  suggests hiding or watching someone.

## 7. Voice and tone

Plain, honest, calm. Short sentences. Say what the app does, then what it does
not do. Admit platform limits instead of smoothing them over.

Say: "record", "keep", "your own device", "with everyone's knowledge",
"visible", "on your device", "sealed", "you choose".

Avoid: "spy", "spyware", "stealth", "hidden", "undetectable", "track
secretly", "monitor without them knowing", "catch", "expose", and any promise
of security the code does not give ("unbreakable", "military-grade"). Never
market it for watching a partner, an employee or a child without their
knowledge; say plainly that it is not for that.

Persian keeps the same register: polite and direct, not bureaucratic. Prefer
«ثبت», «آشکار», «روی دستگاه»; avoid «جاسوسی», «مخفیانه», «شنود».

Arabic is Modern Standard Arabic, plain and calm, not a word-for-word copy of
the English. Prefer «سجل», «واضح», «على جهازك», «بموافقة الجميع»; avoid
«تجسس», «مراقبة سرية», «اصطياد» as things the product does (they appear only
to say that the product is not for that).

## 8. App icon notes per platform

All icons come from one generator, `app/tool/make_brand_assets.dart`.
Regenerate with:

```
cd app && dart run tool/make_brand_assets.dart
```

It writes the SVGs and 1024 px PNGs in `brand/`, the Play 512 px icon, the
Android launcher icons (an adaptive icon with a monochrome layer for themed
icons, plus plain sizes) and the one-colour status-bar icon of the capture
notification, the web favicon and 192/512 icons with maskable versions, the
macOS icon sizes (the body sits inside a margin, as Apple's icons do) and the
Windows `.ico`. Do not edit generated files by hand: change the script and
regenerate.

- **Android:** adaptive icon, teal background, paper mark. The notification
  icon must be a single-colour silhouette, so the coral dot is white there.
- **Web:** the 64 px favicon is small; judge it at actual size. Maskable
  icons keep the mark inside the safe zone.
- **macOS:** rounded square with a margin.
- **Windows:** `.ico`.
- **Linux:** `app/linux/runner/resources/app_icon.png` (256 px), installed
  next to the app's data and set as the window icon by the runner. A
  desktop entry and icon theme files for packaging (Flatpak, Snap, .deb) do
  not exist yet; add them with the package format you choose.

## 9. Decisions that belong to the owner

- Whether to keep the name Ayna; trademark and domain checks in the countries
  where it will be offered.
- Whether Vazirmatn stays the app's one typeface (it is bundled now).
- Arabic: a native-speaker check of the name «آينا» and of the Arabic texts in
  the target markets (section 1).
- Company name, public contact address, website domain: all texts use
  `[OWNER: ...]` placeholders until you decide.
