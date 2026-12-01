# Content Generation

This app ships with a fully offline content package under `content/v2026.08.08/`.
The website is the editorial source; generated text is bundled into the app binary.

> The sync generator now parses post frontmatter more carefully, so quoted descriptions, tag arrays,
> and multiline fields no longer truncate the article list. Regenerate after changing website copy.

## Regenerate Bundled Content

This project includes one self-contained content generator.

### Node.js

```bash
cd "/Users/danglei/Documents/vibe coding/realwuhan-app"
npx tsx scripts/generate-content-package.ts
```

### TypeScript

```bash
cd "/Users/danglei/Documents/vibe coding/realwuhan-app"
npx tsx scripts/generate-content-package.ts
```

The command rewrites:

- `content/v2026.08.08/articles/`
- `content/v2026.08.08/articles.json`
- `content/v2026.08.08/places.json`
- `content/v2026.08.08/tips.json`
- `content/v2026.08.08/content-manifest.json`

The generator pulls article markdown from the local website repo at `/Users/danglei/Documents/vibe coding/武汉对外/src/content/posts/`.
It preserves `canonicalURL`, description text, tags, and dates from post frontmatter when present; otherwise it falls back to `https://realwuhan.com/posts/<slug>.html`.
Article body text is stored in a single offline-ready text block so the app can read it without downloading the website page.

## Rebuild the App

1. Run the generator above after changing website copy.
2. Open `RealWuhan.xcodeproj` in Xcode.
3. Build and run. All content comes from the bundle.

## Content Contracts

- `canonicalURL` is the single source of truth for external links.
- `website` stays `https://realwuhan.com`.
- Keep article detail text in offline-ready form; do not require media downloads for MVP reading.
