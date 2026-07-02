defmodule GypsyCharts.Voicings do
  @moduledoc """
  Movable gypsy-jazz chord voicings, stored as SHAPE TEMPLATES and generated for
  any root.

  Gypsy rhythm uses compact, movable grips (no open strings, so they can be muted
  for la pompe), rooted on the 6th or 5th string, emphasising the guide tones
  (3rd/6th/7th). A shape is offsets relative to the root fret, low-E → high-e,
  with `nil` = muted string:

      %{quality: :six, root_string: 6, offsets: [0, nil, -1, 1, 0, nil]}

  `for_chord/1` parses a chord name, then places each matching shape at the root
  in a playable position (root fret 1..12), returning concrete diagrams. Shapes
  cross-checked against fachords diagrams + the Minor Swing TAB (Am6/Dm6/E7).
  """

  alias GypsyCharts.Chord

  # open-string pitch classes, low-E(6th) → high-e(1st)
  @open_pc {4, 9, 2, 7, 11, 4}

  # Each shape: quality (matches Chord.quality atoms), a human label, the root
  # string (6 or 5), and offsets low→high (nil = muted).
  @shapes [
    # --- the core 6th-string-root gypsy family (guide-tone grips) ---
    %{quality: :six, label: "6 · 6th-str", root_string: 6, offsets: [0, nil, -1, 1, 0, nil]},
    %{quality: :min6, label: "m6 · 6th-str", root_string: 6, offsets: [0, nil, -1, 0, 0, nil]},
    %{quality: :dom7, label: "7 · 6th-str", root_string: 6, offsets: [0, nil, 0, 1, 0, nil]},
    %{quality: :min7, label: "m7 · 6th-str", root_string: 6, offsets: [0, nil, 0, 0, 0, nil]},
    %{quality: :maj7, label: "maj7 · 6th-str", root_string: 6, offsets: [0, nil, 1, 1, 0, nil]},
    %{quality: :m7b5, label: "m7b5 · 6th-str", root_string: 6, offsets: [0, nil, 0, 0, -1, nil]},
    %{quality: :dim7, label: "dim7 · 6th-str", root_string: 6, offsets: [0, nil, -1, 0, -1, nil]},
    %{quality: :nine, label: "9 · 6th-str", root_string: 6, offsets: [0, nil, 0, 1, 0, 2]},
    %{quality: :min_maj7, label: "m(maj7) · 6th-str", root_string: 6, offsets: [0, nil, 1, 0, 0, nil]},

    # --- 5th-string-root alternates (A-shape family) ---
    %{quality: :six, label: "6 · 5th-str", root_string: 5, offsets: [nil, 0, 2, 2, 2, 2]},
    %{quality: :min6, label: "m6 · 5th-str", root_string: 5, offsets: [nil, 0, 2, 2, 1, 2]},
    %{quality: :dom7, label: "7 · 5th-str", root_string: 5, offsets: [nil, 0, 2, 0, 2, 0]},
    %{quality: :min7, label: "m7 · 5th-str", root_string: 5, offsets: [nil, 0, 2, 0, 1, 0]},
    %{quality: :maj7, label: "maj7 · 5th-str", root_string: 5, offsets: [nil, 0, 2, 1, 2, 0]},

    # --- full movable barres for plain triads (gypsy players often sub 6 / m6) ---
    %{quality: :maj, label: "major barre", root_string: 6, offsets: [0, 2, 2, 1, 0, 0]},
    %{quality: :min, label: "minor barre", root_string: 6, offsets: [0, 2, 2, 0, 0, 0]}
  ]

  @doc "All raw shape templates."
  def shapes, do: @shapes

  @doc """
  Concrete voicings for a chord name (e.g. "Am6", "E7", "G/B").
  Returns `[%{chord, label, frets}]`; `[]` if the chord can't be parsed.
  """
  def for_chord(name) do
    case Chord.parse(name) do
      {:ok, %Chord{root_pc: root_pc, quality: quality}} ->
        @shapes
        |> Enum.filter(&(&1.quality == quality))
        |> Enum.map(fn shape ->
          %{chord: name, label: shape.label, frets: place(shape, root_pc)}
        end)

      :error ->
        []
    end
  end

  # place a shape so its root sits at fret 1..12, shifting up an octave if any
  # fretted note would fall below fret 1
  defp place(shape, root_pc) do
    open = elem(@open_pc, 6 - shape.root_string)
    root_fret = case Integer.mod(root_pc - open, 12) do
      0 -> 12
      n -> n
    end

    raw = Enum.map(shape.offsets, fn
      nil -> -1
      off -> root_fret + off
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

  @doc "Chord qualities we have at least one shape for."
  def supported_qualities, do: @shapes |> Enum.map(& &1.quality) |> Enum.uniq()
end
