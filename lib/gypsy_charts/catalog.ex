defmodule GypsyCharts.Catalog do
  @moduledoc """
  The Catalog context: tunes and their chord charts, served from an in-memory
  catalog (see `GypsyCharts.Catalog.Loader`). No database.
  """

  alias GypsyCharts.Catalog.Loader

  defmodule NotFound do
    defexception message: "not found", plug_status: 404
  end

  @doc """
  List tunes, optionally filtered by a free-text query over title / composer /
  aliases. Returns them sorted by title, charts included.
  """
  def list_tunes(query \\ nil)

  def list_tunes(q) when q in [nil, ""], do: Loader.catalog().tunes

  def list_tunes(q) do
    needle = String.downcase(String.trim(q))
    Enum.filter(Loader.catalog().tunes, &matches?(&1, needle))
  end

  defp matches?(_tune, ""), do: true

  defp matches?(tune, needle) do
    haystack =
      [tune.title, tune.composer | tune.aliases]
      |> Enum.reject(&is_nil/1)
      |> Enum.join(" ")
      |> String.downcase()

    String.contains?(haystack, needle)
  end

  @doc "Fetch a tune by slug. Raises `NotFound` (404) if missing."
  def get_tune_by_slug!(slug) do
    case Map.get(Loader.catalog().by_slug, slug) do
      nil -> raise NotFound, message: "no tune with slug #{inspect(slug)}"
      tune -> tune
    end
  end

  def count_tunes, do: length(Loader.catalog().tunes)
  def count_charts, do: Loader.catalog().chart_count

  @doc "All distinct canonical chord names used across every chart, sorted by root."
  def distinct_chords, do: Loader.catalog().distinct_chords
end
