defmodule GypsyCharts.Catalog.Tune do
  @moduledoc "In-memory tune: a canonical song with one or more charts."

  @enforce_keys [:title, :slug]
  defstruct [:title, :slug, :composer, :song_key, :form, aliases: [], charts: []]

  @type t :: %__MODULE__{}
end
