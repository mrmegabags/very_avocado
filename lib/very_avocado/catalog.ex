defmodule VeryAvocado.Catalog do
  @moduledoc false

  @products [
    %{
      id: "zip_500",
      name: "Large Zipp Bag",
      variant: "500g",
      category: ["puree", "bulk"],
      sku: "VA-ZIP-500",
      price: 650,
      desc: "Best value for families, meal prep, and light catering.",
      bulk_tiers: [%{min: 10, price: 600}, %{min: 50, price: 560}],
      tags: ["Bulk tiers"],
      coming_soon: false
    },
    %{
      id: "bottle_200",
      name: "Standard Sauce Bottle",
      variant: "200g",
      category: ["puree"],
      sku: "VA-BOT-200",
      price: 350,
      desc: "Quick squeeze for toast, wraps, and snacks.",
      bulk_tiers: [%{min: 12, price: 320}, %{min: 48, price: 300}],
      tags: ["Easy squeeze"],
      coming_soon: false
    },
    %{
      id: "bottle_300",
      name: "Standard Sauce Bottle",
      variant: "300g",
      category: ["puree", "bulk"],
      sku: "VA-BOT-300",
      price: 500,
      desc: "More volume for daily avocado lovers.",
      bulk_tiers: [%{min: 10, price: 470}, %{min: 40, price: 440}],
      tags: ["Great for recurring"],
      coming_soon: false
    },
    %{
      id: "jar_210",
      name: "Glass Jar",
      variant: "210g",
      category: ["puree"],
      sku: "VA-JAR-210",
      price: 450,
      desc: "Premium glass presentation; ideal for gifting or hosting.",
      bulk_tiers: [%{min: 8, price: 420}, %{min: 24, price: 395}],
      tags: ["Premium"],
      coming_soon: false
    },
    %{
      id: "shot_45",
      name: "Shot Glass",
      variant: "45g",
      category: ["mini"],
      sku: "VA-SHOT-45",
      price: 120,
      desc: "Single-serve mini portion—great for sampling and events.",
      bulk_tiers: [%{min: 20, price: 110}, %{min: 100, price: 95}],
      tags: ["Sampling"],
      coming_soon: false
    },
    %{
      id: "oil_250",
      name: "Avocado Oil",
      variant: "250ml",
      category: ["coming_soon"],
      sku: "VA-OIL-250",
      price: 0,
      desc: "Coming soon—cold-pressed avocado oil for cooking and skincare.",
      bulk_tiers: [],
      tags: ["Coming soon"],
      coming_soon: true
    },
    %{
      id: "merch_cap",
      name: "Very Avocado Cap",
      variant: "Merch",
      category: ["coming_soon"],
      sku: "VA-MERCH-CAP",
      price: 0,
      desc: "Coming soon—limited merch drops and gifts.",
      bulk_tiers: [],
      tags: ["Coming soon"],
      coming_soon: true
    }
  ]

  def list_products, do: @products

  def get!(id) do
    Enum.find(@products, fn p -> p.id == id end) || raise "Unknown product #{inspect(id)}"
  end
end
