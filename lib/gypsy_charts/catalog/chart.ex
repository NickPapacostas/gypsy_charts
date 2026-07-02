defmodule GypsyCharts.Catalog.Chart do
  use Ecto.Schema
  import Ecto.Changeset

  alias GypsyCharts.Catalog.Tune

  @statuses ~w(ok needs_review partial not_a_chart)

  schema "charts" do
    field :bpm, :integer
    field :channel, :string
    field :youtube_id, :string
    field :thumbnail_url, :string
    field :style_note, :string
    field :status, :string, default: "ok"
    # sections: [%{"label" => "A" | nil, "rows" => [[bar_string, ...], ...]}]
    field :sections, {:array, :map}, default: []

    belongs_to :tune, Tune

    timestamps()
  end

  @doc false
  def changeset(chart, attrs) do
    chart
    |> cast(attrs, [
      :bpm,
      :channel,
      :youtube_id,
      :thumbnail_url,
      :style_note,
      :status,
      :sections,
      :tune_id
    ])
    |> validate_required([:channel, :youtube_id, :tune_id])
    |> validate_inclusion(:status, @statuses)
    |> unique_constraint(:youtube_id)
  end

  @doc "YouTube watch URL for this chart's backing track."
  def youtube_url(%__MODULE__{youtube_id: id}), do: "https://www.youtube.com/watch?v=#{id}"

  @doc "Total bar count across all sections (useful for QA / display)."
  def bar_count(%__MODULE__{sections: sections}) do
    Enum.reduce(sections, 0, fn s, acc -> acc + Enum.sum(Enum.map(s["rows"], &length/1)) end)
  end
end
