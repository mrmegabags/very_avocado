defmodule VeryAvocadoWeb.DeliveryComponents do
  use Phoenix.Component

    import VeryAvocadoWeb.FormatHelpers
  # Adjust this import to wherever format_kes/1 is defined in your project.
  # Common patterns: VeryAvocadoWeb.Helpers, VeryAvocadoWeb.StoreHelpers, VeryAvocadoWeb.CoreComponents, etc.
  # If format_kes is already available in templates via your Web module, you can remove this import.
  # import VeryAvocadoWeb.StoreHelpers, only: [format_kes: 1]

  attr :order, :map, required: true
  def order_header(assigns) do
    ~H"""
    <div class="delivery-header">
      <div>
        <div class="delivery-title">Very Avocado — Delivery Note</div>
        <div class="hint">Order ID: <strong><%= @order.order_id %></strong></div>
        <div class="hint">Created: <strong><%= @order.created_at %></strong></div>
      </div>

      <div class="delivery-meta">
        <div class="hint">Total: <strong><%= format_kes(@order.totals.total) %></strong></div>
        <div class="hint">Payment: <strong><%= @order.payment.status %></strong></div>
      </div>
    </div>
    """
  end

  attr :order, :map, required: true
  def deliver_to(assigns) do
    ~H"""
    <div>
      <div class="delivery-section-label">Deliver to</div>
      <div class="hint"><strong><%= @order.customer.name %></strong></div>
      <div class="hint"><%= @order.customer.phone %></div>

      <div class="hint">
        <%= @order.customer.county %><%= if @order.customer.area != "", do: " • #{@order.customer.area}", else: "" %>
      </div>

      <div class="hint"><%= @order.customer.address %></div>

      <%= if @order.customer.instructions != "" do %>
        <div class="hint">Notes: <%= @order.customer.instructions %></div>
      <% end %>
    </div>
    """
  end

  attr :items, :list, required: true
  def items_table(assigns) do
    ~H"""
    <div>
      <div class="delivery-section-label">Items</div>

      <div class="table-scroll">
        <table class="items-table">
          <thead>
            <tr>
              <th class="th-left">Product</th>
              <th class="th-center th-qty">Qty</th>
              <th class="th-right th-total">Total</th>
            </tr>
          </thead>
          <tbody>
            <%= for it <- @items do %>
              <tr>
                <td class="td-left"><%= it.name %> (<%= it.variant %>)</td>
                <td class="td-center"><%= it.qty %></td>
                <td class="td-right"><%= format_kes(it.line_total) %></td>
              </tr>
            <% end %>
          </tbody>
        </table>
      </div>
    </div>
    """
  end

  attr :totals, :map, required: true
  def totals_summary(assigns) do
    ~H"""
    <div class="totals-block">
      <div class="row">
        <span>Subtotal</span><strong><%= format_kes(@totals.discounted_subtotal) %></strong>
      </div>
      <div class="row">
        <span>Delivery</span><strong><%= format_kes(@totals.delivery_fee) %></strong>
      </div>
      <div class="row row-emphasis">
        <span>Total</span><strong><%= format_kes(@totals.total) %></strong>
      </div>
    </div>
    """
  end

  attr :msg, :any, default: nil
  def status_message(assigns) do
    ~H"""
    <%= if @msg do %>
      <div class="status-wrap">
        <%= case @msg do %>
          <% {:error, m} -> %>
            <div class="error"><%= m %></div>
          <% {:success, m} -> %>
            <div class="success"><%= m %></div>
        <% end %>
      </div>
    <% end %>
    """
  end

  def action_bar(assigns) do
    ~H"""
    <div class="delivery-actionbar no-print">
      <div>
        <h2 class="delivery-h2">Delivery Note & Signature</h2>
        <p class="muted delivery-subtitle">
          Use this page at delivery to capture proof of delivery.
        </p>
      </div>

      <div class="delivery-actions">
        <button
          class="btn btn-md btn-ghost"
          type="button"
          phx-click={Phoenix.LiveView.JS.dispatch("va:sig-clear")}
        >
          Clear Signature
        </button>

        <button
          class="btn btn-md btn-primary"
          id="sigSaveBtn"
          type="button"
          phx-click={Phoenix.LiveView.JS.dispatch("va:sig-save")}
        >
          Save & Print
        </button>
      </div>
    </div>
    """
  end
end
