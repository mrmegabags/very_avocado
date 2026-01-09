defmodule VeryAvocadoWeb.DeliveryLive do
  use VeryAvocadoWeb, :live_view

  alias VeryAvocado.Orders
  import VeryAvocadoWeb.FormatHelpers
  import VeryAvocadoWeb.DeliveryComponents

  @impl true
  def mount(%{"order_id" => order_id}, _session, socket) do
    socket =
      socket
      |> assign(order_id: order_id, order: nil, msg: nil)

    {:ok, load_order(socket)}
  end

  @impl true
  def handle_event("delivery:save", %{"receiver" => recv, "signature" => sig_data}, socket) do
    name = String.trim(recv["name"] || "")
    phone = String.trim(recv["phone"] || "")
    notes = String.trim(recv["notes"] || "")

    cond do
      String.length(name) < 2 ->
        {:noreply, assign(socket, msg: {:error, "Please enter the receiver name."})}

      String.length(phone) < 10 ->
        {:noreply, assign(socket, msg: {:error, "Please enter the receiver phone."})}

      not is_binary(sig_data) or String.length(sig_data) < 50 ->
        {:noreply, assign(socket, msg: {:error, "Please capture a signature first."})}

      true ->
        delivery = %{
          received_by: %{
            name: name,
            phone: phone,
            notes: notes,
            signed_at: DateTime.utc_now() |> DateTime.to_iso8601()
          },
          signature_data_url: sig_data
        }

        case Orders.save_delivery(socket.assigns.order_id, delivery) do
          {:ok, order} ->
            {:noreply,
             socket
             |> assign(order: order, msg: {:success, "Saved. Printing…"})
             |> push_event("sig:print", %{})}

          _ ->
            {:noreply, assign(socket, msg: {:error, "Order not found in demo storage."})}
        end
    end
  end

  def handle_event("delivery:clear_msg", _params, socket), do: {:noreply, assign(socket, msg: nil)}

  defp load_order(socket) do
    case Orders.get_order(socket.assigns.order_id) do
      {:ok, order} -> assign(socket, order: order)
      _ -> assign(socket, order: nil, msg: {:error, "Order not found in demo storage."})
    end
  end
end
