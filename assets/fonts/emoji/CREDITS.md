# Colour emoji font

`TwemojiMozilla.ttf` is a subset of **Twemoji Mozilla** v0.7.0, a COLR colour font built from the
Twemoji artwork by Mozilla (https://github.com/mozilla/twemoji-colr).

- Emoji artwork: Twemoji, copyright Twitter, Inc and other contributors, licensed under Creative
  Commons Attribution 4.0 International (CC BY 4.0), https://creativecommons.org/licenses/by/4.0/
- Font build code: copyright Mozilla Foundation, Apache License 2.0.
- Changes: subset with fontTools to the 1,404 single-code-point emoji (no ZWJ sequences, skin-tone
  ligatures or flag pairs) to keep the download small (about 0.7 MB).

It is the fallback for every interface font, so text fields and labels show real emoji on platforms
without a system emoji font (the web build). The game shows the attribution on its Credits screen.
