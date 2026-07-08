defmodule GypsyCharts.Voicings do
  @moduledoc """
  Movable gypsy-jazz chord voicings, stored as SHAPE TEMPLATES and generated for
  any root.

  A shape is a list of fret offsets (low-E → high-e, `nil` = muted) relative to
  an ANCHOR note on `string` (6 or 5). For root-position shapes the anchor is
  the root; for slash-chord (inversion) shapes the anchor is the BASS note —
  which is how these grips are actually built: bass under guide tones.

      %{quality: :six, label: "6 · 6th-str", string: 6, offsets: [0, nil, -1, 1, 0, nil]}
      # slash: matched on {quality, bass_interval}; anchored on the bass
      %{quality: :maj, bass_interval: 4, label: "/3 bass", string: 6, offsets: [0, nil, -2, 0, 1, nil]}

  `for_chord/1` parses a chord name and returns concrete diagrams:
    * slash chords get true inversion grips (falling back to root position
      only when no inversion shape exists for that bass interval);
    * extended chords (13, 7#5/7b13, 7b9, 7sus4, 7b5, m9…) get dedicated grips —
      including the classic gypsy move of playing 7b9 as a dim7 off the 3rd.

  Core 6th-string family cross-checked against fachords diagrams + the Minor
  Swing TAB (Am6 5·4·5·5 / Dm6 10·9·10·10 / E7 12·12·13·12). Inversion and
  extension grips verified by pitch-class arithmetic (see voicings_test.exs).
  """

  alias GypsyCharts.Chord

  # open-string pitch classes, low-E(6th) → high-e(1st)
  @open_pc {4, 9, 2, 7, 11, 4}

  # ── root-position shapes ─────────────────────────────────────────────────
  @shapes [
    # 6th-string-root guide-tone family (la pompe core)
    %{quality: :six, label: "6 · 6th-str", string: 6, offsets: [0, nil, -1, 1, 0, nil]},
    %{quality: :six, label: "6 · 6th-str (R·R·3·6)", string: 6, offsets: [0, nil, 2, 1, 2, nil]},
    %{quality: :min6, label: "m6 · 6th-str", string: 6, offsets: [0, nil, -1, 0, 0, nil]},
    %{quality: :min6, label: "m6 · 6th-str (R·R·b3·6)", string: 6, offsets: [0, nil, 2, 0, 2, nil]},
    %{quality: :dom7, label: "7 · 6th-str", string: 6, offsets: [0, nil, 0, 1, 0, nil]},
    %{quality: :min7, label: "m7 · 6th-str", string: 6, offsets: [0, nil, 0, 0, 0, nil]},
    %{quality: :maj7, label: "maj7 · 6th-str", string: 6, offsets: [0, nil, 1, 1, 0, nil]},
    %{quality: :m7b5, label: "m7b5 · 6th-str", string: 6, offsets: [0, nil, 0, 0, -1, nil]},
    %{quality: :dim7, label: "dim7 · 6th-str", string: 6, offsets: [0, nil, -1, 0, -1, nil]},
    %{quality: :nine, label: "9 · 6th-str", string: 6, offsets: [0, nil, 0, 1, 0, 2]},
    %{quality: :min_maj7, label: "m(maj7) · 6th-str", string: 6, offsets: [0, nil, 1, 0, 0, nil]},

    # 5th-string-root alternates
    %{quality: :six, label: "6 · 5th-str", string: 5, offsets: [nil, 0, 2, 2, 2, 2]},
    %{quality: :min6, label: "m6 · 5th-str", string: 5, offsets: [nil, 0, 2, 2, 1, 2]},
    %{quality: :dom7, label: "7 · 5th-str", string: 5, offsets: [nil, 0, 2, 0, 2, 0]},
    %{quality: :min7, label: "m7 · 5th-str", string: 5, offsets: [nil, 0, 2, 0, 1, 0]},
    # the lean no-5th drop grip (Em7 = x·7·5·7·8·x : E G D G)
    %{quality: :min7, label: "m7 · 5th-str (no 5th)", string: 5, offsets: [nil, 0, -2, 0, 1, nil]},
    %{quality: :maj7, label: "maj7 · 5th-str", string: 5, offsets: [nil, 0, 2, 1, 2, 0]},
    %{quality: :m7b5, label: "m7b5 · 5th-str", string: 5, offsets: [nil, 0, 1, 0, 1, nil]},
    %{quality: :dim7, label: "dim7 · 5th-str", string: 5, offsets: [nil, 0, 1, -1, 1, nil]},
    %{quality: :nine, label: "9 · 5th-str", string: 5, offsets: [nil, 0, -1, 0, 0, nil]},
    %{quality: :aug, label: "aug · 5th-str", string: 5, offsets: [nil, 0, -1, -2, -2, nil]},

    # full movable barres for plain triads (gypsy players often sub 6 / m6)
    %{quality: :maj, label: "major barre", string: 6, offsets: [0, 2, 2, 1, 0, 0]},
    %{quality: :min, label: "minor barre", string: 6, offsets: [0, 2, 2, 0, 0, 0]},

    # ── inversion (slash) shapes — anchored on the BASS note ──────────────
    # major /3  (G/B = 7·x·5·7·8·x : B G D G)
    %{quality: :maj, bass_interval: 4, label: "/3 bass · 6th-str", string: 6, offsets: [0, nil, -2, 0, 1, nil]},
    # major /3, 5th-string bass  (G/B = x·2·5·4·3·x : B G B D)
    %{quality: :maj, bass_interval: 4, label: "/3 bass · 5th-str", string: 5, offsets: [nil, 0, 3, 2, 1, nil]},
    # major /5  (F/C = x·3·3·2·1·x : C F A C)
    %{quality: :maj, bass_interval: 7, label: "/5 bass · 5th-str", string: 5, offsets: [nil, 0, 0, -1, -2, nil]},
    # minor /b3  (Dm/F = x·8·7·7·6·x : F A D F)
    %{quality: :min, bass_interval: 3, label: "/b3 bass · 5th-str", string: 5, offsets: [nil, 0, -1, -1, -2, nil]},
    # minor /5  (Bm/F# = 2·x·4·4·3·x : F# F# B D)
    %{quality: :min, bass_interval: 7, label: "/5 bass · 6th-str", string: 6, offsets: [0, nil, 2, 2, 1, nil]},
    # minor /b7  (Dm/C = 8·x·7·7·6·x : C A D F  |  x·3·3·2·3·x : C F A D)
    %{quality: :min, bass_interval: 10, label: "/b7 bass · 6th-str", string: 6, offsets: [0, nil, -1, -1, -2, nil]},
    %{quality: :min, bass_interval: 10, label: "/b7 bass · 5th-str", string: 5, offsets: [nil, 0, 0, -1, 0, nil]},
    # dom7 /3  (E7/G# = 4·x·2·4·3·x : G# E B D)
    %{quality: :dom7, bass_interval: 4, label: "/3 bass · 6th-str", string: 6, offsets: [0, nil, -2, 0, -1, nil]},
    # dom7 /5  (E7/B = 7·x·6·7·5·x : B G# D E)
    %{quality: :dom7, bass_interval: 7, label: "/5 bass · 6th-str", string: 6, offsets: [0, nil, -1, 0, -2, nil]},
    # dom7 /b7  (D7/C = 8·x·7·7·7·x : C A D F#  |  x·3·4·2·3·x : C F# A D)
    %{quality: :dom7, bass_interval: 10, label: "/b7 bass · 6th-str", string: 6, offsets: [0, nil, -1, -1, -1, nil]},
    %{quality: :dom7, bass_interval: 10, label: "/b7 bass · 5th-str", string: 5, offsets: [nil, 0, 1, -1, 0, nil]},
    # major /9  (C/D = x·5·5·5·5·x : D G C E — the 9sus "slash 9" sound)
    %{quality: :maj, bass_interval: 2, label: "/9 bass · 5th-str", string: 5, offsets: [nil, 0, 0, 0, 0, nil]},
    # major /b7  (C/Bb = 6·x·5·5·5·x : Bb G C E)
    %{quality: :maj, bass_interval: 10, label: "/b7 bass · 6th-str", string: 6, offsets: [0, nil, -1, -1, -1, nil]},
    # minor /6th-in-bass — identical notes to a ø on the bass (Cm/A = Am7b5 = 5·x·5·5·4·x)
    %{quality: :min, bass_interval: 9, label: "/6 bass (= ø grip)", string: 6, offsets: [0, nil, 0, 0, -1, nil]},
    # minor /maj7-in-bass — the descending minor-cliché step (Cm/B = 7·x·5·5·4·x : B G C Eb)
    %{quality: :min, bass_interval: 11, label: "/maj7 bass · 6th-str", string: 6, offsets: [0, nil, -2, -2, -3, nil]},
    # m7b5 /b5  (Eø/Bb = 6·x·5·7·5·x : Bb G D E)
    %{quality: :m7b5, bass_interval: 6, label: "/b5 bass · 6th-str", string: 6, offsets: [0, nil, -1, 1, -1, nil]},
    # dom7 /b9-in-bass — in practice a dim7 rooted on the bass (C7/Db = Dbdim7 grip)
    %{quality: :dom7, bass_interval: 1, label: "/b9 bass · °7 grip", string: 6, offsets: [0, nil, -1, 0, -1, nil]},
    %{quality: :dom7, bass_interval: 1, label: "/b9 bass · °7 grip (5th-str)", string: 5, offsets: [nil, 0, 1, -1, 1, nil]}
  ]

  # ── extension grips for :other suffixes (matched on the raw suffix) ──────
  # anchor_interval shifts the anchor away from the root (used for 7b9 → dim7
  # grip rooted a major 3rd up: the classic gypsy substitution).
  @sharp5 %{label: "7#5 · 6th-str", string: 6, offsets: [0, nil, 0, 1, 1, nil]}
  @other_shapes %{
    "13" => [%{label: "13 · 6th-str", string: 6, offsets: [0, nil, 0, 1, 2, nil]}],
    "7#5" => [@sharp5],
    "7(#5)" => [@sharp5],
    "7+" => [@sharp5],
    "7b13" => [%{@sharp5 | label: "7b13 (=7#5) · 6th-str"}],
    "7b5" => [%{label: "7b5 · 6th-str", string: 6, offsets: [0, nil, 0, 1, -1, nil]}],
    "7b9" => [
      %{label: "7b9 · °7 off the 3rd", string: 6, anchor_interval: 4, offsets: [0, nil, -1, 0, -1, nil]},
      %{label: "7b9 · °7 off the 3rd (5th-str)", string: 5, anchor_interval: 4, offsets: [nil, 0, 1, -1, 1, nil]}
    ],
    "7sus4" => [%{label: "7sus4 · 5th-str", string: 5, offsets: [nil, 0, 2, 0, 3, nil]}],
    "7sus" => [%{label: "7sus4 · 5th-str", string: 5, offsets: [nil, 0, 2, 0, 3, nil]}],
    "m9" => [%{label: "m9 (rootless 5) · 5th-str", string: 5, offsets: [nil, 0, -2, 0, 0, nil]}]
  }

  @doc "All raw root-position + inversion shape templates."
  def shapes, do: @shapes

  @doc """
  Concrete voicings for a chord name (e.g. "Am6", "G/B", "E7b9").
  Returns `[%{chord, label, frets}]`; `[]` if nothing is known for it.
  """
  def for_chord(name) do
    case Chord.parse(name) do
      {:ok, %Chord{quality: :other, root_pc: root_pc, raw_suffix: suffix}} ->
        @other_shapes
        |> Map.get(suffix, [])
        |> Enum.map(&realize(&1, name, root_pc))

      {:ok, %Chord{root_pc: root_pc, quality: quality, bass_pc: bass_pc}} ->
        own =
          root_pc
          |> select_shapes(quality, bass_pc)
          |> Enum.map(&realize(&1, name, root_pc))

        own ++ gypsy_subs(name, root_pc, quality, bass_pc)

      :error ->
        []
    end
  end

  # Plain major/minor triads are rarely played as-is in gypsy rhythm: the 6th
  # was the era's default color (majors → 6; minors → m6, giving the style its
  # diminished tinge), and C6 = Am7 / Gm6 = Em7b5 = C9 are literally the same
  # notes — so we surface those grips as labeled substitutions.
  defp gypsy_subs(name, root_pc, :maj, nil),
    do: sub_shapes(name, root_pc, :six, "gypsy sub · 6")

  defp gypsy_subs(name, root_pc, :min, nil) do
    sub_shapes(name, root_pc, :min6, "gypsy sub · m6") ++
      sub_shapes(name, root_pc, :min7, "gypsy sub · m7")
  end

  defp gypsy_subs(_name, _root_pc, _quality, _bass), do: []

  defp sub_shapes(name, root_pc, quality, label_prefix) do
    @shapes
    |> Enum.filter(&(&1.quality == quality and is_nil(&1[:bass_interval])))
    |> Enum.take(1)
    |> Enum.map(fn shape ->
      %{realize(shape, name, root_pc) | label: "#{label_prefix} (#{shape.label})"}
    end)
  end

  # slash chord: prefer true inversion shapes; fall back to root position
  defp select_shapes(root_pc, quality, bass_pc) when is_integer(bass_pc) do
    interval = Integer.mod(bass_pc - root_pc, 12)

    case Enum.filter(@shapes, &(&1.quality == quality and &1[:bass_interval] == interval)) do
      [] -> select_shapes(root_pc, quality, nil)
      inversions -> inversions
    end
  end

  defp select_shapes(_root_pc, quality, nil),
    do: Enum.filter(@shapes, &(&1.quality == quality and is_nil(&1[:bass_interval])))

  defp realize(shape, name, root_pc) do
    # the anchor note: the bass for inversion shapes, else root (+ optional shift)
    anchor_pc =
      Integer.mod(root_pc + (shape[:bass_interval] || shape[:anchor_interval] || 0), 12)

    %{
      chord: name,
      label: shape.label,
      frets: place(shape, anchor_pc),
      # which quality's interval set this grip actually sounds (differs from the
      # chord's own quality for substitutions, e.g. plain maj shown as 6)
      tones_quality: shape[:quality]
    }
  end

  # place a shape so its anchor sits at fret 1..12, shifting up an octave if
  # any fretted note would fall below fret 1
  defp place(shape, anchor_pc) do
    open = elem(@open_pc, 6 - shape.string)

    anchor_fret =
      case Integer.mod(anchor_pc - open, 12) do
        0 -> 12
        n -> n
      end

    raw =
      Enum.map(shape.offsets, fn
        nil -> -1
        off -> anchor_fret + off
      end)

    fretted = Enum.filter(raw, &(&1 >= 0))

    if fretted != [] and Enum.min(fretted) < 1 do
      Enum.map(raw, fn
        -1 -> -1
        f -> f + 12
      end)
    else
      raw
    end
  end

  @doc "Chord qualities with at least one root-position shape."
  def supported_qualities, do: @shapes |> Enum.map(& &1.quality) |> Enum.uniq()
end
