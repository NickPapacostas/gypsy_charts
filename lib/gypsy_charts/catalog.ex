defmodule GypsyCharts.Catalog do
  @moduledoc """
  The Catalog context: tunes and their chord charts.
  """

  import Ecto.Query, warn: false

  alias GypsyCharts.Repo
  alias GypsyCharts.{Chord, Chords}
  alias GypsyCharts.Catalog.{Tune, Chart}

  @doc """
  List tunes, optionally filtered by a free-text query over title / composer / aliases.
  Each tune is returned with its charts preloaded (ordered by bpm).
  """
  def list_tunes(query \\ nil) do
    Tune
    |> maybe_search(query)
    |> order_by([t], asc: t.title)
    |> preload(charts: ^charts_order())
    |> Repo.all()
  end

  defp maybe_search(queryable, q) when q in [nil, ""], do: queryable

  defp maybe_search(queryable, q) do
    like = "%" <> String.replace(q, "%", "\\%") <> "%"

    from t in queryable,
      where:
        ilike(t.title, ^like) or ilike(t.composer, ^like) or
          fragment("array_to_string(?, ' ') ILIKE ?", t.aliases, ^like)
  end

  defp charts_order, do: from(c in Chart, order_by: [asc_nulls_last: c.bpm])

  @doc "Fetch a tune by slug with charts preloaded. Raises if not found."
  def get_tune_by_slug!(slug) do
    Tune
    |> preload(charts: ^charts_order())
    |> Repo.get_by!(slug: slug)
  end

  def count_tunes, do: Repo.aggregate(Tune, :count)
  def count_charts, do: Repo.aggregate(Chart, :count)

  @doc "All distinct canonical chord names used across every chart, sorted by root."
  def distinct_chords do
    Chart
    |> Repo.all()
    |> Enum.flat_map(&Chords.distinct_chords(&1.sections))
    |> Enum.uniq()
    |> Enum.sort_by(&chord_sort_key/1)
  end

  defp chord_sort_key(name) do
    case Chord.parse(name) do
      {:ok, c} -> {c.root_pc, name}
      :error -> {99, name}
    end
  end
end
