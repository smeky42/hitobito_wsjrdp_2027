# Favicon

The favicon is a tent with the two figures of the Hitobito mark. The roof
and its crossed poles follow the big tent of
`app/assets/images/wsjrdp-logo.svg`.

| Source | Result in `app/assets/images` |
| --- | --- |
| `wsjrdp-favicon-16.svg` | 16 px frame of `wsjrdp-favicon*.ico` |
| `wsjrdp-favicon-32.svg` | 32 and 48 px frames of `wsjrdp-favicon*.ico` |
| `wsjrdp-apple-touch-icon.svg` | `wsjrdp-apple-touch-icon*.png`, 180 px |

Relative to the icon size, the lines get slightly thinner from the 16 px
source to the 32 px source to the apple touch icon. The favicon has a
transparent background.

The apple touch icon is opaque: iOS rounds its corners itself and shows
transparent areas as black. Its content stays inside the inner 80 %.

## Stages

Outside `RAILS_ENV=production` the stage is the Rails environment. Under
`RAILS_ENV=production` it is `RAILS_STAGE`, or `production` if that is
missing or not made of `a-z` and `0-9`. The stage sets the line colour and,
outside production, a label in front of the application name. The label
shows in the page title, in mails and in PDFs.

| Stage | Line colour | File suffix | Title |
| --- | --- | --- | --- |
| production | `#BE1E2D` red | none | `WSJ2027 - …` |
| development | `#7C3AED` violet | `-development` | `[DEV] WSJ2027 - …` |
| any other stage | `#D97706` orange | `-staging` | its name in capitals, e.g. `[STAGING] WSJ2027 - …` |

The specs keep the plain title. The sources are drawn in the production
colour. A new colour needs an entry in `ICON_SUFFIXES` of
`Wsjrdp2027::StageMarker`, a `build` line below and a row in this table.

## Rebuild

Needs `rsvg-convert` (librsvg) and ImageMagick 7 (`magick`). Run from this
directory:

```bash
build() {
  frames=$(mktemp -d)
  for size in 16 32; do
    sed "s/#BE1E2D/$2/" wsjrdp-favicon-$size.svg | rsvg-convert -w $size -h $size -o $frames/$size.png
  done
  sed "s/#BE1E2D/$2/" wsjrdp-favicon-32.svg | rsvg-convert -w 48 -h 48 -o $frames/48.png
  magick $frames/16.png $frames/32.png $frames/48.png ../../app/assets/images/wsjrdp-favicon$1.ico
  rm -r $frames
  sed "s/#BE1E2D/$2/" wsjrdp-apple-touch-icon.svg | rsvg-convert -w 180 -h 180 -o ../../app/assets/images/wsjrdp-apple-touch-icon$1.png
}
build "" "#BE1E2D"
build -development "#7C3AED"
build -staging "#D97706"
```
