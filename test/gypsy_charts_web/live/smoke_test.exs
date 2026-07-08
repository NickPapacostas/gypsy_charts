defmodule GypsyChartsWeb.SmokeTest do
  use GypsyChartsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "index lists tunes and search filters them", %{conn: conn} do
    {:ok, lv, html} = live(conn, ~p"/")
    assert html =~ "La Pompe"
    assert html =~ "Minor Swing"

    html = render_change(lv, "search", %{"q" => "Nuages"})
    assert html =~ "Nuages"
    refute html =~ "Minor Swing"
  end

  test "tune page renders, transposes via URL, taps a chord", %{conn: conn} do
    {:ok, lv, html} = live(conn, ~p"/tunes/minor-swing?t=5")
    # Am transposed +5 → Dm
    assert html =~ ">Dm<"

    html = render_click(lv, "tap_chord", %{"chord" => "Dm"})
    assert html =~ "Voicings"
    assert html =~ "Arpeggios"
  end

  test "voicings gallery renders diagrams", %{conn: conn} do
    {:ok, _lv, html} = live(conn, ~p"/voicings")
    assert html =~ "<svg"
  end

  test "explorer toggles major (empty-suffix) type and keeps it in the URL", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/explore?root=G&types=6")

    html = render_click(lv, "toggle_type", %{"token" => "maj"})
    # follow the push_patch the click issued
    assert_patch(lv)
    assert html =~ "gypsy default: play the 6"
    # the plain-G card renders (major barre + gypsy sub grips)
    assert html =~ "major barre"
  end

  test "unknown tune slug 404s", %{conn: conn} do
    assert_raise GypsyCharts.Catalog.NotFound, fn ->
      get(conn, ~p"/tunes/definitely-not-a-tune") |> html_response(200)
    end
  end
end
