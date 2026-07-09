defmodule GypsyChartsWeb.TuneLive.Index do
  use GypsyChartsWeb, :live_view

  alias GypsyCharts.Catalog

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, total: Catalog.count_tunes(), charts: Catalog.count_charts())}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    q = params["q"] || ""
    {:noreply, assign(socket, query: q, tunes: Catalog.list_tunes(q))}
  end

  @impl true
  def handle_event("search", %{"q" => q}, socket) do
    {:noreply, assign(socket, query: q, tunes: Catalog.list_tunes(q))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto max-w-4xl px-5">
        <header class="flex items-end justify-between border-b border-[color:var(--line)] pb-4 pt-10">
          <div>
            <.link navigate={~p"/"} class="block">
              <h1 class="text-3xl font-semibold tracking-tight text-[color:var(--sage)] hover:opacity-80">
                La&nbsp;Pompe
              </h1>
            </.link>
            <p class="tlabel mt-1">Gypsy jazz chord charts</p>
          </div>
          <div class="text-right">
            <div class="flex gap-3">
              <.link navigate={~p"/explore"} class="tlabel hover:text-[color:var(--sage)]">
                Explore →
              </.link>
              <.link navigate={~p"/voicings"} class="tlabel hover:text-[color:var(--sage)]">
                Voicings →
              </.link>
            </div>
            <div class="tlabel mt-1 leading-relaxed">{@total} tunes · {@charts} arr.</div>
          </div>
        </header>

        <form phx-change="search" class="sticky top-0 z-10 -mx-5 bg-[#f4f0e6]/95 px-5 py-4 backdrop-blur">
          <div class="crop relative sbox">
            <.icon
              name="hero-magnifying-glass"
              class="absolute left-3 top-1/2 size-4 -translate-y-1/2 text-[color:var(--ink-faint)]"
            />
            <input
              type="text"
              name="q"
              value={@query}
              phx-debounce="120"
              autocomplete="off"
              placeholder="Search tune, composer, or alias…"
              class="w-full bg-transparent py-2.5 pl-10 pr-4 text-[color:var(--ink)] placeholder:text-[color:var(--ink-faint)] focus:outline-none"
            />
          </div>
        </form>

        <div :if={@tunes == []} class="tlabel py-16 text-center">
          No tunes match “{@query}”
        </div>

        <ul class="grid grid-cols-1 gap-2.5 pb-16 sm:grid-cols-2">
          <li :for={{tune, i} <- Enum.with_index(@tunes, 1)}>
            <.link
              navigate={~p"/tunes/#{tune.slug}"}
              class="group crop block sbox p-4 transition hover:border-[color:var(--sage)]"
            >
              <div class="flex items-start justify-between gap-3">
                <div class="min-w-0">
                  <span class="tlabel text-[color:var(--ink-faint)]">
                    {String.pad_leading(to_string(i), 2, "0")}
                  </span>
                  <h2 class="truncate text-lg font-semibold text-[color:var(--ink)] group-hover:text-[color:var(--sage)]">
                    {tune.title}
                  </h2>
                  <p class="truncate text-sm text-[color:var(--ink-soft)]">{tune.composer}</p>
                </div>
                <span class="chip chip-key shrink-0">{tune.song_key}</span>
              </div>

              <div class="mt-3 flex flex-wrap items-center gap-1.5 border-t border-dashed border-[color:var(--line)] pt-2.5">
                <span :if={tune.form} class="chip chip-clay">{tune.form}</span>
                <span class="tlabel">
                  {length(tune.charts)} {ngettext("arr.", "arrs.", length(tune.charts))}
                </span>
                <span class="grow"></span>
                <span :for={ch <- channels(tune)} class="chip chip-blue">{ch}</span>
              </div>
            </.link>
          </li>
        </ul>
      </div>
    </Layouts.app>
    """
  end

  defp channels(tune) do
    tune.charts
    |> Enum.map(& &1.channel)
    |> Enum.uniq()
    |> Enum.map(&channel_label/1)
  end

  defp channel_label("guitar_improvisation"), do: "Guitar Improv."
  defp channel_label("clement_reboul"), do: "C. Reboul"
  defp channel_label("tgjc"), do: "TGJC"
  defp channel_label(other), do: other
end
