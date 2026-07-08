defmodule GypsyChartsWeb.VoicingLive.Explore do
  use GypsyChartsWeb, :live_view

  alias GypsyCharts.{Voicings, Chord}
  alias GypsyChartsWeb.ChordDiagram

  @roots ~w(C Db D Eb E F Gb G Ab A Bb B)
  @flats {"C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"}

  # {button label, url token, chord-name suffix} — the token is never empty so
  # it survives the CSV round-trip in the URL ("major" has an empty suffix)
  @types [
    {"major", "maj", ""},
    {"6", "6", "6"},
    {"maj7", "maj7", "maj7"},
    {"7", "7", "7"},
    {"9", "9", "9"},
    {"13", "13", "13"},
    {"7b9", "7b9", "7b9"},
    {"7#5", "7#5", "7#5"},
    {"7b5", "7b5", "7b5"},
    {"7sus4", "7sus4", "7sus4"},
    {"minor", "m", "m"},
    {"m6", "m6", "m6"},
    {"m7", "m7", "m7"},
    {"m9", "m9", "m9"},
    {"m(maj7)", "mMaj7", "mMaj7"},
    {"m7b5", "m7b5", "m7b5"},
    {"dim7", "dim", "dim"},
    {"aug", "aug", "aug"}
  ]

  @default_types ~w(6 m6 7 m7b5 dim)

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, roots: @roots, all_types: @types, page_title: "Explore voicings")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    root = if params["root"] in @roots, do: params["root"], else: "C"

    valid = MapSet.new(Enum.map(@types, fn {_label, token, _suffix} -> token end))

    selected =
      case params["types"] do
        nil -> @default_types
        csv -> csv |> String.split(",", trim: true) |> Enum.filter(&MapSet.member?(valid, &1))
      end

    {:noreply, assign(socket, root: root, selected: selected, cards: cards(root, selected))}
  end

  @impl true
  def handle_event("set_root", %{"root" => root}, socket),
    do: {:noreply, patch(socket, root, socket.assigns.selected)}

  def handle_event("toggle_type", %{"token" => token}, socket) do
    selected = socket.assigns.selected

    selected =
      if token in selected,
        do: List.delete(selected, token),
        else: selected ++ [token]

    {:noreply, patch(socket, socket.assigns.root, selected)}
  end

  defp patch(socket, root, selected) do
    push_patch(socket, to: ~p"/explore?#{[root: root, types: Enum.join(selected, ",")]}")
  end

  defp cards(root, selected) do
    ordered = Enum.filter(@types, fn {_label, token, _suffix} -> token in selected end)

    for {label, token, suffix} <- ordered do
      name = root <> suffix
      %{label: label, name: name, voicings: Voicings.for_chord(name), hint: hint(root, token)}
    end
  end

  # ── the equivalence web: same grip, different names ──
  defp hint(root, token) do
    r = Chord.key_pc(root)

    case token do
      "maj" -> "gypsy default: play the 6"
      "m" -> "gypsy default: play the m6"
      "6" -> "same notes as #{n(r + 9)}m7"
      "m7" -> "same notes as #{n(r + 3)}6"
      "m6" -> "= #{n(r + 9)}m7b5 · = #{n(r + 5)}9 rootless"
      "m7b5" -> "= #{n(r + 3)}m6 · = #{n(r + 8)}9 rootless"
      "9" -> "rootless = #{n(r + 4)}m7b5"
      "7b9" -> "played as #{n(r + 4)}dim7"
      "dim" -> "same shape repeats every 3 frets"
      _ -> nil
    end
  end

  defp n(pc), do: elem(@flats, Integer.mod(pc, 12))

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="mx-auto max-w-4xl px-5 pb-24">
        <header class="flex items-end justify-between border-b border-[color:var(--line)] pb-4 pt-10">
          <div>
            <.link navigate={~p"/"} class="tlabel hover:text-[color:var(--sage)]">← Index</.link>
            <h1 class="mt-1 text-3xl font-semibold tracking-tight text-[color:var(--sage)]">
              Voicing Explorer
            </h1>
          </div>
          <.link navigate={~p"/voicings"} class="tlabel hover:text-[color:var(--sage)]">
            Catalog voicings →
          </.link>
        </header>

        <div class="mt-5">
          <div class="tlabel mb-1.5">Root</div>
          <div class="flex flex-wrap gap-1">
            <button
              :for={r <- @roots}
              phx-click="set_root"
              phx-value-root={r}
              class={[
                "chip !px-2.5 !py-1 !text-sm transition",
                r == @root && "chip-key !border-[color:var(--sage)] font-semibold",
                r != @root && "hover:border-[color:var(--sage-soft)]"
              ]}
            >
              {r}
            </button>
          </div>
        </div>

        <div class="mt-4">
          <div class="tlabel mb-1.5">Chord types</div>
          <div class="flex flex-wrap gap-1">
            <button
              :for={{label, token, _suffix} <- @all_types}
              phx-click="toggle_type"
              phx-value-token={token}
              class={[
                "chip !px-2.5 !py-1 transition",
                token in @selected && "chip-blue !border-[#7da8b3] font-semibold",
                token not in @selected && "opacity-60 hover:opacity-100"
              ]}
            >
              {label}
            </button>
          </div>
        </div>

        <div :if={@cards == []} class="tlabel py-16 text-center">
          Toggle a chord type above
        </div>

        <section :for={card <- @cards} class="crop sbox mt-4 p-4">
          <div class="flex flex-wrap items-baseline gap-x-3">
            <h2 class="font-serif text-2xl font-semibold text-[color:var(--ink)]">{card.name}</h2>
            <span :if={card.hint} class="tlabel !normal-case !tracking-normal text-[color:var(--sage)]">
              {card.hint}
            </span>
          </div>
          <div :if={card.voicings == []} class="tlabel mt-2">no grip yet</div>
          <ul class="mt-2 flex flex-wrap gap-x-5 gap-y-3">
            <li :for={v <- card.voicings} class="flex flex-col items-center">
              <ChordDiagram.voicing voicing={v} class="h-24 w-20" />
              <span class="tlabel mt-0.5 !text-[0.6rem]">{v.label}</span>
            </li>
          </ul>
        </section>
      </div>
    </Layouts.app>
    """
  end
end
