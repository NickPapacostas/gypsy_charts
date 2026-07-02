defmodule GypsyChartsWeb.TuneLive.Show do
  use GypsyChartsWeb, :live_view

  alias GypsyCharts.{Catalog, Chords, Chord}
  alias GypsyCharts.Catalog.Chart

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    tune = Catalog.get_tune_by_slug!(slug)
    chart = List.first(tune.charts)

    {:ok,
     socket
     |> assign(tune: tune, chart: chart, style: :symbol, semitones: 0)
     |> assign(page_title: tune.title)}
  end

  @impl true
  def handle_event("select_chart", %{"id" => id}, socket) do
    chart = Enum.find(socket.assigns.tune.charts, &(to_string(&1.id) == id))
    {:noreply, assign(socket, chart: chart, semitones: 0)}
  end

  def handle_event("set_style", %{"style" => style}, socket) do
    {:noreply, assign(socket, style: String.to_existing_atom(style))}
  end

  def handle_event("transpose", %{"by" => by}, socket) do
    semitones = Integer.mod(socket.assigns.semitones + String.to_integer(by), 12)
    {:noreply, assign(socket, semitones: semitones)}
  end

  def handle_event("transpose_reset", _params, socket),
    do: {:noreply, assign(socket, semitones: 0)}

  @impl true
  def render(assigns) do
    assigns = assign(assigns, opts: render_opts(assigns))

    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto max-w-3xl px-5 pb-24">
        <.link navigate={~p"/"} class="tlabel mt-6 inline-flex items-center gap-1 hover:text-[color:var(--sage)]">
          <.icon name="hero-arrow-left-micro" class="size-3.5" /> Index
        </.link>

        <header class="mt-3 flex items-end justify-between border-b border-[color:var(--line)] pb-4">
          <div class="min-w-0">
            <h1 class="truncate text-3xl font-semibold text-[color:var(--sage)]">{@tune.title}</h1>
            <p class="text-[color:var(--ink-soft)]">{@tune.composer}</p>
          </div>
          <div class="flex shrink-0 items-center gap-1.5">
            <span :if={@tune.form} class="chip chip-clay">{@tune.form}</span>
            <span class="chip chip-key">{display_key(@tune.song_key, @semitones)}</span>
          </div>
        </header>

        <div :if={length(@tune.charts) > 1} class="mt-4 flex flex-wrap items-center gap-2">
          <span class="tlabel">Arr.</span>
          <button
            :for={c <- @tune.charts}
            phx-click="select_chart"
            phx-value-id={c.id}
            class={[
              "chip transition",
              c.id == @chart.id && "chip-key !border-[color:var(--sage)]",
              c.id != @chart.id && "hover:border-[color:var(--sage-soft)]"
            ]}
          >
            {chart_label(c)}
          </button>
        </div>

        <div class="mt-4 flex flex-wrap items-center gap-x-6 gap-y-3">
          <div class="flex items-center gap-2">
            <span class="tlabel">Notation</span>
            <div class="crop sbox inline-flex overflow-hidden p-0.5">
              <button
                :for={{style, label} <- style_options()}
                phx-click="set_style"
                phx-value-style={style}
                class={[
                  "px-2.5 py-1 text-sm transition",
                  @style == style && "bg-[color:var(--sage)] font-medium text-[color:var(--paper)]",
                  @style != style && "text-[color:var(--ink-soft)] hover:text-[color:var(--ink)]"
                ]}
              >
                {label}
              </button>
            </div>
          </div>

          <div class="flex items-center gap-2">
            <span class="tlabel">Key</span>
            <div class="sbox inline-flex items-center">
              <button phx-click="transpose" phx-value-by="-1"
                class="px-2.5 py-1 text-[color:var(--ink-soft)] hover:text-[color:var(--sage)]">−</button>
              <button phx-click="transpose_reset" title="Reset to original"
                class="min-w-12 border-x border-[color:var(--line)] px-2 py-1 text-center text-sm font-medium text-[color:var(--sage)]">
                {display_key(@tune.song_key, @semitones)}
              </button>
              <button phx-click="transpose" phx-value-by="1"
                class="px-2.5 py-1 text-[color:var(--ink-soft)] hover:text-[color:var(--sage)]">+</button>
            </div>
            <span :if={@semitones != 0} class="tlabel">orig. {@tune.song_key}</span>
          </div>
        </div>

        <section :for={section <- @chart.sections} class="mt-5">
          <div :if={section["label"]} class="tlabel mb-1 text-[color:var(--sage)]">
            Section {section["label"]}
          </div>
          <div class="grid-wrap overflow-hidden">
            <div :for={row <- section["rows"]} class="grid" style={grid_cols(length(row))}>
              <div
                :for={bar <- row}
                class="grid-cell flex min-h-14 flex-wrap items-center justify-center gap-x-2 px-1 py-2"
              >
                <.cell :for={cell <- Chords.render_bar(bar, @opts)} cell={cell} />
              </div>
            </div>
          </div>
        </section>

        <a
          href={Chart.youtube_url(@chart)}
          target="_blank"
          rel="noopener"
          class="crop mt-8 flex items-center justify-between gap-3 sbox px-4 py-3 transition hover:border-[color:var(--sage)]"
        >
          <div>
            <div class="tlabel">Backing track</div>
            <div class="text-[color:var(--ink)]">
              Play along at {chart_label(@chart)}
            </div>
          </div>
          <span class="inline-flex items-center gap-1.5 text-[color:var(--sage)]">
            YouTube <.icon name="hero-arrow-top-right-on-square-micro" class="size-4" />
          </span>
        </a>

        <p class="tlabel mt-3 !tracking-normal !normal-case">
          Source: {channel_label(@chart.channel)} · CC BY-NC-ND · chords transcribed, not redistributed
        </p>
      </div>
    </Layouts.app>
    """
  end

  # --- cell component ---

  attr :cell, :map, required: true

  defp cell(%{cell: %{kind: :repeat}} = assigns) do
    ~H"""
    <span class="text-lg text-[color:var(--ink-faint)]">%</span>
    """
  end

  defp cell(%{cell: %{kind: :annotation}} = assigns) do
    ~H"""
    <span class="text-xs italic text-[color:var(--ink-soft)]">{@cell.text}</span>
    """
  end

  defp cell(%{cell: %{kind: :chord}} = assigns) do
    ~H"""
    <span class="text-lg font-medium leading-none text-[color:var(--ink)]">{@cell.display}</span>
    """
  end

  # --- helpers ---

  defp render_opts(assigns),
    do: [style: assigns.style, semitones: assigns.semitones, key: assigns.tune.song_key]

  defp style_options,
    do: [{:symbol, "Symbols"}, {:ascii, "ASCII"}, {:roman, "Roman"}, {:nashville, "Nashville"}]

  defp grid_cols(n), do: "grid-template-columns: repeat(#{n}, minmax(0, 1fr))"

  defp chart_label(chart) do
    [chart.bpm && "#{chart.bpm} bpm", chart.style_note, channel_label(chart.channel)]
    |> Enum.filter(& &1)
    |> Enum.join(" · ")
  end

  defp display_key(nil, _semitones), do: "?"

  defp display_key(key, semitones) do
    minor = String.ends_with?(key, "m")
    root_pc = Chord.key_pc(key)
    new_pc = Integer.mod(root_pc + semitones, 12)
    table = ~w(C C# D D# E F F# G G# A A# B)
    flats = ~w(C Db D Eb E F Gb G Ab A Bb B)
    names = if String.contains?(key, "b"), do: flats, else: table
    Enum.at(names, new_pc) <> if(minor, do: "m", else: "")
  end

  defp channel_label("guitar_improvisation"), do: "Guitar Improvisation"
  defp channel_label("clement_reboul"), do: "Clément Reboul"
  defp channel_label(other), do: other
end
