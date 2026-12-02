# DriverCentral images

Marketing images for the Hatch DriverCentral listing (product 1009). Each banner
and photo is an HTML page rendered to PNG, and the rendered PNGs sit next to
their sources. The product card comes from `make icons`.

| Path                             | Size      | Used for                                                                                                                                                                                                               |
| -------------------------------- | --------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `banners/spotlight-4096x848`     | 4096x848  | DriverCentral homepage spotlight banner (emailed to DriverCentral, not uploaded)                                                                                                                                       |
| `banners/launch-post-2400x1200`  | 2400x1200 | Launch posts (c4forums, Reddit, Discord)                                                                                                                                                                               |
| `banners/facts-strip-1200x68`    | 1200x68   | The first image in the listing's description: four facts in a row, three-quarters of the width, on a transparent background. Put it in a plain paragraph in the description, not a heading, which adds its own spacing |
| `product-card-300x300.png`       | 300x300   | The listing's product card, written by `make icons` from `resources/Driver Icons.sketch`                                                                                                                               |
| `photos/1-...` to `photos/6-...` | 2000x2000 | Listing photos, uploaded in number order                                                                                                                                                                               |

`assets/` holds what the pages share: the Finite Labs logo, `scene.js`, which
draws the banners' art, and Hatch's logo as `brand-mark.png`:
`logos/png/hatch-logo_navy.png` from Hatch's press kit (the Download Media Kit
link on https://www.hatch.co/about-us), with only its transparent margin
trimmed. The kit has no logo for dark backgrounds (its `hatch-logo_rev` files
are the same navy art), so the banners show it on a light hub. Hatch publishes
no rules for other companies; its terms (https://www.hatch.co/terms, section 4)
reserve its trademarks.

The banners' art is `rings`: sound pulses under a night sky, set on each
banner's `<svg class="scene">`. The template's DriverCentral README lists the
styles, and the headline, chips and subtitle shrink until they end clear of the
art.

## Rendering

```bash
resources/drivercentral/render.sh
```

This needs Google Chrome, python3 and a network connection (the pages load Inter
from Google Fonts). It renders the banners and photos at 2x, and the facts strip
at 1x, the size DriverCentral shows it, and overwrites the PNGs. Pass a
directory to render somewhere else instead.

`render.sh` saves each page once the page sets `document.body.dataset.ready`,
which every page does when its layout is done. A new page has to set it too, or
it times out.

Chrome sometimes hangs on a page. After 60 seconds on one page, `render.sh`
stops Chrome and fails, naming the page; run it again. `RENDER_TIMEOUT` sets the
limit in seconds.

Every page takes its accent, `--accent`, from the repo's `primary_color`. The
banners and the photo frame glow in `--glow`, which is the accent unless the
page sets a lighter tint for a dark brand color. The facts strip shrinks its
type until four longer facts fit.

## Listing photos

Every photo is `photos/frame.html` around one screenshot from `photos/sources/`.
Each line of `photos/photos.txt` is `<output name>|<query>`, and the query sets
the fields below; lines starting with `#` are skipped. `crop`, `end` and `tail`
are pixels of the screenshot scaled to the card's 880 px width.

- `t`, `s`: the title and subtitle.
- `img`: the screenshot in `photos/sources/`.
- `crop`: pixels cut from the top of the screenshot.
- `end`: the height kept fully visible below `crop`.
- `tail`: extra rows under `end` that fade out, for a list that continues; `bg`
  is the fade color and `more` the text over it.
- `fit=1`: scale the whole screenshot to fit instead.

The DriverCentral viewer hides about the bottom 15% of a square photo until the
popup is scrolled, so the frame keeps everything above that line (`SAFE` in
`frame.html`).

Take the screenshots from the DriverCentral build, never from the source pages.
Retake a screenshot when the view it shows changes, then rerender.

Photos 1 to 3 come from the X4 app and photos 4 to 6 from Composer, both on the
dev controller running the DriverCentral build, signed in to a real Hatch
account, since Hatch has no local API for a mock device to stand in for, so
plainly fictional demo data isn't possible here. The X4 photos show only the
built-in sounds and the Hatch room, so they need no blurring. In the Composer
photos the account email, the device list, the favorite's name and every device
name except Master Bedroom are blurred. In the Connections and Programming trees
the project name and every item outside the Hatch room are blurred.
