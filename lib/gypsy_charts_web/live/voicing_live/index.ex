defmodule GypsyChartsWeb.VoicingLive.Index do
  use GypsyChartsWeb, :live_view

  alias GypsyCharts.{Catalog, Voicings}
  alias GypsyChartsWeb.ChordDiagram

  @impl true
  def mount(_params, _session, socket) do
    entries =
      Catalog.distinct_chords()
      |> Enum.map(fn name -> %{chord: name, voicings: Voicings.for_chord(name)} end)
      |> Enum.reject(&(&1.voicings == []))

    {:ok,
     socket
     |> assign(query: "", all: entries, entries: entries, page_title: "Voicings")}
  end

  @impl true
  def handle_event("filter", %{"q" => q}, socket) do
    q = q |> String.trim() |> String.downcase()

    entries =
      if q == "",
        do: socket.assigns.all,
        else: Enum.filter(socket.assigns.all, &String.contains?(String.downcase(&1.chord), q))

    {:noreply, assign(socket, query: q, entries: entries)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto max-w-4xl px-5 pb-20">
        <header class="flex items-end justify-between border-b border-[color:var(--line)] pb-4 pt-10">
          <div>
            <.link navigate={~p"/"} class="tlabel hover:text-[color:var(--sage)]">← Index</.link>
            <h1 class="mt-1 text-3xl font-semibold tracking-tight text-[color:var(--sage)]">Voicings</h1>
          </div>
          <div class="text-right">
            <.link navigate={~p"/explore"} class="tlabel hover:text-[color:var(--sage)]">
              Explore →
            </.link>
            <div class="tlabel mt-1 leading-relaxed">{length(@all)} chords</div>
          </div>
        </header>

        <form phx-change="filter" class="sticky top-0 z-10 -mx-5 bg-[#f4f0e6]/95 px-5 py-4 backdrop-blur">
          <div class="crop relative sbox">
            <.icon
              name="hero-magnifying-glass"
              class="absolute left-3 top-1/2 size-4 -translate-y-1/2 text-[color:var(--ink-faint)]"
            />
            <input
              type="text"
              name="q"
              value={@query}
              phx-debounce="80"
              autocomplete="off"
              placeholder="Filter — e.g. E7, m6, dim, A…"
              class="w-full bg-transparent py-2.5 pl-10 pr-4 text-[color:var(--ink)] placeholder:text-[color:var(--ink-faint)] focus:outline-none"
            />
          </div>
        </form>

        <p class="tlabel mb-4 !normal-case !tracking-normal text-[color:var(--ink-faint)]">
          The actual chords in the {length(@all)} catalogued shapes, as movable 6th-string gypsy grips
          (top/5th strings muted for la pompe). Verify, then we wire tap-a-chord into the charts.
        </p>

        <div :if={@entries == []} class="tlabel py-16 text-center">No chords match “{@query}”</div>

        <ul class="grid grid-cols-2 gap-2.5 sm:grid-cols-3 md:grid-cols-4">
          <li :for={e <- @entries} class="crop sbox flex flex-col items-center px-2 py-3">
            <div class="text-base font-semibold text-[color:var(--ink)]">{e.chord}</div>
            <div class="flex flex-wrap items-start justify-center gap-1">
              <div :for={v <- e.voicings} class="flex flex-col items-center">
                <ChordDiagram.voicing voicing={v} class="mt-1 h-20 w-16 text-[color:var(--ink)]" />
                <div class="tlabel mt-0.5 !text-[0.6rem]">{v.label}</div>
              </div>
            </div>
          </li>
        </ul>
      </div>
    </Layouts.app>
    """
  end
end
