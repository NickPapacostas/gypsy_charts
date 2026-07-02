defmodule GypsyCharts.Repo.Migrations.CreateTunesAndCharts do
  use Ecto.Migration

  def change do
    create table(:tunes) do
      add :title, :string, null: false
      add :slug, :string, null: false
      add :composer, :string
      add :song_key, :string
      add :form, :string
      add :aliases, {:array, :string}, null: false, default: []

      timestamps()
    end

    create unique_index(:tunes, [:slug])
    create index(:tunes, [:title])

    create table(:charts) do
      add :tune_id, references(:tunes, on_delete: :delete_all), null: false
      add :bpm, :integer
      add :channel, :string, null: false
      add :youtube_id, :string, null: false
      add :thumbnail_url, :string
      add :style_note, :string
      add :status, :string, null: false, default: "ok"
      add :sections, {:array, :map}, null: false, default: []

      timestamps()
    end

    create index(:charts, [:tune_id])
    create unique_index(:charts, [:youtube_id])
  end
end
