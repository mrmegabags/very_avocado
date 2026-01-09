defmodule VeryAvocadoWeb.StorefrontComponents do
  use Phoenix.Component

  # ---------- Public: page wrapper ----------

  attr :products, :list, required: true
  attr :products_by_id, :map, required: true
  attr :filter, :string, required: true
  attr :product_qty, :map, required: true

  attr :cart, :map, required: true
  attr :cart_open, :boolean, required: true

  attr :totals, :map, required: true
  attr :checkout_open, :boolean, required: true
  attr :checkout_step, :integer, required: true
  attr :checkout, :map, required: true
  attr :checkout_msg, :any, required: true

  attr :track_order_id, :string, required: true
  attr :tracked_order, :any, required: true

  # Pass your formatter from the LiveView/template: format_kes={&format_kes/1}
  attr :format_kes, :any, required: true

  # Pass min order amount from template: min_order_kes={VeryAvocado.Pricing.min_order_kes()}
  attr :min_order_kes, :integer, required: true

  def storefront_page(assigns) do
    ~H"""
    <div id="progress" class="" aria-hidden="true"></div>

    <.navbar cart={@cart} />

    <main id="top" tabindex="-1">
      <.hero />

      <.shop
        products={@products}
        filter={@filter}
        product_qty={@product_qty}
        format_kes={@format_kes}
      />

      <.tracking
        track_order_id={@track_order_id}
        tracked_order={@tracked_order}
      />
    </main>

    <.cart_overlay cart_open={@cart_open} />

    <.cart_drawer
      cart_open={@cart_open}
      cart={@cart}
      products_by_id={@products_by_id}
      totals={@totals}
      format_kes={@format_kes}
      min_order_kes={@min_order_kes}
    />

    <.checkout_modal
      checkout_open={@checkout_open}
      checkout_step={@checkout_step}
      checkout={@checkout}
      totals={@totals}
      track_order_id={@track_order_id}
      checkout_msg={@checkout_msg}
      format_kes={@format_kes}
    />
    """
  end

  # ---------- Nav ----------

  attr :cart, :map, required: true
  def navbar(assigns) do
    cart_count = Enum.reduce(assigns.cart, 0, fn {_id, q}, acc -> acc + q end)
    assigns = assign(assigns, :cart_count, cart_count)

    ~H"""
    <header class="nav" role="banner">
      <div class="container nav-inner">
        <div class="brand" aria-label="Very Avocado">
          <div class="brand-badge" aria-hidden="true">ChMa</div>
          <div>Chakula Mart</div>
        </div>

        <nav class="nav-links" aria-label="Primary">
          <a href="#top">Home</a>
          <a href="#shop">Shop</a>
          <a href="#track">Track</a>
        </nav>

        <div class="nav-actions">
          <button class="cart-btn" type="button" phx-click="open_cart" aria-label="Open cart">
            Cart
            <span class="cart-badge" aria-label="Cart item count"><%= @cart_count %></span>
          </button>
        </div>
      </div>
    </header>
    """
  end

  # ---------- Hero ----------

  def hero(assigns) do
    ~H"""
    <section class="hero" aria-label="Hero">
      <div class="container hero-grid">
        <div class="hero-text">
          <span class="pill">100% Fresh &amp; Organic</span>

          <h1 class="va-hero-title">
            Chakula <br /><span class="accent">Mart</span>
          </h1>

          <p class="va-hero-desc">
            Pure avocado goodness in every spoonful. Perfectly seasoned puree for your toast, snacks, or just a spoon.
          </p>

          <div class="hero-cta">
            <a class="btn btn-primary btn-lg" href="#shop">Shop foods</a>
            <a class="btn btn-outline btn-lg" href="#track">Track Order</a>
          </div>
        </div>

        <div class="hero-visual">
          <div class="visual-wrap">
            <div class="visual-circle" aria-hidden="true"></div>

            <div class="avocado">
              <div class="avocado-shape" aria-label="Product preview">
                <div class="label">
                  <div class="very">Very</div>
                  <div class="name">Avocado</div>
                  <div class="bar" aria-hidden="true"></div>
                  <div class="sub">PREMIUM PUREE</div>
                </div>
              </div>
            </div>

          </div>
        </div>

      </div>
    </section>
    """
  end

  # ---------- Shop ----------

  attr :products, :list, required: true
  attr :filter, :string, required: true
  attr :product_qty, :map, required: true
  attr :format_kes, :any, required: true

  def shop(assigns) do
    ~H"""
    <section id="shop" class="store section-pad" aria-label="Shop">
      <div class="container">
        <div class="store-head">
          <div>
            <h2 class="section-title va-store-title">
              Shop <span class="very">Chakula</span> Mart
            </h2>

            <p class="lead muted va-store-lead">
              Chakula Mart
            </p>
          </div>

          <.filters filter={@filter} />
        </div>

        <div class="product-grid">
          <%= for p <- Enum.filter(@products, fn p ->
                @filter == "all" or Enum.member?(p.category, @filter)
              end) do %>
            <.product_card product={p} qty={Map.get(@product_qty, p.id, 1)} format_kes={@format_kes} />
          <% end %>
        </div>
      </div>
    </section>
    """
  end

  attr :filter, :string, required: true
  def filters(assigns) do
    ~H"""
    <div class="filters" aria-label="Filters">
      <.filter_btn filter={@filter} value="all">All</.filter_btn>
      <.filter_btn filter={@filter} value="puree">Puree</.filter_btn>
      <.filter_btn filter={@filter} value="mini">Mini</.filter_btn>
      <.filter_btn filter={@filter} value="bulk">Bulk</.filter_btn>
      <.filter_btn filter={@filter} value="coming_soon">Coming soon</.filter_btn>
    </div>
    """
  end

  attr :filter, :string, required: true
  attr :value, :string, required: true
  slot :inner_block, required: true

  def filter_btn(assigns) do
    active = assigns.filter == assigns.value
    assigns = assign(assigns, :active, active)

    ~H"""
    <button
      type="button"
      class={"tag " <> if(@active, do: "active", else: "")}
      phx-click="set_filter"
      phx-value-filter={@value}
    >
      <%= render_slot(@inner_block) %>
    </button>
    """
  end

  attr :product, :map, required: true
  attr :qty, :integer, required: true
  attr :format_kes, :any, required: true

  def product_card(assigns) do
    ~H"""
    <article class="p-card">
      <div class="p-hero">
        <div>
          <p class="p-title"><%= @product.name %></p>
          <p class="p-sub">
            <%= @product.variant %> • <span class="va-sku"><%= @product.sku %></span>
          </p>
        </div>
        <div aria-hidden="true">🥑</div>
      </div>

      <div class="p-body">
        <div class="p-meta">
          <%= if Enum.member?(@product.category, "bulk") do %>
            <span class="pill-mini">Bulk friendly</span>
          <% end %>

          <%= for t <- Enum.take(@product.tags || [], 2) do %>
            <span class="pill-mini"><%= t %></span>
          <% end %>
        </div>

        <div class="price">
          <%= if @product.coming_soon do %>
            Coming soon
          <% else %>
            <%= @format_kes.(@product.price) %>
          <% end %>
        </div>

        <p class="p-desc"><%= @product.desc %></p>

        <div class="hint">
          <%= if @product.coming_soon do %>
            Not purchasable in demo.
          <% else %>
            Ready to ship.
          <% end %>
        </div>

        <div class="qty-row">
          <.qty_selector product={@product} qty={@qty} />

          <button
            class="btn btn-primary btn-md"
            type="button"
            phx-click="add_to_cart"
            phx-value-id={@product.id}
            disabled={@product.coming_soon}
          >
            <%= if @product.coming_soon, do: "Notify me", else: "Add to Cart" %>
          </button>
        </div>
      </div>
    </article>
    """
  end

  attr :product, :map, required: true
  attr :qty, :integer, required: true
  def qty_selector(assigns) do
    ~H"""
    <div class="qty" aria-label="Quantity selector">
      <button
        type="button"
        class="qminus"
        phx-click="pqty_dec"
        phx-value-id={@product.id}
        disabled={@product.coming_soon}
      >
        −
      </button>

      <input type="number" value={@qty} disabled aria-label="Quantity" />

      <button
        type="button"
        class="qplus"
        phx-click="pqty_inc"
        phx-value-id={@product.id}
        disabled={@product.coming_soon}
      >
        +
      </button>
    </div>
    """
  end

  # ---------- Tracking ----------

  attr :track_order_id, :string, required: true
  attr :tracked_order, :any, required: true

  def tracking(assigns) do
    ~H"""
    <section id="track" class="tracking section-pad" aria-label="Order tracking">
      <div class="container">
        <div class="center">
          <h2 class="section-title">Track Your Order</h2>
          <p class="lead muted va-track-lead">
            Demo tracking reads from ETS. Place a demo order to generate an Order ID.
          </p>
        </div>

        <div class="track-card">
          <div class="grid va-track-grid">
            <div class="field">
              <label for="trackOrderId">Order ID</label>
              <input
                id="trackOrderId"
                type="text"
                value={@track_order_id}
                placeholder="e.g., VA-2026-AB12CD"
                phx-change="track"
                name="order_id"
              />
              <div class="hint">You can also open /track/VA-...</div>
            </div>

            <div class="va-track-actions">
              <button
                class="btn btn-primary btn-md"
                type="button"
                phx-click="track"
                phx-value-order_id={@track_order_id}
              >
                Track
              </button>

              <button class="btn btn-ghost btn-md" type="button" phx-click="track_latest">
                Use most recent order
              </button>
            </div>

            <%= if @tracked_order do %>
              <div class="success">
                Tracking loaded for <strong><%= @tracked_order.order_id %></strong>.
              </div>

              <div id="timeline" class="timeline" aria-label="Tracking timeline">
                <%= for e <- @tracked_order.tracking.events do %>
                  <div class={"t-item " <> if(e.done, do: "done", else: "")}>
                    <div class="t-dot" aria-hidden="true"></div>
                    <div>
                      <p class="t-title"><%= e.title %></p>
                      <p class="t-sub">
                        <%= e.note %> • <span class="va-track-at"><%= e.at || "—" %></span>
                      </p>
                    </div>
                  </div>
                <% end %>
              </div>
            <% end %>

          </div>
        </div>
      </div>
    </section>
    """
  end

  # ---------- Cart overlay + drawer ----------

  attr :cart_open, :boolean, required: true
  def cart_overlay(assigns) do
    ~H"""
    <div
      class={"cart-overlay " <> if(@cart_open, do: "open", else: "")}
      phx-click="close_cart"
      aria-hidden="true"
    >
    </div>
    """
  end

  attr :cart_open, :boolean, required: true
  attr :cart, :map, required: true
  attr :products_by_id, :map, required: true
  attr :totals, :map, required: true
  attr :format_kes, :any, required: true
  attr :min_order_kes, :integer, required: true

  def cart_drawer(assigns) do
    ~H"""
    <aside class={"cart-drawer " <> if(@cart_open, do: "open", else: "")} aria-label="Shopping cart">
      <div class="cart-head">
        <h3>Your Cart</h3>

        <div class="va-cart-head-actions">
          <button class="btn btn-sm btn-ghost" type="button" phx-click="clear_cart">Clear</button>
          <button class="icon-btn" type="button" phx-click="close_cart" aria-label="Close cart">✕</button>
        </div>
      </div>

      <div class="cart-body">
        <%= if map_size(@cart) == 0 do %>
          <p class="muted va-cart-empty">
            Your cart is empty. Add a product to begin.
          </p>
        <% else %>
          <% lines_by_id = Map.new(@totals.lines, fn l -> {l.product.id, l} end) %>

          <%= for {id, qty} <- @cart do %>
            <% p = @products_by_id[id] %>
            <% line = Map.get(lines_by_id, id) %>

            <div class="cart-line">
              <div class="va-cart-line-left">
                <p class="cart-name">
                  <%= p.name %>
                  <span class="va-cart-variant">(<%= p.variant %>)</span>
                </p>

                <p class="cart-sub"><%= @format_kes.(line.unit) %> each</p>

                <p class="cart-sub va-cart-line-total">
                  <strong><%= @format_kes.(line.line) %></strong>
                </p>
              </div>

              <div class="cart-actions">
                <button class="icon-btn" type="button" phx-click="cart_dec" phx-value-id={id} aria-label="Decrease">−</button>

                <div class="va-cart-qty-count"><%= qty %></div>

                <button class="icon-btn" type="button" phx-click="cart_inc" phx-value-id={id} aria-label="Increase">+</button>
                <button class="icon-btn" type="button" phx-click="cart_rm" phx-value-id={id} aria-label="Remove">✕</button>
              </div>
            </div>
          <% end %>
        <% end %>
      </div>

      <div class="cart-foot">
        <div class="min-order">
          Minimum order: <strong><%= @format_kes.(@min_order_kes) %></strong>

          <div class="hint va-min-order-hint">
            <%= if @totals.discounted_subtotal < @min_order_kes do %>
              Add <%= @format_kes.(@min_order_kes - @totals.discounted_subtotal) %> more to reach the minimum order.
            <% else %>
              Minimum order satisfied.
            <% end %>
          </div>
        </div>

        <div class="totals">
          <div class="row">
            <span>Subtotal</span><strong><%= @format_kes.(@totals.subtotal) %></strong>
          </div>
          <div class="row">
            <span>Bulk/Subscription savings</span><strong>- <%= @format_kes.(@totals.savings) %></strong>
          </div>
          <div class="row">
            <span>Delivery estimate</span><strong><%= @format_kes.(@totals.delivery_fee) %></strong>
          </div>
          <div class="row row-emphasis">
            <span>Total</span><strong><%= @format_kes.(@totals.total) %></strong>
          </div>
        </div>

        <button class="btn btn-primary btn-lg va-btn-full" type="button" phx-click="open_checkout">
          Checkout
        </button>
      </div>
    </aside>
    """
  end

  # ---------- Checkout modal ----------

  attr :checkout_open, :boolean, required: true
  attr :checkout_step, :integer, required: true
  attr :checkout, :map, required: true
  attr :totals, :map, required: true
  attr :track_order_id, :string, required: true
  attr :checkout_msg, :any, required: true
  attr :format_kes, :any, required: true

  def checkout_modal(assigns) do
    ~H"""
    <div
      class={"modal " <> if(@checkout_open, do: "open", else: "")}
      role="dialog"
      aria-modal="true"
      aria-label="Checkout"
    >
      <div class="modal-backdrop" phx-click="close_checkout"></div>

      <div class="modal-panel">
        <div class="modal-head">
          <div>
            <h3>Checkout</h3>
            <div class="hint va-modal-head-hint">
              LiveView demo checkout + tracking + delivery note.
            </div>
          </div>

          <div class="va-modal-head-right">
            <div class="stepper" aria-label="Checkout steps">
              <span class={"step " <> if(@checkout_step == 1, do: "active", else: "")}>
                <span class="dot"></span> Details
              </span>
              <span class={"step " <> if(@checkout_step == 2, do: "active", else: "")}>
                <span class="dot"></span> Payment
              </span>
              <span class={"step " <> if(@checkout_step == 3, do: "active", else: "")}>
                <span class="dot"></span> Confirmed
              </span>
            </div>

            <button class="icon-btn" type="button" phx-click="close_checkout" aria-label="Close checkout">✕</button>
          </div>
        </div>

        <div class="modal-body">
          <div class="panel">
            <%= if @checkout_step == 1 do %>
              <h4>Delivery & Order Details</h4>

              <form class="form" phx-change="checkout_change">
                <div class="field">
                  <label>Full name</label>
                  <input name="checkout[full_name]" value={@checkout.full_name} />
                </div>

                <div class="va-form-grid">
                  <div class="field">
                    <label>Phone (M-Pesa)</label>
                    <input name="checkout[phone]" value={@checkout.phone} />
                  </div>
                  <div class="field">
                    <label>Email (optional)</label>
                    <input name="checkout[email]" value={@checkout.email} />
                  </div>
                </div>

                <div class="va-form-grid">
                  <div class="field">
                    <label>County / City</label>
                    <input name="checkout[county]" value={@checkout.county} />
                  </div>
                  <div class="field">
                    <label>Area / Estate</label>
                    <input name="checkout[area]" value={@checkout.area} />
                  </div>
                </div>

                <div class="field">
                  <label>Delivery address</label>
                  <textarea name="checkout[address]"><%= @checkout.address %></textarea>
                </div>

                <div class="field">
                  <label>Delivery instructions (optional)</label>
                  <textarea name="checkout[instructions]"><%= @checkout.instructions %></textarea>
                </div>

                <h4 class="va-mt-6">Order type</h4>

                <div class="radio-row" role="group">
                  <label class="radio">
                    <input
                      type="radio"
                      name="checkout[order_type]"
                      value="one_time"
                      checked={@checkout.order_type == "one_time"}
                    />
                    <div>
                      <strong>One-time</strong>
                      <span>Pay once. Tracked delivery with signed delivery note.</span>
                    </div>
                  </label>

                  <label class="radio">
                    <input
                      type="radio"
                      name="checkout[order_type]"
                      value="recurring"
                      checked={@checkout.order_type == "recurring"}
                    />
                    <div>
                      <strong>Recurring</strong>
                      <span>Weekly, biweekly, or monthly.</span>
                    </div>
                  </label>
                </div>

                <%= if @checkout.order_type == "recurring" do %>
                  <div class="field">
                    <label>Frequency</label>
                    <select name="checkout[frequency]">
                      <option value="weekly" selected={@checkout.frequency == "weekly"}>Weekly</option>
                      <option value="biweekly" selected={@checkout.frequency == "biweekly"}>Biweekly</option>
                      <option value="monthly" selected={@checkout.frequency == "monthly"}>Monthly</option>
                    </select>
                    <div class="hint">Recurring orders receive a small discount (demo).</div>
                  </div>
                <% end %>
              </form>
            <% end %>

            <%= if @checkout_step == 2 do %>
              <h4>Payment</h4>

              <form class="form" phx-change="checkout_change">
                <div class="radio-row" role="group">
                  <label class="radio">
                    <input
                      type="radio"
                      name="checkout[payment_method]"
                      value="mpesa"
                      checked={@checkout.payment_method == "mpesa"}
                    />
                    <div>
                      <strong>M-Pesa STK Push</strong>
                      <span>Demo confirms immediately.</span>
                    </div>
                  </label>

                  <label class="radio">
                    <input
                      type="radio"
                      name="checkout[payment_method]"
                      value="card"
                      checked={@checkout.payment_method == "card"}
                    />
                    <div>
                      <strong>Card</strong>
                      <span>Recommended for true subscriptions.</span>
                    </div>
                  </label>
                </div>
              </form>
            <% end %>

            <%= if @checkout_step == 3 do %>
              <h4>Payment Confirmed</h4>

              <div class="success">
                <%= case @checkout_msg do
                  {:success, msg} -> msg
                  _ -> "Your order is confirmed."
                end %>
              </div>

              <div class="panel va-mt-12">
                <h4 class="va-orderid-title">Order ID</h4>
                <div class="va-order-id"><%= @track_order_id %></div>

                <div class="hint va-confirmed-links">
                  Tracking: <a href={"/track/#{@track_order_id}"}>Open tracking page</a>
                  <br /> Delivery signature:
                  <a href={"/delivery/#{@track_order_id}"}>Open delivery note</a>
                </div>
              </div>
            <% end %>
          </div>

          <div class="panel">
            <h4>Order Summary</h4>

            <div class="totals va-totals-mb">
              <%= for l <- @totals.lines do %>
                <div class="row">
                  <span><%= l.product.name %> (<%= l.product.variant %>) × <%= l.qty %></span>
                  <strong><%= @format_kes.(l.line) %></strong>
                </div>
              <% end %>
            </div>

            <div class="totals">
              <div class="row">
                <span>Subtotal</span><strong><%= @format_kes.(@totals.subtotal) %></strong>
              </div>
              <div class="row">
                <span>Savings</span><strong>- <%= @format_kes.(@totals.savings) %></strong>
              </div>
              <div class="row">
                <span>Delivery</span><strong><%= @format_kes.(@totals.delivery_fee) %></strong>
              </div>
              <div class="row row-emphasis">
                <span>Total</span><strong><%= @format_kes.(@totals.total) %></strong>
              </div>
            </div>
          </div>
        </div>

        <div class="modal-foot">
          <div class="va-modal-foot-left">
            <%= if match?({:error, _}, @checkout_msg) do %>
              <% {:error, msg} = @checkout_msg %>
              <div class="error"><%= msg %></div>
            <% end %>
          </div>

          <div class="va-modal-foot-actions">
            <%= if @checkout_step > 1 do %>
              <button class="btn btn-md btn-ghost" type="button" phx-click="checkout_back">Back</button>
            <% end %>

            <button class="btn btn-md btn-primary" type="button" phx-click="checkout_next">
              <%= if @checkout_step == 1 do %>
                Continue
              <% else %>
                <%= if @checkout_step == 2, do: "Pay & Place Order", else: "Close" %>
              <% end %>
            </button>
          </div>
        </div>
      </div>
    </div>
    """
  end
end
