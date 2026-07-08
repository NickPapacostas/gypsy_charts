defmodule GypsyCharts.VoicingsTest do
  use ExUnit.Case, async: true

  alias GypsyCharts.{Voicings, Chord, Catalog}

  # ── independent oracle (deliberately NOT derived from Voicings' tables) ──
  @open {4, 9, 2, 7, 11, 4}

  @quality_tones %{
    maj: [0, 4, 7],
    min: [0, 3, 7],
    dom7: [0, 4, 7, 10],
    maj7: [0, 4, 7, 11],
    min7: [0, 3, 7, 10],
    six: [0, 4, 7, 9],
    min6: [0, 3, 7, 9],
    m7b5: [0, 3, 6, 10],
    dim7: [0, 3, 6, 9],
    nine: [0, 2, 4, 7, 10],
    min_maj7: [0, 3, 7, 11],
    aug: [0, 4, 8]
  }

  @suffix_tones %{
    "13" => [0, 2, 4, 7, 9, 10],
    "7#5" => [0, 4, 8, 10],
    "7(#5)" => [0, 4, 8, 10],
    "7+" => [0, 4, 8, 10],
    "7b13" => [0, 4, 8, 10],
    "7b5" => [0, 4, 6, 10],
    "7b9" => [0, 1, 4, 7, 10],
    "7sus4" => [0, 5, 7, 10],
    "7sus" => [0, 5, 7, 10],
    "m9" => [0, 2, 3, 7, 10]
  }

  defp sounding_pcs(frets) do
    for {f, s} <- Enum.with_index(frets), f >= 0, do: Integer.mod(elem(@open, s) + f, 12)
  end

  defp lowest_pc(frets) do
    {f, s} = frets |> Enum.with_index() |> Enum.find(fn {f, _} -> f >= 0 end)
    Integer.mod(elem(@open, s) + f, 12)
  end

  defp has_grip?(name, frets), do: Enum.any?(Voicings.for_chord(name), &(&1.frets == frets))

  # ── exact classic grips (hand-verified) ──────────────────────────────────
  test "slash chords produce the classic inversion grips" do
    assert has_grip?("G/B", [7, -1, 5, 7, 8, -1])
    assert has_grip?("G/B", [-1, 2, 5, 4, 3, -1])
    assert has_grip?("F/C", [-1, 3, 3, 2, 1, -1])
    assert has_grip?("Dm/C", [-1, 3, 3, 2, 3, -1])
    assert has_grip?("D7/C", [-1, 3, 4, 2, 3, -1])
    assert has_grip?("E7/G#", [4, -1, 2, 4, 3, -1])
    assert has_grip?("E7/B", [7, -1, 6, 7, 5, -1])
    assert has_grip?("Bm/F#", [2, -1, 4, 4, 3, -1])
  end

  test "extension chords get real grips" do
    assert has_grip?("G13", [3, -1, 3, 4, 5, -1])
    assert has_grip?("G7#5", [3, -1, 3, 4, 4, -1])
    assert has_grip?("B7sus4", [-1, 2, 4, 2, 5, -1])
    # the gypsy classic: 7b9 played as a dim7 rooted on the 3rd
    assert has_grip?("E7b9", [4, -1, 3, 4, 3, -1])
  end

  test "m7 lean drop grip (Nick's x7578x)" do
    assert has_grip?("Em7", [-1, 7, 5, 7, 8, -1])
    assert has_grip?("Dm7", [-1, 5, 3, 5, 6, -1])
  end

  test "Minor Swing TAB grips still exact" do
    assert has_grip?("Am6", [5, -1, 4, 5, 5, -1])
    assert has_grip?("Dm6", [10, -1, 9, 10, 10, -1])
    assert has_grip?("E7", [12, -1, 12, 13, 12, -1])
  end

  # ── property: every voicing of every catalog chord is tone-correct ───────
  test "all catalog-chord voicings contain only chord tones, bass lowest" do
    for name <- Catalog.distinct_chords(),
        {:ok, chord} <- [Chord.parse(name)],
        voicing <- Voicings.for_chord(name) do
      # substitutions (e.g. plain C shown as C6) sound their own quality's tones
      allowed =
        case voicing.tones_quality do
          nil -> allowed_pcs(chord)
          tq -> allowed_pcs(%{chord | quality: tq})
        end
      pcs = sounding_pcs(voicing.frets)

      wrong = Enum.reject(pcs, &MapSet.member?(allowed, &1))

      assert wrong == [],
             "#{name} (#{voicing.label}) frets #{inspect(voicing.frets)} " <>
               "sounds non-chord tones #{inspect(wrong)}"

      # lowest note must be the bass (inversion) or the root (root-position),
      # except extension grips (:other), which may be deliberately rootless
      # (e.g. 7b9 voiced as a dim7 off the 3rd)
      unless chord.quality == :other do
        low = lowest_pc(voicing.frets)
        ok_low = [chord.bass_pc, chord.root_pc] |> Enum.reject(&is_nil/1)

        assert low in ok_low,
               "#{name} (#{voicing.label}) lowest note pc #{low}, expected #{inspect(ok_low)}"
      end
    end
  end

  defp allowed_pcs(%Chord{quality: :other, root_pc: r, raw_suffix: suf, bass_pc: b}) do
    intervals = Map.get(@suffix_tones, suf, [])

    intervals
    |> Enum.map(&Integer.mod(r + &1, 12))
    |> then(&if(b, do: [b | &1], else: &1))
    |> MapSet.new()
  end

  defp allowed_pcs(%Chord{quality: q, root_pc: r, bass_pc: b}) do
    (@quality_tones[q] || [])
    |> Enum.map(&Integer.mod(r + &1, 12))
    |> then(&if(b, do: [b | &1], else: &1))
    |> MapSet.new()
  end
end
