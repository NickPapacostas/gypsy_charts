defmodule GypsyChartsWeb.PageController do
  use GypsyChartsWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
