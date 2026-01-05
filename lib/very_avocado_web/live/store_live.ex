defmodule VeryAvocadoWeb.StoreLive do
  use VeryAvocadoWeb, :live_view

  alias VeryAvocado.{Catalog, Pricing, Orders}
  import VeryAvocadoWeb.FormatHelpers

  @impl true
  def mount(_params, _session, socket) do
    products = Catalog.list_products()
    products_by_id = Map.new(products, fn p -> {p.id, p} end)

    socket =
      socket
      |> assign(
        products: products,
        products_by_id: products_by_id,
        filter: "all",
        product_qty: %{},        # per-product selector qty (defaults to 1)
        cart: %{},               # %{product_id => qty}
        cart_open: false,
        checkout_open: false,
        checkout_step: 1,
        checkout_msg: nil,
        tracked_order: nil,
        track_order_id: "",
        checkout: %{
          full_name: "",
          phone: "",
          email: "",
          county: "Nairobi",
          area: "",
          address: "",
          instructions: "",
          order_type: "one_time",  # one_time | recurring
          frequency: "monthly",    # weekly | biweekly | monthly
          payment_method: "mpesa"  # mpesa | card
        }
      )
      |> assign_totals()

    {:ok, socket}
  end

  @impl true
  def handle_params(%{"order_id" => order_id}, _uri, socket) do
    socket =
      socket
      |> assign(track_order_id: order_id)
      |> load_tracking(order_id)

    {:noreply, socket}
  end

  def handle_params(_params, _uri, socket), do: {:noreply, socket}

  ## Filters

  @impl true
  def handle_event("set_filter", %{"filter" => f}, socket) do
    {:noreply, assign(socket, filter: f)}
  end

  ## Product qty selector (on product card)

  def handle_event("pqty_inc", %{"id" => id}, socket) do
    {:noreply, update_product_qty(socket, id, +1)}
  end

  def handle_event("pqty_dec", %{"id" => id}, socket) do
    {:noreply, update_product_qty(socket, id, -1)}
  end

  ## Cart actions

  def handle_event("add_to_cart", %{"id" => id}, socket) do
    p = socket.assigns.products_by_id[id]
    if p.coming_soon do
      {:noreply, socket}
    else
      qty = Map.get(socket.assigns.product_qty, id, 1)
      cart = Map.update(socket.assigns.cart, id, qty, &(&1 + qty))

      socket =
        socket
        |> assign(cart: cart, cart_open: true)
        |> assign_totals()

      {:noreply, socket}
    end
  end

  def handle_event("cart_inc", %{"id" => id}, socket) do
    cart = Map.update(socket.assigns.cart, id, 1, &(&1 + 1))
    {:noreply, socket |> assign(cart: cart) |> assign_totals()}
  end

  def handle_event("cart_dec", %{"id" => id}, socket) do
    cart =
      socket.assigns.cart
      |> Map.update(id, 0, &max(0, &1 - 1))
      |> Enum.reject(fn {_k, v} -> v <= 0 end)
      |> Map.new()

    {:noreply, socket |> assign(cart: cart) |> assign_totals()}
  end

  def handle_event("cart_rm", %{"id" => id}, socket) do
    cart = Map.delete(socket.assigns.cart, id)
    {:noreply, socket |> assign(cart: cart) |> assign_totals()}
  end

  def handle_event("clear_cart", _params, socket) do
    {:noreply, socket |> assign(cart: %{}) |> assign_totals()}
  end

  ## Drawer + Modal open/close

  def handle_event("open_cart", _params, socket), do: {:noreply, assign(socket, cart_open: true)}
  def handle_event("close_cart", _params, socket), do: {:noreply, assign(socket, cart_open: false)}

  def handle_event("open_checkout", _params, socket) do
    totals = socket.assigns.totals

    cond do
      map_size(socket.assigns.cart) == 0 ->
        {:noreply, assign(socket, checkout_msg: {:error, "Your cart is empty."})}

      totals.discounted_subtotal < Pricing.min_order_kes() ->
        {:noreply, assign(socket, checkout_msg: {:error, "Minimum order is #{format_kes(Pricing.min_order_kes())}. Please add more items."})}

      true ->
        {:noreply,
         socket
         |> assign(checkout_open: true, checkout_step: 1, checkout_msg: nil)
         |> assign_totals()}
    end
  end

  def handle_event("close_checkout", _params, socket) do
    {:noreply, assign(socket, checkout_open: false, checkout_msg: nil)}
  end

  def handle_event("checkout_back", _params, socket) do
    step = max(1, socket.assigns.checkout_step - 1)
    {:noreply, assign(socket, checkout_step: step, checkout_msg: nil) |> assign_totals()}
  end

  ## Checkout change

  def handle_event("checkout_change", %{"checkout" => params}, socket) do
    checkout =
      socket.assigns.checkout
      |> Map.merge(string_map_to_atom_keys(params), fn _k, _old, new -> new end)

    {:noreply, socket |> assign(checkout: checkout, checkout_msg: nil) |> assign_totals()}
  end

  ## Checkout step forward

  def handle_event("checkout_next", _params, socket) do
    step = socket.assigns.checkout_step

    case step do
      1 ->
        case validate_step1(socket.assigns.checkout) do
          :ok -> {:noreply, assign(socket, checkout_step: 2, checkout_msg: nil) |> assign_totals()}
          {:error, msg} -> {:noreply, assign(socket, checkout_msg: {:error, msg})}
        end

      2 ->
        case validate_step2(socket.assigns.checkout) do
          :ok ->
            # Demo “payment”: confirm immediately and create order
            {:noreply, place_demo_order(socket)}

          {:error, msg} ->
            {:noreply, assign(socket, checkout_msg: {:error, msg})}
        end

      3 ->
        # Close and jump user to tracking section
        {:noreply, socket |> assign(checkout_open: false, cart_open: false)}
    end
  end

  ## Tracking

  def handle_event("track", %{"order_id" => order_id}, socket) do
    {:noreply, socket |> assign(track_order_id: order_id) |> load_tracking(order_id)}
  end

  def handle_event("track_latest", _params, socket) do
    case Orders.latest_order_id() do
      nil -> {:noreply, assign(socket, tracked_order: nil, checkout_msg: {:error, "No demo orders yet. Place an order first."})}
      order_id -> {:noreply, socket |> assign(track_order_id: order_id) |> load_tracking(order_id)}
    end
  end

  ## Internals

  defp update_product_qty(socket, id, delta) do
    q = Map.get(socket.assigns.product_qty, id, 1)
    q2 = q + delta |> clamp(1, 999)
    assign(socket, product_qty: Map.put(socket.assigns.product_qty, id, q2))
  end

  defp clamp(n, min, max), do: max(min, min(n, max))

  defp assign_totals(socket) do
    c = socket.assigns.checkout

    totals =
      Pricing.totals(
        socket.assigns.cart,
        socket.assigns.products_by_id,
        %{
          recurring: c.order_type == "recurring",
          county: c.county
        }
      )

    assign(socket, totals: totals)
  end

  defp validate_step1(c) do
    cond do
      String.length(String.trim(c.full_name)) < 2 -> {:error, "Please enter your full name."}
      String.length(String.trim(c.phone)) < 10 -> {:error, "Please enter a valid phone number for payment and delivery."}
      String.length(String.trim(c.county)) < 2 -> {:error, "Please enter your county/city."}
      String.length(String.trim(c.address)) < 6 -> {:error, "Please enter a delivery address with a landmark or building name."}
      true -> :ok
    end
  end

  defp validate_step2(c) do
    cond do
      c.payment_method not in ["mpesa", "card"] ->
        {:error, "Please select a payment method."}

      c.order_type == "recurring" and c.payment_method == "mpesa" ->
        {:error, "For true recurring billing, use Card. (Demo rule mirroring your original UI.)"}

      true ->
        :ok
    end
  end

  defp place_demo_order(socket) do
    totals = socket.assigns.totals
    c = socket.assigns.checkout

    order_id = make_order_id()
    now = DateTime.utc_now() |> DateTime.to_iso8601()

    items =
      totals.lines
      |> Enum.map(fn l ->
        %{
          product_id: l.product.id,
          name: l.product.name,
          variant: l.product.variant,
          sku: l.product.sku,
          qty: l.qty,
          unit_price: l.unit,
          line_total: l.line
        }
      end)

    order = %{
      order_id: order_id,
      created_at: now,
      customer: %{
        name: c.full_name,
        phone: c.phone,
        email: c.email,
        county: c.county,
        area: c.area,
        address: c.address,
        instructions: c.instructions
      },
      plan: %{
        type: c.order_type,
        frequency: if(c.order_type == "recurring", do: c.frequency, else: nil)
      },
      payment: %{
        method: c.payment_method,
        status: "confirmed",
        confirmed_at: now
      },
      totals: totals,
      items: items,
      tracking: %{
        order_id: order_id,
        events: initial_tracking(now)
      }
    }

    {:ok, _} = Orders.create_order(order)

    socket
    |> assign(
      cart: %{},
      checkout_step: 3,
      checkout_msg: {:success, "Payment confirmed. Your order is queued for fulfillment."},
      track_order_id: order_id
    )
    |> assign_totals()
    |> load_tracking(order_id)
  end

  defp initial_tracking(now_iso) do
    [
      %{title: "Order placed", note: "Order created and awaiting payment.", at: now_iso, done: true},
      %{title: "Payment confirmed", note: "We have received your payment.", at: now_iso, done: true},
      %{title: "Packed", note: "Preparing your order for dispatch.", at: nil, done: false},
      %{title: "Dispatched", note: "Handed over to delivery partner.", at: nil, done: false},
      %{title: "Out for delivery", note: "Rider is en route.", at: nil, done: false},
      %{title: "Delivered", note: "Delivery note signed on delivery.", at: nil, done: false}
    ]
  end

  defp load_tracking(socket, order_id) do
    order_id = String.trim(order_id || "")

    if order_id == "" do
      assign(socket, tracked_order: nil)
    else
      case Orders.get_order(order_id) do
        {:ok, order} ->
          # Demo progression based on time since payment confirmation
          updated = simulate_progress(order)
          Orders.put_order(order_id, updated)
          assign(socket, tracked_order: updated)

        {:error, _} ->
          assign(socket, tracked_order: nil, checkout_msg: {:error, "Order not found in demo storage."})
      end
    end
  end

  defp simulate_progress(order) do
    confirmed_at = get_in(order, [:payment, :confirmed_at])

    with true <- is_binary(confirmed_at),
         {:ok, dt, _} <- DateTime.from_iso8601(confirmed_at) do
      elapsed_min = DateTime.diff(DateTime.utc_now(), dt, :second) / 60.0

      order
      |> maybe_mark("Packed", "Order packed and sealed.", elapsed_min > 0.4)
      |> maybe_mark("Dispatched", "Dispatched from our kitchen.", elapsed_min > 0.8)
      |> maybe_mark("Out for delivery", "Rider assigned and en route.", elapsed_min > 1.2)
      |> maybe_mark("Delivered", "Delivered successfully. Signature pending in demo.", elapsed_min > 1.8)
    else
      _ -> order
    end
  end

  defp maybe_mark(order, title, note, true) do
    now = DateTime.utc_now() |> DateTime.to_iso8601()

    update_events =
      Enum.map(order.tracking.events, fn e ->
        if e.title == title and e.done == false do
          %{e | done: true, note: note, at: now}
        else
          e
        end
      end)

    put_in(order, [:tracking, :events], update_events)
  end

  defp maybe_mark(order, _title, _note, false), do: order

  defp make_order_id do
    y = Date.utc_today().year
    chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" |> String.graphemes()

    rand =
      1..6
      |> Enum.map(fn _ -> Enum.random(chars) end)
      |> Enum.join()

    "VA-#{y}-#{rand}"
  end

  defp string_map_to_atom_keys(map) do
    map
    |> Enum.map(fn {k, v} ->
      key =
        case k do
          "full_name" -> :full_name
          "phone" -> :phone
          "email" -> :email
          "county" -> :county
          "area" -> :area
          "address" -> :address
          "instructions" -> :instructions
          "order_type" -> :order_type
          "frequency" -> :frequency
          "payment_method" -> :payment_method
          _ -> String.to_atom(k)
        end

      {key, v}
    end)
    |> Map.new()
  end
end
