# RealWuhan — App Icon Design Prompt (GPT / DALL·E / Icon Composer brief)

Rewritten against Apple's current Human Interface Guidelines for app icons
(Liquid Glass era, October 2026 revision). Key HIG facts baked into these
prompts:

- **Layered icons beat flat bitmaps.** Background layer + 1–2 foreground
  layers; the system applies specular highlights, refraction and translucency
  (Liquid Glass) automatically.
- **Clearly defined edges** on foreground shapes — no soft/feathered edges.
- **Filled, overlapping shapes** create depth; vary opacity between layers.
- **Simplicity**: minimal shapes, simple background that emphasizes the mark.
- **Illustration, not photo**; avoid thin line weights and sharp corners.
- **No text** unless essential; never decorative words.
- **Let the system do effects** — do not bake in shadows, glows, bevels.
- Provide **dark + tinted variants** with consistent core features; color
  backgrounds read best in dark mode.
- Use **vector (SVG/PDF)** foreground layers in Icon Composer; 1024×1024 grid.

---

## Primary prompt (iOS layered icon, 1024×1024)

> Layered iOS app icon for "RealWuhan", an offline travel companion for
> Wuhan, China. Two layers on a 1024×1024 square grid, designed for Icon
> Composer and Liquid Glass rendering.
>
> Background layer: deep near-black ink field (#0E0F11) with a very subtle
> vertical gradient toward #16181C, full-bleed and opaque.
>
> Foreground layer: a single bold geometric mark combining the Yellow Crane
> Tower (traditional Chinese pagoda, stacked flying eaves, reduced to clean
> filled rectangles and trapezoids) standing above three short horizontal
> bars representing the Yangtze River and Wuhan's three towns (Wuchang,
> Hankou, Hanyang). The pagoda is a filled white shape (#FFFFFF); the three
> river bars are the same white at 60% opacity, slightly overlapping the
> tower's base so the layers read as stacked planes with clear, crisp edges.
>
> Style: flat vector, filled overlapping shapes, generous negative space,
> mark centered inside the iOS squircle safe area. No text, no letters, no
> gradients on the mark, no drop shadows, no bevels, no glow, no photographic
> texture — depth comes from layer separation and opacity, which the system
> will render with Liquid Glass.

## Variants

**A. Dark-appearance variant (same layers, tuned values)**
> Same composition as the primary icon. Background deepens to pure black
> (#000000) with the subtle gradient removed; the pagoda mark stays solid
> white; the three river bars drop to 45% white so the mark keeps hierarchy
> on OLED home screens. Core features identical to the default icon — same
> pagoda, same three bars, same placement.

**B. Tinted variant**
> Same composition; monochrome treatment. Background: dark neutral gray.
> Mark and river bars: two tints of a single warm gray (85% and 50%), no
> other hues. Follows Apple's tinted-icon convention while keeping the
> pagoda-plus-three-rivers silhouette recognizable.

**C. Bridge mark (alternate concept)**
> Same layered system, different subject: the Wuhan Yangtze River Bridge as
> one continuous filled white shape — two bridge towers with gently curved
> cable silhouettes — spanning the icon, above three short river bars at
> 60% white on the same near-black background. Flat vector, crisp edges,
> generous margins, no text.

**D. Simple pin mark (most minimal)**
> A single filled white location pin centered on the near-black background;
> inside the pin, a negative-space pagoda cutout. One layer above the
> background. Maximum legibility at small sizes; nothing else.

## Negative prompt (if the model supports it)

> text, letters, typography, watermark, baked-in drop shadows, baked-in
> specular highlights, bevels, glows, gradients on the mark, 3D render,
> skeuomorphism, photographic texture, thin hairline strokes, sharp
> needle-like corners, busy detail, more than two hue families, blue-purple
> palette, neon, transparent background, pre-masked rounded corners

## Production notes

- Design foreground layers as **SVG/PDF vectors**; export PNG only for mesh
  gradients or raster texture (per HIG).
- Import layers into **Icon Composer** (ships with Xcode): assign background,
  place foreground, set opacities there, and generate **default / dark /
  clear / tinted** variants.
- Keep all variants' core geometry identical — only values change.
- Safe area: keep the mark within the central ~66% so system corner masking
  never truncates it.
- Export 1024×1024; system derives Settings/notification sizes.
- Color spaces: sRGB or Display P3.
