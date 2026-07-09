defmodule GypsyCharts.Catalog.Chart do
  @moduledoc "In-memory chart: one transcribed arrangement of a tune."

  @enforce_keys [:id]
  defstruct [
    :id,
    :bpm,
    :channel,
    # nil for charts sourced from documents (e.g. the TGJC chordbook)
    :youtube_id,
    :thumbnail_url,
    :style_note,
    :status,
    # sections: [%{"label" => "A" | nil, "rows" => [[bar_string, ...], ...]}]
    sections: []
  ]

  @type t :: %__MODULE__{}

  @doc "YouTube watch URL for this chart's backing track, nil if not video-sourced."
  def youtube_url(%__MODULE__{youtube_id: nil}), do: nil
  def youtube_url(%__MODULE__{youtube_id: id}), do: "https://www.youtube.com/watch?v=#{id}"
end
