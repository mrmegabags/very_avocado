defmodule VeryAvocadoWeb.FormatHelpers do
  @moduledoc false

  def format_kes(n) when is_integer(n) and n >= 0 do
    digits =
      n
      |> Integer.to_string()
      |> String.graphemes()
      |> Enum.reverse()
      |> Enum.chunk_every(3)
      |> Enum.map(&Enum.join/1)
      |> Enum.join(",")
      |> String.reverse()

    "KES " <> digits
  end

  def format_kes(n) when is_integer(n) and n < 0 do
    "- " <> format_kes(abs(n))
  end
end
