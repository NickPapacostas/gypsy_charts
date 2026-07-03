defmodule GypsyCharts.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    # Load the read-only chart catalog into memory (no database).
    GypsyCharts.Catalog.Loader.load!()

    children = [
      GypsyChartsWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:gypsy_charts, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: GypsyCharts.PubSub},
      # Start a worker by calling: GypsyCharts.Worker.start_link(arg)
      # {GypsyCharts.Worker, arg},
      # Start to serve requests, typically the last entry
      GypsyChartsWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: GypsyCharts.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    GypsyChartsWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
