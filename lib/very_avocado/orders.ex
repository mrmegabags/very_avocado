defmodule VeryAvocado.Orders do
  @moduledoc """
  Demo in-memory order storage using ETS.
  """

  use GenServer

  @table :va_orders

  ## Public API

  def start_link(_opts), do: GenServer.start_link(__MODULE__, %{}, name: __MODULE__)

  def create_order(order) when is_map(order) do
    GenServer.call(__MODULE__, {:create, order})
  end

  def get_order(order_id) when is_binary(order_id) do
    case :ets.lookup(@table, order_id) do
      [{^order_id, order}] -> {:ok, order}
      _ -> {:error, :not_found}
    end
  end

  def put_order(order_id, order) when is_binary(order_id) and is_map(order) do
    :ets.insert(@table, {order_id, order})
    :ok
  end

  def latest_order_id do
    GenServer.call(__MODULE__, :latest)
  end

  def save_delivery(order_id, delivery_map) when is_map(delivery_map) do
    GenServer.call(__MODULE__, {:save_delivery, order_id, delivery_map})
  end

  ## Server

  @impl true
  def init(_state) do
    :ets.new(@table, [:named_table, :public, :set, read_concurrency: true])
    {:ok, %{latest: nil}}
  end

  @impl true
  def handle_call({:create, order}, _from, state) do
    order_id = order.order_id
    :ets.insert(@table, {order_id, order})
    {:reply, {:ok, order_id}, %{state | latest: order_id}}
  end

  def handle_call(:latest, _from, state) do
    {:reply, state.latest, state}
  end

  def handle_call({:save_delivery, order_id, delivery_map}, _from, state) do
    with {:ok, order} <- get_order(order_id) do
      updated =
        order
        |> Map.put(:delivery, delivery_map)
        |> put_delivered_tracking()

      :ets.insert(@table, {order_id, updated})
      {:reply, {:ok, updated}, state}
    else
      _ -> {:reply, {:error, :not_found}, state}
    end
  end

  defp put_delivered_tracking(order) do
    now = DateTime.utc_now() |> DateTime.to_iso8601()

    update_event = fn events, title, note ->
      Enum.map(events, fn e ->
        if e.title == title do
          %{e | done: true, note: note, at: now}
        else
          e
        end
      end)
    end

    order
    |> Map.update!(:tracking, fn tr ->
      %{tr | events: update_event.(tr.events, "Delivered", "Delivered and signed.")}
    end)
  end
end
