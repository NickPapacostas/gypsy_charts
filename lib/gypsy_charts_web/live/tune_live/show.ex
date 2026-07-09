defmodule GypsyChartsWeb.TuneLive.Show do
  use GypsyChartsWeb, :live_view

  alias GypsyCharts.{Catalog, Chords, Chord, Voicings, Arpeggios}
  alias GypsyCharts.Catalog.Chart
  alias GypsyChartsWeb.ChordDiagram

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    tune = Catalog.get_tune_by_slug!(slug)

    {:ok,
     socket
     |> assign(tune: tune, slug: slug, chart: List.first(tune.charts))
     |> assign(style: :symbol, semitones: 0, active_chord: nil, panel: :voicings)
     |> assign(page_title: tune.title)}
  end

  # transpose + notation live in the URL so they survive a refresh / are shareable
  @impl true
  def handle_params(params, _uri, socket) do
    style =
      case params["style"] do
        s when s in ~w(symbol ascii roman nashville) -> String.to_existing_atom(s)
        _ -> :symbol
      end

    semitones =
      case Integer.parse(params["t"] || "") do
        {n, _} -> Integer.mod(n, 12)
        _ -> 0
      end

    {:noreply, assign(socket, style: style, semitones: semitones)}
  end

  @impl true
  def handle_event("transpose", %{"by" => by}, socket) do
    st = Integer.mod(socket.assigns.semitones + String.to_integer(by), 12)
    {:noreply, patch(socket, socket.assigns.style, st)}
  end

  def handle_event("transpose_reset", _params, socket),
    do: {:noreply, patch(socket, socket.assigns.style, 0)}

  def handle_event("set_style", %{"style" => s}, socket),
    do: {:noreply, patch(socket, String.to_existing_atom(s), socket.assigns.semitones)}

  def handle_event("select_chart", %{"id" => id}, socket) do
    chart = Enum.find(socket.assigns.tune.charts, &(to_string(&1.id) == id))
    {:noreply, socket |> assign(chart: chart) |> patch(socket.assigns.style, 0)}
  end

  def handle_event("tap_chord", %{"chord" => chord}, socket),
    do: {:noreply, assign(socket, active_chord: chord, panel: :voicings)}

  def handle_event("show_panel", %{"panel" => p}, socket),
    do: {:noreply, assign(socket, panel: String.to_existing_atom(p))}

  def handle_event("close_panel", _params, socket),
    do: {:noreply, assign(socket, active_chord: nil)}

  defp patch(socket, style, semitones),
    do: push_patch(socket, to: patch_path(socket.assigns.slug, style, semitones))

  defp patch_path(slug, style, semitones) do
    params =
      []
      |> then(&if(semitones != 0, do: [{"t", semitones} | &1], else: &1))
      |> then(&if(style != :symbol, do: [{"style", style} | &1], else: &1))

    if params == [], do: ~p"/tunes/#{slug}", else: ~p"/tunes/#{slug}?#{params}"
  end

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
            <p class="text-[color:var(--ink-soft)]">
              <%= for {name, i} <- Enum.with_index(composers(@tune.composer)) do %><span :if={i > 0} class="text-[color:var(--ink-faint)]"> / </span><.link
                  navigate={~p"/?q=#{name}"}
                  class="underline decoration-dotted decoration-[color:var(--ink-faint)] underline-offset-2 hover:text-[color:var(--sage)] hover:decoration-[color:var(--sage)]"
                >{name}</.link><% end %>
            </p>
          </div>
          <div class="flex shrink-0 items-center gap-1.5">
            <span :if={@tune.form} class="chip chip-clay !text-sm !px-2.5 !py-1 !tracking-wide">
              {@tune.form}
            </span>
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

        <p class="tlabel mt-3 !normal-case !tracking-normal text-[color:var(--ink-faint)]">
          Tap any chord for voicings &amp; arpeggios
        </p>

        <section :for={section <- @chart.sections} class="mt-4">
          <div :if={section["label"]} class="tlabel mb-1 text-[color:var(--sage)]">
            Section {section["label"]}
          </div>
          <div class="grid-wrap overflow-hidden">
            <div :for={row <- section["rows"]} class="grid" style={grid_cols(section_cols(section))}>
              <.bar_cell :for={bar <- row} bar={bar} opts={@opts} />
            </div>
          </div>
        </section>

        <a
          :if={@chart.youtube_id}
          href={Chart.youtube_url(@chart)}
          target="_blank"
          rel="noopener"
          class="crop mt-8 flex items-center justify-between gap-3 sbox px-4 py-3 transition hover:border-[color:var(--sage)]"
        >
          <div>
            <div class="tlabel">Backing track</div>
            <div class="text-[color:var(--ink)]">Play along at {chart_label(@chart)}</div>
          </div>
          <span class="inline-flex items-center gap-1.5 text-[color:var(--sage)]">
            YouTube <.icon name="hero-arrow-top-right-on-square-micro" class="size-4" />
          </span>
        </a>

        <p class="tlabel mt-3 !tracking-normal !normal-case">
          {source_line(@chart)}
        </p>
      </div>

      <.chord_panel :if={@active_chord} chord={@active_chord} panel={@panel} />
    </Layouts.app>
    """
  end

  # --- chord voicings / arpeggios bottom sheet ---

  attr :chord, :string, required: true
  attr :panel, :atom, required: true

  defp chord_panel(assigns) do
    assigns =
      assign(assigns,
        voicings: Voicings.for_chord(assigns.chord),
        arps: Arpeggios.for_chord(assigns.chord)
      )

    ~H"""
    <div class="fixed inset-0 z-30 xl:pointer-events-none">
      <div class="absolute inset-0 bg-black/10 xl:hidden" phx-click="close_panel"></div>
      <div class="crop absolute left-0 right-0 bottom-0 mx-auto max-w-3xl rounded-t-xl border border-[color:var(--line)] bg-[color:var(--paper-panel)] p-4 shadow-2xl xl:pointer-events-auto xl:left-[min(calc(50%+25.5rem),calc(100vw-23.5rem))] xl:right-auto xl:bottom-auto xl:top-24 xl:mx-0 xl:w-[22rem] xl:max-w-none xl:rounded-sm xl:shadow-lg">
        <div class="mb-3 flex items-center justify-between">
          <div class="flex items-center gap-3">
            <span class="font-serif text-2xl font-semibold text-[color:var(--ink)]">{@chord}</span>
            <div class="sbox inline-flex overflow-hidden p-0.5 text-sm">
              <button
                :for={{p, label} <- [{:voicings, "Voicings"}, {:arpeggios, "Arpeggios"}]}
                phx-click="show_panel"
                phx-value-panel={p}
                class={[
                  "rounded px-2.5 py-1 transition",
                  @panel == p && "bg-[color:var(--sage)] font-medium text-[color:var(--paper)]",
                  @panel != p && "text-[color:var(--ink-soft)] hover:text-[color:var(--ink)]"
                ]}
              >
                {label}
              </button>
            </div>
          </div>
          <button phx-click="close_panel" class="text-[color:var(--ink-soft)] hover:text-[color:var(--ink)]">
            <.icon name="hero-x-mark" class="size-5" />
          </button>
        </div>

        <div class="max-h-[42vh] overflow-y-auto xl:max-h-[70vh]">
          <div :if={@panel == :voicings}>
            <div :if={@voicings == []} class="tlabel py-8 text-center">No voicing for {@chord} yet</div>
            <ul class="flex flex-wrap gap-4">
              <li :for={v <- @voicings} class="flex flex-col items-center">
                <ChordDiagram.voicing voicing={v} class="h-24 w-20" />
                <span class="tlabel mt-1 !text-[0.6rem]">{v.label}</span>
              </li>
            </ul>
          </div>
          <div :if={@panel == :arpeggios}>
            <div :if={@arps == []} class="tlabel py-8 text-center">No arpeggio for {@chord} yet</div>
            <ul class="flex flex-wrap gap-5">
              <li :for={a <- @arps} class="flex flex-col items-center">
                <ChordDiagram.arpeggio position={a} class="h-28 w-24" />
                <span class="tlabel mt-1 !text-[0.6rem]">{a.label}</span>
              </li>
            </ul>
            <p class="tlabel mt-2 !normal-case !tracking-normal text-[color:var(--ink-faint)]">
              Chord tones in position · root filled · degrees labelled
            </p>
          </div>
        </div>
      </div>
    </div>
    """
  end

  # --- chord grid cells ---

  # A bar with exactly one chord makes the WHOLE cell the tap target; bars
  # with several chords give each chord its own generous boxed target.
  attr :bar, :string, required: true
  attr :opts, :list, required: true

  defp bar_cell(assigns) do
    cells = Chords.render_bar(assigns.bar, assigns.opts)
    chords = Enum.filter(cells, &(&1.kind == :chord))
    solo = match?([_], chords)

    assigns = assign(assigns, cells: cells, solo: solo, solo_chord: List.first(chords))

    ~H"""
    <div
      class={[
        "grid-cell flex min-h-14 flex-wrap items-center justify-center gap-x-1 px-1 py-2",
        @solo && "cursor-pointer transition hover:bg-[color:var(--chip-green)]/40"
      ]}
      phx-click={@solo && "tap_chord"}
      phx-value-chord={@solo && @solo_chord.canonical}
    >
      <.cell :for={cell <- @cells} cell={cell} solo={@solo} />
    </div>
    """
  end

  attr :cell, :map, required: true
  attr :solo, :boolean, default: false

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

  defp cell(%{cell: %{kind: :chord}, solo: true} = assigns) do
    ~H"""
    <span class="text-lg font-medium leading-none text-[color:var(--ink)]">{@cell.display}</span>
    """
  end

  defp cell(%{cell: %{kind: :chord}} = assigns) do
    ~H"""
    <button
      phx-click="tap_chord"
      phx-value-chord={@cell.canonical}
      class="rounded border border-transparent px-1.5 py-1.5 text-lg font-medium leading-none text-[color:var(--ink)] transition hover:border-[color:var(--line)] hover:bg-[color:var(--chip-green)]/40"
    >
      {@cell.display}
    </button>
    """
  end

  # --- helpers ---

  defp render_opts(assigns),
    do: [style: assigns.style, semitones: assigns.semitones, key: assigns.tune.song_key]

  defp style_options,
    do: [{:symbol, "Symbols"}, {:ascii, "ASCII"}, {:roman, "Roman"}, {:nashville, "Nashville"}]

  defp composers(nil), do: []
  defp composers(composer), do: String.split(composer, ~r"\s*/\s*", trim: true)

  defp grid_cols(n), do: "grid-template-columns: repeat(#{n}, minmax(0, 1fr))"

  # rows render against the section's widest row, so a short trailing row
  # (e.g. Brazil's 9th bar) keeps normal bar width instead of stretching
  defp section_cols(section) do
    section["rows"] |> Enum.map(&length/1) |> Enum.max(fn -> 1 end)
  end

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
  defp channel_label("tgjc"), do: "TGJC"
  defp channel_label(other), do: other

  defp source_line(%{channel: "tgjc"}),
    do:
      "Source: The Transcribed Gypsy Jazz Chordbook (Martin Gioani & community) · " <>
        "transcribed from Django recordings · chords transcribed, not redistributed"

  defp source_line(chart),
    do:
      "Source: #{channel_label(chart.channel)} · CC BY-NC-ND · chords transcribed, not redistributed"
end
