defmodule GypsyChartsWeb.ChordDiagram do
  @moduledoc """
  Renders a guitar voicing as a small, schematic SVG chord diagram.
  Strings run vertically (low-E left → high-e right); frets run horizontally.

  Note: inside `~H`, `@foo` means `assigns.foo`, so all geometry is precomputed
  into the `:g` assign rather than read from module attributes.
  """
  use Phoenix.Component

  # geometry (SVG user units) — used only in Elixir code below, never in ~H
  # generous left padding leaves room for a 4-char position label (e.g. "10fr")
  @padx 27
  @ss 9
  @top 18
  @fs 13
  @nfret 4

  attr :voicing, :map, required: true, doc: "a %{chord, label, frets} map"
  attr :class, :string, default: ""

  def voicing(assigns) do
    assigns = assign(assigns, :g, geometry(assigns.voicing.frets))

    ~H"""
    <svg viewBox="0 0 75 80" class={@class} xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <line
        :for={y <- @g.ys}
        x1={@g.padx}
        y1={y}
        x2={@g.last_x}
        y2={y}
        stroke="#b9b09a"
        stroke-width="1"
      />
      <line
        :for={x <- @g.xs}
        x1={x}
        y1={@g.top}
        x2={x}
        y2={@g.bottom}
        stroke="#b9b09a"
        stroke-width="1"
      />
      <line
        :if={@g.nut}
        x1={@g.padx - 0.5}
        y1={@g.top}
        x2={@g.last_x + 0.5}
        y2={@g.top}
        stroke="#2b2b26"
        stroke-width="3"
      />
      <text
        :if={!@g.nut}
        x={@g.padx - 4}
        y={@g.top + 10}
        font-size="9"
        font-weight="600"
        text-anchor="end"
        fill="#4a4840"
        font-family="ui-monospace, monospace"
      >
        {@g.base}fr
      </text>
      <circle :for={x <- @g.opens} cx={x} cy="9" r="2.6" fill="none" stroke="#706e61" stroke-width="1" />
      <g :for={x <- @g.mutes} stroke="#a8a493" stroke-width="1">
        <line x1={x - 2.4} y1="6.6" x2={x + 2.4} y2="11.4" />
        <line x1={x + 2.4} y1="6.6" x2={x - 2.4} y2="11.4" />
      </g>
      <circle :for={d <- @g.dots} cx={d.x} cy={d.y} r="3.4" fill="#2b2b26" />
    </svg>
    """
  end

  # --- arpeggio (multiple notes per string, degree labels, root highlighted) ---

  @a_padx 22
  @a_ss 9
  @a_top 16
  @a_fs 15

  attr :position, :map, required: true, doc: "%{base_fret, span, notes:[%{string,fret,degree,root?}]}"
  attr :class, :string, default: ""

  def arpeggio(assigns) do
    base = assigns.position.base_fret
    span = assigns.position.span
    xs = for s <- 0..5, do: @a_padx + s * @a_ss
    ys = for f <- 0..span, do: @a_top + f * @a_fs
    last_x = @a_padx + 5 * @a_ss
    bottom = @a_top + span * @a_fs

    dots =
      for n <- assigns.position.notes do
        %{
          x: Enum.at(xs, n["string"] || n.string),
          y: @a_top + ((n["fret"] || n.fret) - base + 0.5) * @a_fs,
          degree: n["degree"] || n.degree,
          root: n["root?"] || Map.get(n, :root?, false)
        }
      end

    assigns =
      assign(assigns,
        xs: xs, ys: ys, last_x: last_x, bottom: bottom, base: base,
        nut: base == 1, dots: dots, padx: @a_padx, top: @a_top
      )

    ~H"""
    <svg viewBox="0 0 76 96" class={@class} xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <line :for={y <- @ys} x1={@padx} y1={y} x2={@last_x} y2={y} stroke="#b9b09a" stroke-width="1" />
      <line :for={x <- @xs} x1={x} y1={@top} x2={x} y2={@bottom} stroke="#b9b09a" stroke-width="1" />
      <line :if={@nut} x1={@padx - 0.5} y1={@top} x2={@last_x + 0.5} y2={@top} stroke="#2b2b26" stroke-width="3" />
      <text :if={!@nut} x={@padx - 4} y={@top + 11} font-size="9" font-weight="600" text-anchor="end" fill="#4a4840" font-family="ui-monospace, monospace">{@base}fr</text>
      <g :for={d <- @dots}>
        <circle cx={d.x} cy={d.y} r="5.2" fill={if(d.root, do: "#5f7d54", else: "#faf7ef")} stroke={if(d.root, do: "#5f7d54", else: "#8f8a76")} stroke-width="1" />
        <text x={d.x} y={d.y + 2.2} font-size="5.5" text-anchor="middle" fill={if(d.root, do: "#faf7ef", else: "#4a4840")} font-family="ui-monospace, monospace">{d.degree}</text>
      </g>
    </svg>
    """
  end

  defp geometry(frets) do
    xs = for i <- 0..5, do: @padx + i * @ss
    ys = for f <- 0..@nfret, do: @top + f * @fs
    nonzero = Enum.filter(frets, &(&1 > 0))

    {base, nut} =
      case nonzero do
        [] -> {1, true}
        _ -> if Enum.max(nonzero) <= 4, do: {1, true}, else: {Enum.min(nonzero), false}
      end

    dots =
      for {v, i} <- Enum.with_index(frets), v > 0 do
        %{x: Enum.at(xs, i), y: @top + (v - base + 0.5) * @fs}
      end

    %{
      xs: xs,
      ys: ys,
      padx: @padx,
      top: @top,
      last_x: @padx + 5 * @ss,
      bottom: @top + @nfret * @fs,
      base: base,
      nut: nut,
      dots: dots,
      opens: for({v, i} <- Enum.with_index(frets), v == 0, do: Enum.at(xs, i)),
      mutes: for({v, i} <- Enum.with_index(frets), v == -1, do: Enum.at(xs, i))
    }
  end
end
