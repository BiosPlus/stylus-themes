# OLED Themes

Per-site true-black, anti-burn-in website themes compiled into individual Stylus UserCSS files (`<domain>.user.css`) plus a combined Firefox `userContent.css` fallback — with zero external build dependencies.

## Install in Stylus

1. Install the [Stylus](https://add0n.com/stylus.html) browser extension.
2. Enable GitHub Pages for your repository (**Settings → Pages → Source: GitHub Actions**) and push to `main`.
3. Open your deployed Pages site (`https://BiosPlus.github.io/stylus-themes/`) and click the **Stylus | Install** badge next to any site you want, or open `https://BiosPlus.github.io/stylus-themes/<domain>.user.css` directly.
4. Stylus tracks each theme's `@updateURL` independently and pulls new CalVer builds automatically.

> **Firefox native fallback:** Copy `dist/userContent.css` into your Firefox profile's `chrome/userContent.css` directory.

## Adding a New Site Theme with an AI Agent

1. Open the target website in your browser and open DevTools Console.
2. Paste and run the contents of [`tools/extract-tokens.js`](tools/extract-tokens.js).
   - It extracts color CSS custom properties from `:root` and accessible stylesheets plus the top 25 non-transparent background surfaces, and copies the JSON snapshot to your clipboard.
3. Paste the JSON snapshot into your AI coding agent and ask it to add or update `sites/<domain>.css` following [`AGENTS.md`](AGENTS.md).
4. The agent writes `sites/<domain>.css` and verifies the build with `./scripts/build.sh`.

## Local Development & Testing

Build all per-site UserCSS files:

```bash
./scripts/build.sh
```

Build and serve `dist/` locally for Stylus live reload (uses `caddy` if installed, otherwise `npx --yes serve`):

```bash
./scripts/dev.sh
```

Then open `http://127.0.0.1:8080/<domain>.user.css` in your browser to install/reload a local theme in Stylus.

## Repository Layout

```text
sites/                   # One isolated .css theme per primary domain
scripts/build.sh         # Compiles sites/*.css -> dist/<domain>.user.css & dist/userContent.css
scripts/dev.sh           # Builds and serves dist/ locally
tools/extract-tokens.js  # Browser DevTools Console token & surface extractor
.github/workflows/       # Builds and deploys per-site themes + install badges to GitHub Pages
AGENTS.md                # Operating rules for AI coding agents
```
