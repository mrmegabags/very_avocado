defmodule VeryAvocadoWeb.StoreLive do
  use VeryAvocadoWeb, :live_view

  alias VeryAvocado.{Catalog, Pricing, Orders}
  import VeryAvocadoWeb.FormatHelpers
  import VeryAvocadoWeb.StorefrontComponents

  @checkout_defaults %{
    full_name: "",
    phone: "",
    email: "",
    county: "Nairobi",
    area: "",
    address: "",
    instructions: "",
    order_type: "one_time",    # one_time | recurring
    frequency: "monthly",      # weekly | biweekly | monthly
    payment_method: "mpesa"    # mpesa | card
  }

  @checkout_keys Map.keys(@checkout_defaults)

  # ---------------------------
  # Mount / Render
  # ---------------------------

  @impl true
  def mount(_params, _session, socket) do
    products = Catalog.list_products()

    # Make sure keys match incoming params (which are always strings)
    products_by_id =
      Map.new(products, fn p ->
        {normalize_id(p.id), p}
      end)

    socket =
      socket
      |> assign(
        products: products,
        products_by_id: products_by_id,
        filter: "all",
        filtered_products: [],     # derived
        product_qty: %{},          # %{product_id => qty} defaults to 1
        cart: %{},                 # %{product_id => qty}
        cart_count: 0,             # derived
        cart_open: false,
        checkout_open: false,
        checkout_step: 1,
        checkout_msg: nil,
        tracked_order: nil,
        track_order_id: "",
        min_order_kes: Pricing.min_order_kes(),
        checkout: @checkout_defaults
      )
      |> recompute()

    {:ok, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.storefront_page
      products={@products}
      filtered_products={@filtered_products}
      products_by_id={@products_by_id}
      filter={@filter}
      product_qty={@product_qty}
      cart={@cart}
      cart_count={@cart_count}
      cart_open={@cart_open}
      totals={@totals}
      checkout_open={@checkout_open}
      checkout_step={@checkout_step}
      checkout={@checkout}
      checkout_msg={@checkout_msg}
      track_order_id={@track_order_id}
      tracked_order={@tracked_order}
      format_kes={&format_kes/1}
      min_order_kes={@min_order_kes}
    />
    """
  end

  @impl true
  def handle_params(%{"order_id" => order_id}, _uri, socket) do
    socket =
      socket
      |> assign(track_order_id: order_id)
      |> load_tracking(order_id)

    {:noreply, socket}
  end

  @impl true
  def handle_params(_params, _uri, socket), do: {:noreply, socket}

  # ---------------------------
  # Filters
  # ---------------------------

  @impl true
  def handle_event("set_filter", %{"filter" => f}, socket) do
    {:noreply, socket |> assign(filter: f) |> assign_filtered_products()}
  end

  # ---------------------------
  # Product qty selector
  # ---------------------------

  @impl true
  def handle_event("pqty_inc", %{"id" => id}, socket) do
    {:noreply, update_product_qty(socket, id, +1)}
  end

  @impl true
  def handle_event("pqty_dec", %{"id" => id}, socket) do
    {:noreply, update_product_qty(socket, id, -1)}
  end

  # ---------------------------
  # Cart actions
  # ---------------------------

  @impl true
  def handle_event("add_to_cart", %{"id" => id}, socket) do
    id = normalize_id(id)

    case Map.get(socket.assigns.products_by_id, id) do
      nil ->
        {:noreply, socket}

      p ->
        if p.coming_soon do
          {:noreply, socket}
        else
          qty = Map.get(socket.assigns.product_qty, id, 1)
          cart = Map.update(socket.assigns.cart, id, qty, &(&1 + qty))

          socket =
            socket
            |> assign(cart: cart, cart_open: true)
            |> recompute()

          {:noreply, socket}
        end
    end
  end

  @impl true
  def handle_event("cart_inc", %{"id" => id}, socket) do
    id = normalize_id(id)
    cart = Map.update(socket.assigns.cart, id, 1, &(&1 + 1))
    {:noreply, socket |> assign(cart: cart) |> recompute()}
  end

  @impl true
  def handle_event("cart_dec", %{"id" => id}, socket) do
    id = normalize_id(id)

    cart =
      socket.assigns.cart
      |> Map.update(id, 0, &max(0, &1 - 1))
      |> Enum.reject(fn {_k, v} -> v <= 0 end)
      |> Map.new()

    {:noreply, socket |> assign(cart: cart) |> recompute()}
  end

  @impl true
  def handle_event("cart_rm", %{"id" => id}, socket) do
    id = normalize_id(id)
    cart = Map.delete(socket.assigns.cart, id)
    {:noreply, socket |> assign(cart: cart) |> recompute()}
  end

  @impl true
  def handle_event("clear_cart", _params, socket) do
    {:noreply, socket |> assign(cart: %{}) |> recompute()}
  end

  # ---------------------------
  # Drawer + Modal open/close
  # ---------------------------

  @impl true
  def handle_event("open_cart", _params, socket), do: {:noreply, assign(socket, cart_open: true)}

  @impl true
  def handle_event("close_cart", _params, socket), do: {:noreply, assign(socket, cart_open: false)}

  @impl true
  def handle_event("open_checkout", _params, socket) do
    totals = socket.assigns.totals
    min_order_kes = socket.assigns.min_order_kes

    cond do
      map_size(socket.assigns.cart) == 0 ->
        {:noreply, assign(socket, checkout_msg: {:error, "Your cart is empty."})}

      totals.discounted_subtotal < min_order_kes ->
        {:noreply,
         assign(socket, checkout_msg: {:error, "Minimum order is #{format_kes(min_order_kes)}. Please add more items."})}

      true ->
        {:noreply,
         socket
         |> assign(checkout_open: true, checkout_step: 1, checkout_msg: nil)
         |> recompute()}
    end
  end

  @impl true
  def handle_event("close_checkout", _params, socket) do
    {:noreply, assign(socket, checkout_open: false, checkout_msg: nil)}
  end

  @impl true
  def handle_event("checkout_back", _params, socket) do
    step = max(1, socket.assigns.checkout_step - 1)
    {:noreply, socket |> assign(checkout_step: step, checkout_msg: nil) |> recompute()}
  end

  # ---------------------------
  # Checkout change
  # ---------------------------

  @impl true
  def handle_event("checkout_change", %{"checkout" => params}, socket) do
    updates = checkout_params_to_atoms(params)

    checkout =
      socket.assigns.checkout
      |> Map.merge(updates)

    {:noreply, socket |> assign(checkout: checkout, checkout_msg: nil) |> recompute()}
  end

  # ---------------------------
  # Checkout step forward
  # ---------------------------

  @impl true
  def handle_event("checkout_next", _params, socket) do
    step = socket.assigns.checkout_step

    case step do
      1 ->
        case validate_step1(socket.assigns.checkout) do
          :ok ->
            {:noreply, socket |> assign(checkout_step: 2, checkout_msg: nil) |> recompute()}

          {:error, msg} ->
            {:noreply, assign(socket, checkout_msg: {:error, msg})}
        end

      2 ->
        case validate_step2(socket.assigns.checkout) do
          :ok ->
            {:noreply, place_demo_order(socket)}

          {:error, msg} ->
            {:noreply, assign(socket, checkout_msg: {:error, msg})}
        end

      3 ->
        {:noreply, socket |> assign(checkout_open: false, cart_open: false)}
    end
  end

  # ---------------------------
  # Tracking
  # ---------------------------

  @impl true
  def handle_event("track", %{"order_id" => order_id}, socket) do
    order_id = String.trim(order_id || "")
    {:noreply, socket |> assign(track_order_id: order_id) |> load_tracking(order_id)}
  end

  @impl true
  def handle_event("track_latest", _params, socket) do
    case Orders.latest_order_id() do
      nil ->
        {:noreply,
         assign(socket, tracked_order: nil, checkout_msg: {:error, "No demo orders yet. Place an order first."})}

      order_id ->
        {:noreply, socket |> assign(track_order_id: order_id) |> load_tracking(order_id)}
    end
  end

  # ---------------------------
  # Derived assigns / Internals
  # ---------------------------

  defp recompute(socket) do
    socket
    |> assign_filtered_products()
    |> assign_cart_count()
    |> assign_totals()
  end

  defp assign_filtered_products(socket) do
    f = socket.assigns.filter
    products = socket.assigns.products

    filtered =
      Enum.filter(products, fn p ->
        f == "all" or Enum.member?(p.category, f)
      end)

    assign(socket, filtered_products: filtered)
  end

  defp assign_cart_count(socket) do
    count = Enum.reduce(socket.assigns.cart, 0, fn {_id, q}, acc -> acc + q end)
    assign(socket, cart_count: count)
  end

  defp update_product_qty(socket, id, delta) do
    id = normalize_id(id)
    q = Map.get(socket.assigns.product_qty, id, 1)
    q2 = clamp(q + delta, 1, 999)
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
      String.length(String.trim(c.full_name)) < 2 ->
        {:error, "Please enter your full name."}

      String.length(String.trim(c.phone)) < 10 ->
        {:error, "Please enter a valid phone number for payment and delivery."}

      String.length(String.trim(c.county)) < 2 ->
        {:error, "Please enter your county/city."}

      String.length(String.trim(c.address)) < 6 ->
        {:error, "Please enter a delivery address with a landmark or building name."}

      true ->
        :ok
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
          product_id: normalize_id(l.product.id),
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
      track_order_id: order_id,
      cart_open: false
    )
    |> recompute()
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
          updated = simulate_progress(order)
          _ = Orders.put_order(order_id, updated)
          assign(socket, tracked_order: updated, checkout_msg: nil)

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

  # ---- Safer param handling: no String.to_atom/1 ----

  defp checkout_params_to_atoms(params) when is_map(params) do
    Enum.reduce(@checkout_keys, %{}, fn key, acc ->
      skey = Atom.to_string(key)

      case Map.fetch(params, skey) do
        {:ok, v} -> Map.put(acc, key, v)
        :error -> acc
      end
    end)
  end

  defp normalize_id(id), do: id |> to_string() |> String.trim()
end
