# Fonts for the screenshot renderer

`test/screenshot_test.dart` renders store screenshots and needs real fonts,
otherwise every glyph comes out as a filled box (the test binding's Ahem
fallback).

- `Roboto-Regular.ttf`: from the Flutter SDK (`bin/cache/artifacts/material_fonts`),
  Apache License 2.0, see `Roboto_LICENSE.txt`.
- `NotoSansArabic.ttf`: Noto Sans Arabic from Google Fonts, SIL Open Font
  License 1.1, https://github.com/google/fonts/tree/main/ofl/notosansarabic

The renderer also falls back to `/usr/share/fonts/truetype/noto/` for the
Arabic face, but that only exists on some machines, so the file is tracked
here.
