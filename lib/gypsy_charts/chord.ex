defmodule GypsyCharts.Chord do
  @moduledoc """
  Parse and render a single chord token (e.g. "Am7b5", "G/B", "EmMaj7").

  A chord is `root [+ suffix] [/ bass]`. We keep the original spelling for
  zero-transpose rendering and pitch classes (0..11) for transposition and
  roman/nashville analysis. The suffix is mapped to a canonical `quality` so it
  can be rendered as a pretty symbol (ø, °, Δ) or plain ASCII (m7b5, dim7, maj7).
  """

  defstruct [:root_pc, :root_name, :quality, :bass_pc, :bass_name, raw_suffix: nil, optional: false]

  @type t :: %__MODULE__{}

  @sharps ~w(C C# D D# E F F# G G# A A# B)
  @flats ~w(C Db D Eb E F Gb G Ab A Bb B)

  @pc %{
    "C" => 0, "C#" => 1, "Db" => 1, "D" => 2, "D#" => 3, "Eb" => 3, "E" => 4,
    "Fb" => 4, "E#" => 5, "F" => 5, "F#" => 6, "Gb" => 6, "G" => 7, "G#" => 8,
    "Ab" => 8, "A" => 9, "A#" => 10, "Bb" => 10, "B" => 11, "Cb" => 11
  }

  # quality id => {ascii_suffix, symbol_suffix, roman_case}
  # roman_case drives numeral casing/decoration: :maj :min :dim :halfdim :aug
  @qualities %{
    maj: {"", "", :maj},
    min: {"m", "m", :min},
    dom7: {"7", "7", :maj},
    maj7: {"maj7", "Δ", :maj},
    min7: {"m7", "m7", :min},
    m7b5: {"m7b5", "ø", :halfdim},
    dim7: {"dim7", "°", :dim},
    six: {"6", "6", :maj},
    min6: {"m6", "m6", :min},
    nine: {"9", "9", :maj},
    min_maj7: {"mMaj7", "mΔ", :min},
    aug: {"aug", "+", :aug}
  }

  # Recognised suffix spellings (case-sensitive) => quality id.
  @suffix_map %{
    "" => :maj,
    "m" => :min, "min" => :min, "-" => :min,
    "7" => :dom7, "dom7" => :dom7,
    "maj7" => :maj7, "Maj7" => :maj7, "M7" => :maj7, "Δ" => :maj7, "ma7" => :maj7,
    "m7" => :min7, "min7" => :min7, "-7" => :min7,
    "m7b5" => :m7b5, "min7b5" => :m7b5, "ø" => :m7b5, "Ø" => :m7b5, "-7b5" => :m7b5,
    "dim" => :dim7, "dim7" => :dim7, "°" => :dim7, "o" => :dim7,
    "6" => :six,
    "m6" => :min6, "min6" => :min6, "-6" => :min6,
    "9" => :nine,
    "mMaj7" => :min_maj7, "mM7" => :min_maj7, "minMaj7" => :min_maj7, "mΔ" => :min_maj7,
    "m7M" => :min_maj7, "mmaj7" => :min_maj7,
    "aug" => :aug, "+" => :aug
  }

  @doc "Parse a chord token. Returns `{:ok, chord}` or `:error`."
  @spec parse(String.t()) :: {:ok, t} | :error
  def parse(token) when is_binary(token) do
    token = String.trim(token)

    {token, optional} =
      case Regex.run(~r/^\((.*)\)$/u, token) do
        [_, inner] -> {inner, true}
        _ -> {token, false}
      end

    {chord_part, bass_part} =
      case String.split(token, "/", parts: 2) do
        [c, b] -> {c, b}
        [c] -> {c, nil}
      end

    with {:ok, root_name, suffix} <- split_root(chord_part),
         root_pc when is_integer(root_pc) <- Map.get(@pc, root_name, :error) do
      # Unknown suffixes (e.g. "7#5", "7b9", "13") fall back to :other and render
      # literally; the root still transposes correctly.
      {quality, raw} =
        case Map.fetch(@suffix_map, suffix) do
          {:ok, q} -> {q, nil}
          :error -> {:other, suffix}
        end

      {bass_pc, bass_name} = parse_bass(bass_part)

      {:ok,
       %__MODULE__{
         root_pc: root_pc,
         root_name: root_name,
         quality: quality,
         raw_suffix: raw,
         bass_pc: bass_pc,
         bass_name: bass_name,
         optional: optional
       }}
    else
      _ -> :error
    end
  end

  defp split_root(str) do
    case Regex.run(~r/^([A-G])([#b]?)(.*)$/u, str) do
      [_, letter, acc, suffix] -> {:ok, letter <> acc, suffix}
      _ -> :error
    end
  end

  defp parse_bass(nil), do: {nil, nil}

  defp parse_bass(str) do
    case split_root(str) do
      {:ok, name, ""} -> {Map.get(@pc, name), name}
      _ -> {nil, nil}
    end
  end

  @doc """
  Render a chord to a string.

  Options:
    * `:style` - `:symbol` (default), `:ascii`, `:roman`, `:nashville`
    * `:semitones` - transpose by N semitones (default 0)
    * `:key` - concert key string (e.g. "D", "Gm") for spelling + roman/nashville
  """
  @spec render(t, keyword) :: String.t()
  def render(%__MODULE__{} = chord, opts \\ []) do
    style = Keyword.get(opts, :style, :symbol)
    semitones = Keyword.get(opts, :semitones, 0)
    key = Keyword.get(opts, :key)

    text =
      case style do
        :roman -> render_roman(chord, key, semitones)
        :nashville -> render_nashville(chord, key, semitones)
        _ -> render_letter(chord, style, semitones, key)
      end

    if chord.optional, do: "(" <> text <> ")", else: text
  end

  @doc "Canonical ASCII form after transposition — stable id / voicing lookup key."
  @spec canonical(t, integer, String.t() | nil) :: String.t()
  def canonical(%__MODULE__{} = chord, semitones \\ 0, key \\ nil),
    do: render_letter(%{chord | optional: false}, :ascii, semitones, key)

  # --- letter-name rendering (symbol / ascii) ---

  defp render_letter(%{quality: :other} = chord, _style, semitones, key) do
    root = spell(chord.root_pc, chord.root_name, semitones, key)
    base = root <> (chord.raw_suffix || "")

    case chord.bass_pc do
      nil -> base
      bpc -> base <> "/" <> spell(bpc, chord.bass_name, semitones, key)
    end
  end

  defp render_letter(chord, style, semitones, key) do
    {ascii, sym, _case} = Map.fetch!(@qualities, chord.quality)
    suffix = if style == :ascii, do: ascii, else: sym

    root = spell(chord.root_pc, chord.root_name, semitones, key)
    base = root <> suffix

    case chord.bass_pc do
      nil -> base
      bpc -> base <> "/" <> spell(bpc, chord.bass_name, semitones, key)
    end
  end

  # spell a pitch class; preserve original name when not transposing
  defp spell(pc, original_name, 0, _key), do: original_name || elem_at(@sharps, pc)

  defp spell(pc, _original, semitones, key) do
    new_pc = Integer.mod(pc + semitones, 12)
    table = if flat_key?(key), do: @flats, else: @sharps
    elem_at(table, new_pc)
  end

  defp elem_at(list, i), do: Enum.at(list, i)

  @flat_roots MapSet.new(~w(F Bb Eb Ab Db Gb Dm Gm Cm Fm Bbm Ebm F- Bb- Eb- Ab-))
  defp flat_key?(nil), do: false
  defp flat_key?(key), do: MapSet.member?(@flat_roots, key)

  # --- roman numeral ---

  @roman_major {"I", "bII", "II", "bIII", "III", "IV", "#IV", "V", "bVI", "VI", "bVII", "VII"}

  defp render_roman(chord, key, semitones) do
    key_pc = key_pc(key)
    degree = Integer.mod(chord.root_pc + semitones - key_pc, 12)
    base = elem(@roman_major, degree)
    rcase = if chord.quality == :other, do: :maj, else: elem(Map.fetch!(@qualities, chord.quality), 2)

    numeral =
      case rcase do
        c when c in [:min, :dim, :halfdim] -> String.downcase(base)
        _ -> base
      end

    decoration = if chord.quality == :other, do: chord.raw_suffix, else: roman_decoration(chord.quality)
    numeral <> decoration <> roman_bass(chord, key, semitones)
  end

  defp roman_decoration(:dim7), do: "°7"
  defp roman_decoration(:m7b5), do: "ø7"
  defp roman_decoration(:aug), do: "+"
  defp roman_decoration(:dom7), do: "7"
  defp roman_decoration(:maj7), do: "maj7"
  defp roman_decoration(:min7), do: "7"
  defp roman_decoration(:six), do: "6"
  defp roman_decoration(:min6), do: "6"
  defp roman_decoration(:nine), do: "9"
  defp roman_decoration(:min_maj7), do: "maj7"
  defp roman_decoration(_), do: ""

  defp roman_bass(%{bass_pc: nil}, _key, _semi), do: ""

  defp roman_bass(%{bass_pc: bpc}, key, semi) do
    degree = Integer.mod(bpc + semi - key_pc(key), 12)
    "/" <> elem(@roman_major, degree)
  end

  # --- nashville numbers ---

  @nashville {"1", "b2", "2", "b3", "3", "4", "#4", "5", "b6", "6", "b7", "7"}

  defp render_nashville(chord, key, semitones) do
    key_pc = key_pc(key)
    degree = Integer.mod(chord.root_pc + semitones - key_pc, 12)
    ascii = if chord.quality == :other, do: chord.raw_suffix, else: elem(Map.fetch!(@qualities, chord.quality), 0)
    num = elem(@nashville, degree)

    bass =
      case chord.bass_pc do
        nil -> ""
        bpc -> "/" <> elem(@nashville, Integer.mod(bpc + semitones - key_pc, 12))
      end

    num <> ascii <> bass
  end

  # --- keys ---

  @doc "Pitch class of a key string like \"D\", \"Gm\", \"Bb\"."
  def key_pc(nil), do: 0

  def key_pc(key) do
    root =
      case Regex.run(~r/^([A-G][#b]?)/u, key) do
        [_, r] -> r
        _ -> "C"
      end

    Map.get(@pc, root, 0)
  end

  @doc "Semitone distance to transpose FROM `from_key` TO `to_key`."
  def transpose_interval(from_key, to_key),
    do: Integer.mod(key_pc(to_key) - key_pc(from_key), 12)
end
