# Agent Instructions for OLED Themes

Follow these rules strictly whenever adding or updating a site theme in `sites/`.

## Workflow
1. Expect a JSON token snapshot produced by `tools/extract-tokens.js` (or raw DOM/CSS excerpts) from the user.
2. Create or update a single isolated file at `sites/<domain>.css` named after the site's primary domain (e.g., `sites/news.ycombinator.com.css`).
3. Do not edit compiled files in `dist/` directly.
4. After every edit, run `./scripts/build.sh` and confirm it exits `0` with no errors.

## Selector Hygiene
- **Tokens first:** Override the site's existing CSS custom properties (`:root`, `[data-theme]`, `[data-color-mode]`, etc.) before writing element-level rules.
- **Stable selectors only:** When direct rules are needed, use semantic HTML tags, ARIA attributes (`[role="..."]`, `[aria-label="..."]`), or stable `data-*` attributes.
- **Never target generated classes:** Do not use hashed or build-generated utility/CSS-in-JS class names (e.g., `.css-1a2b3c`, `.sc-dkzDqf`, `._1x2y3z`).

## OLED Palette & Anti-Burn-In Rules
- **Base page background:** `#000000` (pure black, pixels off).
- **Elevated surfaces** (cards, modals, inputs, dropdowns, code blocks): `#060606` to `#0c0c0c`.
- **Visual separation:** Use thin subtle borders (`1px solid #1c1c1c`) instead of bright grey panels or heavy drop shadows.
- **Primary body text:** `#cccccc` to `#d6d6d6` (avoid blinding `#ffffff` text on pure black).
- **Muted / secondary text:** `#808080` to `#999999`.
- **Static UI chrome** (fixed/sticky headers, navbars, sidebars, toolbars): dim slightly (`opacity: 0.72`) and transition to `opacity: 1` on `:hover` and `:focus-within` to reduce uneven static pixel wear.
- **Accents & badges:** Desaturate overly bright static badges, buttons, and brand accents where practical.

## Media Safety
- Never apply `filter: invert(...)` globally (e.g., on `html` or `body`).
- Never break, recolor, or invert `img`, `video`, `canvas`, `picture`, or brand `svg` elements.

## Security
- Never emit `@import` rules.
- Never emit external `http://` or `https://` URLs inside `url(...)`.
- `./scripts/build.sh` enforces both rules and will fail the build if violated.

## Multi-Domain Support
By default, `sites/<domain>.css` is wrapped in `@-moz-document domain("<domain>") { ... }`.

To match multiple domains, URL prefixes, or regex patterns from a single file, add a `@document` pragma on **line 1** of `sites/<domain>.css`:

```css
/* @document domain("example.com"), domain("example.org") */
```

Or with URL prefixes:

```css
/* @document domain("example.com"), url-prefix("https://docs.example.net/") */
```

`scripts/build.sh` strips the pragma line and wraps the file inside `@-moz-document <expression> { ... }`.
