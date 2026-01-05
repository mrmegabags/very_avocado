defmodule VeryAvocadoWeb.PageController do
  use VeryAvocadoWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
