# La Pompe

**[la-pompe.fly.dev](https://la-pompe.fly.dev)**

A gypsy-jazz chord-chart library. Phoenix LiveView, no database — the whole catalog is a folder of JSON files loaded into memory at boot.

It does three things:

1. **Charts.** Browse and search 271 tunes (273 arrangements), read the chord grid, transpose it, and switch between four notation styles.
2. **Voicings.** Tap any chord in a chart and get movable gypsy grips for it, drawn as SVG chord diagrams, plus generated chord-tone arpeggios.
3. **Explore.** Pick a root and a set of chord types and see all the grips side by side, annotated with the equivalences the style runs on (C6 = Am7, and so on).

## Running it

```
mix setup
mix phx.server
```

Then http://localhost:4000. `mix test` runs the suite (18 tests); `mix precommit` is the compile-warnings-as-errors + format + test gate.

There is no database, no Ecto, no migrations, and nothing to seed.

## How the data works

Every tune is one file at `priv/seed_data/tunes/<slug>.json`. The filename is cosmetic — the slug the app actually uses is derived from the title by `Catalog.Loader.slugify/1` (NFD-normalized, accents stripped, lowercased, non-alphanumerics collapsed to `-`).

```json
{
  "title": "Minor Swing",
  "composer": "Django Reinhardt / Stéphane Grappelli",
  "key": "Am",
  "form": null,
  "aliases": [],
  "charts": [
    {
      "bpm": 190,
      "channel": "guitar_improvisation",
      "youtube_id": "tRAThtQ-OTM",
      "style_note": "1937 version",
      "status": "ok",
      "sections": [
        { "label": null, "rows": [["Am", "%", "Dm", "%"], ["E7", "%", "Am", "%"]] }
      ]
    }
  ]
}
```

- A **tune** is a canonical song. `composer` may hold several names separated by `/`; each becomes its own search link on the tune page. `aliases` feed search only (37 tunes have them).
- A **chart** is one transcribed arrangement of that tune. A tune can have several; the page shows a chip row to switch between them.
- **`sections` → `rows` → bars.** A row is a list of bar strings; a bar is whitespace-separated tokens. A token is a chord (`Am7`, `G/B`, `C7#11`), a repeat (`%`), or anything else, which renders as an italic annotation (`1.`, `2.`, `stop`). Rows in a section are laid out against the widest row in that section, so a short final row keeps normal bar width instead of stretching across the page.
- **`channel`** is the provenance and drives the source credit at the bottom of the page. Three sources so far: `guitar_improvisation` (114 charts), `tgjc` (82), `clement_reboul` (77).
- **`youtube_id`** links the chart to its backing track; charts from the TGJC chordbook have `null` here and carry a `page` number instead.
- **`status`** is the review flag — `"ok"` (20 charts) versus `"needs_review"` (253). It is currently informational only; nothing in the UI filters on it.

`Catalog.Loader.load!/0` reads the whole directory at application start, builds the structs, precomputes the distinct-chord list, and parks the result in `:persistent_term`. To add or edit a tune, edit its file and restart the server (or call `load!/0` from IEx). Reads go through `GypsyCharts.Catalog`, which is the only module the web layer talks to; a missing slug raises `Catalog.NotFound`, which carries `plug_status: 404`.

There is no importer in the repo — the JSON is produced out of band and committed.

## Music theory layer

### `GypsyCharts.Chord`

Parses a token into `root [+ suffix] [/ bass]`, keeping both the original spelling (so an untransposed chart renders exactly as written) and pitch classes 0-11 for transposition and analysis. Around a dozen qualities are recognized across many spellings — `m7b5`, `min7b5`, `ø` and `-7b5` all land on the same quality. Unrecognized suffixes (`7#11`, `13`, `7b9`) fall back to `:other` and render literally, with the root still transposing correctly, so nothing breaks on an exotic chord. A token wrapped in parentheses is marked optional and re-wrapped on render.

`render/2` emits four styles:

| style | example |
| --- | --- |
| `:symbol` (default) | `Aø`, `C°`, `FΔ` |
| `:ascii` | `Am7b5`, `Cdim7`, `Fmaj7` |
| `:roman` | `iiø7`, `V7`, `Imaj7` |
| `:nashville` | `2m7b5`, `57`, `1maj7` |

Accidental spelling on transpose follows the target key: flat keys get flats, everything else sharps. Roman and Nashville are computed relative to the tune key.

`canonical/3` produces the transposed ASCII name. That string is the stable id used as the voicing-lookup key when you tap a chord.

### `GypsyCharts.Voicings`

Movable grips stored as **shape templates**, not per-chord fingerings: a list of fret offsets from low-E to high-e (`nil` = muted) relative to an anchor note on the 6th or 5th string, realized for any root by arithmetic. Shapes are placed with the anchor between frets 1 and 12, shifted up an octave if any fretted note would fall below the first fret.

Three families:

- **Root-position** grips — the la-pompe guide-tone set on the 6th string, 5th-string alternates, and plain movable barres for triads.
- **Inversion grips** for slash chords, matched on `{quality, bass_interval}` and anchored on the *bass* note, which is how the grips are actually built. If no inversion shape exists for that bass interval it falls back to root position.
- **Extension grips** keyed on the raw suffix for the `:other` chords: `13`, `7#5` / `7b13` / `7+`, `7b5`, `7sus4`, `m9`, and `7b9` as a dim7 off the 3rd.

Plain major and minor triads additionally surface labelled **gypsy substitutions** (major to 6, minor to m6 and m7), since the 6th was the era default color and those grips are what a rhythm player actually reaches for.

### `GypsyCharts.Arpeggios`

Generated from theory rather than stored: given a chord interval set, it collects every chord tone inside a 5-fret window at two positions (root on the 6th string, root on the 5th string) and tags each note with its scale degree and whether it is the root. Unsupported qualities return `[]`.

### `GypsyChartsWeb.ChordDiagram`

Renders both of the above as small schematic SVGs — strings vertical, frets horizontal, a thick nut when the shape sits at the first fret and a position label (`10fr`) when it does not.

## Pages

| Route | LiveView | What it does |
| --- | --- | --- |
| `/` | `TuneLive.Index` | Searchable tune list (title / composer / alias, debounced), key + form + source chips, counts in the header |
| `/tunes/:slug` | `TuneLive.Show` | The chart itself |
| `/voicings` | `VoicingLive.Index` | Every distinct chord in the catalog that has a grip, with its diagrams; filterable |
| `/explore` | `VoicingLive.Explore` | Root by chord-type grid of grips, with equivalence hints |

The tune page is the center of the app:

- **Arrangement switcher** when a tune has more than one chart.
- **Notation toggle** (symbols / ASCII / roman / Nashville) and **transpose** (± a semitone, click the key to reset). Both live in the URL — `?t=5&style=roman` — so a transposed chart survives a refresh and can be shared as a link.
- **Tap a chord** to open the voicings/arpeggios panel: a bottom sheet on phones, a fixed side panel on wide screens. A bar with a single chord makes the whole cell the tap target; bars with several chords give each chord its own button.
- **Backing-track link** to YouTube for video-sourced charts, with a source credit line underneath.

## Look

Cream paper, sage-green accents, hairline rules, monospace micro-labels, and clipped corners on boxes — a schematic, printed feel rather than a typical web-app look. Theme colors are CSS custom properties defined at the top of `assets/css/app.css` (`--paper`, `--ink`, `--sage`, `--line`); the utility classes `sbox`, `crop`, `chip`, `tlabel` and the chart-grid rules live in the same file.

## Deploying

Live at [la-pompe.fly.dev](https://la-pompe.fly.dev), deployed with `fly deploy`.

Standard Phoenix release in the `Dockerfile`, with `fly.toml` configured for the `la-pompe` app in `iad`: a single stateless machine, `min_machines_running = 0`, auto start and stop — so the first request after an idle stretch pays a cold start. Because there is no database and the catalog is baked into the image, adding tunes means redeploying.

## Layout

```
lib/gypsy_charts/                chord theory + catalog
  chord.ex                       parse/render/transpose one chord token
  chords.ex                      bar-level rendering into display cells
  voicings.ex                    movable grip templates -> concrete diagrams
  arpeggios.ex                   generated chord-tone positions
  catalog.ex                     the read API (list, search, fetch by slug)
  catalog/loader.ex              JSON files -> :persistent_term
lib/gypsy_charts_web/
  live/tune_live/                index + chart page
  live/voicing_live/             voicing gallery + explorer
  components/chord_diagram.ex    SVG diagrams
priv/seed_data/tunes/            one JSON file per tune - the entire dataset
```

## Sources

Chords are transcribed, not redistributed. Video-sourced charts credit their channel (CC BY-NC-ND); the `tgjc` charts come from The Transcribed Gypsy Jazz Chordbook (Martin Gioani and community), transcribed from Django recordings.
