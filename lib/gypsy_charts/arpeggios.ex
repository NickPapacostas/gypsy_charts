defmodule GypsyCharts.Arpeggios do
  @moduledoc """
  Chord-tone arpeggios, generated from theory rather than stored shapes.

  An arpeggio is simply all the chord's tones within a fret window. Given a chord
  (root + quality) we compute the notes on every string inside a 5-fret position,
  anchored at the root on the 6th and 5th strings (two "vertical" positions, in the
  spirit of the Gypsy & Jazz Arpeggio Index's per-position layout). Each note is
  tagged with its scale degree and whether it is the root.
  """

  alias GypsyCharts.Chord

  @open {4, 9, 2, 7, 11, 4}
  @span 5

  # quality => interval set (semitones from root)
  @intervals %{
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
    min_maj7: [0, 3, 7, 11]
  }

  @degree %{0 => "R", 2 => "9", 3 => "♭3", 4 => "3", 6 => "♭5", 7 => "5", 9 => "6", 10 => "♭7", 11 => "7"}

  @doc "Whether we can build an arpeggio for this chord name."
  def supported?(name) do
    case Chord.parse(name) do
      {:ok, %Chord{quality: q}} -> Map.has_key?(@intervals, q)
      _ -> false
    end
  end

  @doc """
  Arpeggio positions for a chord name: `[%{label, base_fret, span, notes}]`,
  where each note is `%{string, fret, degree, root?}` (string 0 = low E).
  Returns [] for unsupported chords.
  """
  def for_chord(name) do
    with {:ok, %Chord{root_pc: root_pc, quality: q}} <- Chord.parse(name),
         intervals when is_list(intervals) <- Map.get(@intervals, q) do
      tones = MapSet.new(Enum.map(intervals, &Integer.mod(root_pc + &1, 12)))

      [{"6th-string root", 6}, {"5th-string root", 5}]
      |> Enum.map(fn {label, string} ->
        base = anchor_fret(root_pc, string)
        %{label: label, base_fret: base, span: @span, notes: notes(tones, root_pc, base)}
      end)
    else
      _ -> []
    end
  end

  # fret where the root sits on the given string (1..12, never 0/open)
  defp anchor_fret(root_pc, string) do
    case Integer.mod(root_pc - elem(@open, 6 - string), 12) do
      0 -> 12
      n -> n
    end
  end

  defp notes(tones, root_pc, base) do
    for s <- 0..5, f <- base..(base + @span - 1),
        pc = Integer.mod(elem(@open, s) + f, 12),
        MapSet.member?(tones, pc) do
      %{string: s, fret: f, degree: Map.get(@degree, Integer.mod(pc - root_pc, 12), "?"), root?: pc == root_pc}
    end
  end
end
