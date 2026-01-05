defmodule VeryAvocado.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      VeryAvocadoWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:very_avocado, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: VeryAvocado.PubSub},
      VeryAvocado.Orders,
      # Start a worker by calling: VeryAvocado.Worker.start_link(arg)
      # {VeryAvocado.Worker, arg},
      # Start to serve requests, typically the last entry
      VeryAvocadoWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: VeryAvocado.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    VeryAvocadoWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
