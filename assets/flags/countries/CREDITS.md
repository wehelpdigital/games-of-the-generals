# Country flag credits

The 254 country flags in this folder (`<code>.webp`, 256 px wide, 4:3) are rasterised from the
4×3 SVGs of **flag-icons** v7.2.3:

- Source: https://github.com/lipis/flag-icons (npm package `flag-icons`)
- Copyright (c) 2013 Panayiotis Lipiridis and contributors
- Licence: MIT (the full text is in `LICENSE.txt` next to this file)

They were rendered with resvg (`@resvg/resvg-js`) and saved as lossless WebP. The United States
and U.S. Minor Outlying Islands flags draw their stars with SVG markers, which the renderer skips,
so those two were rendered from a copy with the markers expanded into plain star paths. The flags
are otherwise unmodified. The codes are ISO 3166-1 alpha-2, plus `gb-eng`, `gb-sct`, `gb-wls`,
`gb-nir` (England, Scotland, Wales, Northern Ireland) and `xk` (Kosovo).

The game shows the attribution on its Credits screen (Settings > Credits).
