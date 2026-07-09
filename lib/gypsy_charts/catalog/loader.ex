defmodule GypsyCharts.Catalog.Loader do
  @moduledoc """
  Loads the chart catalog from `priv/seed_data/tunes/*.json` (one file per
  tune, filename = slug) into `:persistent_term` at application start. The
  dataset is tiny and read-only, so we keep it entirely in memory — no
  database required. To add or edit a tune, edit its file and restart (or
  call `load!/0`).
  """

  alias GypsyCharts.Catalog.{Tune, Chart}
  alias GypsyCharts.Chords

  @key {__MODULE__, :catalog}

  @doc "Read the per-tune JSON files and store the built catalog in :persistent_term."
  def load! do
    dir = Application.app_dir(:gypsy_charts, "priv/seed_data/tunes")

    tunes =
      Path.wildcard(Path.join(dir, "*.json"))
      |> Enum.map(fn path -> path |> File.read!() |> Jason.decode!() |> build_tune() end)
      |> Enum.sort_by(&String.downcase(&1.title))

    by_slug = Map.new(tunes, &{&1.slug, &1})

    distinct_chords =
      tunes
      |> Enum.flat_map(fn t -> Enum.flat_map(t.charts, &Chords.distinct_chords(&1.sections)) end)
      |> Enum.uniq()
      |> Enum.sort_by(&chord_sort_key/1)

    :persistent_term.put(@key, %{
      tunes: tunes,
      by_slug: by_slug,
      distinct_chords: distinct_chords,
      chart_count: Enum.sum(Enum.map(tunes, &length(&1.charts)))
    })

    :ok
  end

  @doc "The loaded catalog map. Loads on demand if not present (e.g. in tests)."
  def catalog do
    case :persistent_term.get(@key, nil) do
      nil -> load!() && :persistent_term.get(@key)
      cat -> cat
    end
  end

  defp build_tune(t) do
    %Tune{
      title: t["title"],
      slug: slugify(t["title"]),
      composer: t["composer"],
      song_key: t["key"],
      form: t["form"],
      aliases: t["aliases"] || [],
      charts: Enum.map(t["charts"], &build_chart/1)
    }
  end

  defp build_chart(c) do
    yid = c["youtube_id"]

    %Chart{
      id: yid || "#{c["channel"]}-p#{c["page"]}",
      bpm: c["bpm"],
      channel: c["channel"],
      youtube_id: yid,
      thumbnail_url: yid && "https://i.ytimg.com/vi/#{yid}/maxresdefault.jpg",
      style_note: c["style_note"],
      status: c["status"] || "ok",
      sections: c["sections"] || []
    }
  end

  def slugify(title) do
    title
    |> :unicode.characters_to_nfd_binary()
    |> String.replace(~r/[\x{0300}-\x{036f}]/u, "")
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]+/, "-")
    |> String.trim("-")
  end

  defp chord_sort_key(name) do
    case GypsyCharts.Chord.parse(name) do
      {:ok, c} -> {c.root_pc, name}
      :error -> {99, name}
    end
  end
end
