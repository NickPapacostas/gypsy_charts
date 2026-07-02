defmodule GypsyCharts.Repo do
  use Ecto.Repo,
    otp_app: :gypsy_charts,
    adapter: Ecto.Adapters.Postgres
end
