defmodule GypsyCharts.Catalog.Chart do
  @moduledoc "In-memory chart: one transcribed arrangement of a tune."

  @enforce_keys [:id, :youtube_id]
  defstruct [
    :id,
    :bpm,
    :channel,
    :youtube_id,
    :thumbnail_url,
    :style_note,
    :status,
    # sections: [%{"label" => "A" | nil, "rows" => [[bar_string, ...], ...]}]
    sections: []
  ]

  @type t :: %__MODULE__{}

  @doc "YouTube watch URL for this chart's backing track."
  def youtube_url(%__MODULE__{youtube_id: id}), do: "https://www.youtube.com/watch?v=#{id}"
end
