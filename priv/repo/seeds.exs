# Seed the catalog from priv/seed_data/charts.json
#
#     mix run priv/repo/seeds.exs
#
# Idempotent: wipes and reloads tunes/charts from the JSON each run.

alias GypsyCharts.Repo
alias GypsyCharts.Catalog.{Tune, Chart}

slugify = fn title ->
  title
  |> :unicode.characters_to_nfd_binary()
  |> String.replace(~r/[\x{0300}-\x{036f}]/u, "")
  |> String.downcase()
  |> String.replace(~r/[^a-z0-9]+/, "-")
  |> String.trim("-")
end

path = Path.join(:code.priv_dir(:gypsy_charts), "seed_data/charts.json")
data = path |> File.read!() |> Jason.decode!()

Repo.delete_all(Chart)
Repo.delete_all(Tune)

{tunes, charts} =
  Enum.reduce(data["tunes"], {0, 0}, fn t, {tc, cc} ->
    tune =
      %Tune{}
      |> Tune.changeset(%{
        title: t["title"],
        slug: slugify.(t["title"]),
        composer: t["composer"],
        song_key: t["key"],
        form: t["form"],
        aliases: t["aliases"] || []
      })
      |> Repo.insert!()

    n =
      Enum.reduce(t["charts"], 0, fn c, n ->
        yid = c["youtube_id"]

        %Chart{}
        |> Chart.changeset(%{
          tune_id: tune.id,
          bpm: c["bpm"],
          channel: c["channel"],
          youtube_id: yid,
          thumbnail_url: "https://i.ytimg.com/vi/#{yid}/maxresdefault.jpg",
          style_note: c["style_note"],
          status: c["status"] || "ok",
          sections: c["sections"]
        })
        |> Repo.insert!()

        n + 1
      end)

    {tc + 1, cc + n}
  end)

IO.puts("Seeded #{tunes} tunes / #{charts} charts.")
