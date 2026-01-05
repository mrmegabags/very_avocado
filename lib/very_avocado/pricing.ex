defmodule VeryAvocado.Pricing do
  @moduledoc false

  @subscription_discount_rate 0.05
  @min_order_kes 500

  def min_order_kes, do: @min_order_kes

  def estimate_delivery_fee(discounted_subtotal, county) do
    c = (county || "") |> String.downcase()
    is_nairobi = String.contains?(c, "nairobi")
    free_threshold = 3000
    cond do
      discounted_subtotal >= free_threshold -> 0
      is_nairobi -> 250
      true -> 400
    end
  end

  def compute_line_price(product, qty) do
    base_unit = product.price

    unit =
      product.bulk_tiers
      |> Enum.filter(fn t -> qty >= t.min end)
      |> Enum.sort_by(& &1.min, :desc)
      |> case do
        [best | _] -> best.price
        _ -> base_unit
      end

    %{unit: unit, line: unit * qty, base_unit: base_unit}
  end

  def totals(cart_items_map, products_by_id, opts \\ %{}) do
    recurring = Map.get(opts, :recurring, false)
    county = Map.get(opts, :county, "Nairobi")

    {lines, subtotal, bulk_savings} =
      cart_items_map
      |> Enum.reduce({[], 0, 0}, fn {id, qty}, {acc_lines, acc_sub, acc_bulk_sav} ->
        p = Map.fetch!(products_by_id, id)
        priced = compute_line_price(p, qty)

        line_base = priced.base_unit * qty
        line_bulk_savings = max(0, line_base - priced.line)

        line = %{
          product: p,
          qty: qty,
          unit: priced.unit,
          line: priced.line,
          bulk_savings: line_bulk_savings
        }

        {[line | acc_lines], acc_sub + priced.line, acc_bulk_sav + line_bulk_savings}
      end)

    lines = Enum.reverse(lines)

    sub_savings =
      if recurring do
        round(subtotal * @subscription_discount_rate)
      else
        0
      end

    savings = bulk_savings + sub_savings
    discounted_subtotal = max(0, subtotal - sub_savings)
    delivery_fee = estimate_delivery_fee(discounted_subtotal, county)
    total = discounted_subtotal + delivery_fee

    %{
      lines: lines,
      subtotal: subtotal,
      bulk_savings: bulk_savings,
      sub_savings: sub_savings,
      savings: savings,
      discounted_subtotal: discounted_subtotal,
      delivery_fee: delivery_fee,
      total: total
    }
  end
end
