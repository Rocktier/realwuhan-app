# RealWuhan — App Icon Design Prompt (GPT / DALL·E)

Use this prompt verbatim with an image-generation model. It encodes the app's
identity: Wuhan travel, offline-first, Nothing-OS-inspired dark minimalism,
single white accent.

---

## Primary prompt (app icon, 1024×1024)

> A minimalist iOS app icon for "RealWuhan", an offline travel companion for
> the city of Wuhan, China. Flat vector style, nothing OS inspired: pure black
> background (#0E0F11), a single geometric mark in pure white with subtle warm
> gray shading. The mark combines two ideas into one glyph: the silhouette of
> the Yellow Crane Tower (traditional Chinese pagoda with stacked flying
> eaves) rising above three horizontal flowing lines that represent the
> Yangtze River and the city's three towns (Wuchang, Hankou, Hanyang). The
> tower is reduced to clean rectangular strokes — no gradients, no 3D, no
> textures, no photographic detail. Rounded-square icon shape (iOS squircle),
> generous negative space, high contrast, crisp edges, centered composition.
> No text, no letters, no border glow. Style reference: Nothing OS iconography
> meets Apple HIG app icon grid.

## Variants

**A. Monogram version**
> Same constraints as above, but the mark is a bold geometric monogram of the
> letters "RW" where the R's leg extends into a river line and the W's peaks
> form three pagoda roofs. Pure white on black, flat, no gradients.

**B. Map-pin version**
> Same constraints, but the mark is a location pin whose inner cutout is a
> tiny pagoda silhouette, with three horizontal river lines below the pin.
> Pure white on black, flat vector, generous margins.

**C. Bridge version**
> Same constraints, but the mark is the Wuhan Yangtze River Bridge rendered as
> a single continuous white line (two bridge towers + cable curves) over three
> thin horizontal water lines. Flat, minimal, no gradients.

## Negative prompt (if supported)

> text, letters, words, watermark, gradient, 3D render, drop shadow, glossy,
> skeuomorphic, photo, cluttered detail, more than two colors, blue/purple
> palette, neon, transparent background

## Usage notes

- Export at 1024×1024, then produce 180×180 (iPhone), 120×120, 80×80, 60×60.
- Keep the mark inside the central ~66% safe area for the squircle mask.
- If the model adds a background, crop to the squircle and remove it.
- Color discipline: black field + white mark only; the warm grays are optional
  micro-accents and must stay under ~10% of the area.
