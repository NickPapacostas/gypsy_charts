defmodule GypsyCharts.Catalog.Tune do
  use Ecto.Schema
  import Ecto.Changeset

  alias GypsyCharts.Catalog.Chart

  schema "tunes" do
    field :title, :string
    field :slug, :string
    field :composer, :string
    field :song_key, :string
    field :form, :string
    field :aliases, {:array, :string}, default: []

    has_many :charts, Chart

    timestamps()
  end

  @doc false
  def changeset(tune, attrs) do
    tune
    |> cast(attrs, [:title, :slug, :composer, :song_key, :form, :aliases])
    |> validate_required([:title, :slug])
    |> unique_constraint(:slug)
  end
end
