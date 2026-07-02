defmodule GypsyCharts.Chords do
  @moduledoc """
  Bar-level rendering. A bar is a string of space-separated tokens where a token
  is a chord ("Am7"), a repeat ("%"), or an annotation ("stop"). Renders a bar
  into display cells for a given notation style / transposition.
  """

  alias GypsyCharts.Chord

  @styles [:symbol, :ascii, :roman, :nashville]
  def styles, do: @styles

  @doc """
  Render one bar string into a list of cells:

    * `%{kind: :repeat}`
    * `%{kind: :annotation, text: t}`
    * `%{kind: :chord, display: d, canonical: c}`  (canonical = transposed ASCII, voicing key)
  """
  def render_bar(bar, opts \\ []) when is_binary(bar) do
    bar
    |> String.split(~r/\s+/, trim: true)
    |> Enum.map(&render_token(&1, opts))
  end

  defp render_token("%", _opts), do: %{kind: :repeat}

  defp render_token(token, opts) do
    case Chord.parse(token) do
      {:ok, chord} ->
        %{
          kind: :chord,
          display: Chord.render(chord, opts),
          canonical: Chord.canonical(chord, Keyword.get(opts, :semitones, 0), Keyword.get(opts, :key))
        }

      :error ->
        %{kind: :annotation, text: token}
    end
  end

  @doc "Distinct canonical chords used across a chart's sections (for voicing lookups)."
  def distinct_chords(sections, opts \\ []) do
    for section <- sections,
        row <- section["rows"],
        bar <- row,
        cell <- render_bar(bar, opts),
        cell.kind == :chord,
        uniq: true,
        do: cell.canonical
  end
end
