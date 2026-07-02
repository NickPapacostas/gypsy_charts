defmodule GypsyCharts.ChordTest do
  use ExUnit.Case, async: true

  alias GypsyCharts.Chord

  defp render(token, opts) do
    {:ok, c} = Chord.parse(token)
    Chord.render(c, opts)
  end

  test "parses basic chords" do
    assert {:ok, %Chord{root_name: "A", quality: :min7}} = Chord.parse("Am7")
    assert {:ok, %Chord{root_name: "Bb", quality: :dom7}} = Chord.parse("Bb7")
    assert {:ok, %Chord{root_name: "G", bass_name: "B", quality: :maj}} = Chord.parse("G/B")
    assert :error = Chord.parse("stop")
  end

  test "half-diminished renders per style" do
    assert render("Eø", style: :symbol) == "Eø"
    assert render("Eø", style: :ascii) == "Em7b5"
    assert render("Aø", style: :ascii) == "Am7b5"
  end

  test "diminished and maj7 styles" do
    assert render("Bbdim", style: :symbol) == "Bb°"
    assert render("Bbdim", style: :ascii) == "Bbdim7"
    assert render("Emaj7", style: :symbol) == "EΔ"
    assert render("EmMaj7", style: :ascii) == "EmMaj7"
  end

  test "transpose preserves quality and re-spells root" do
    # Minor Swing Am -> up a 4th to Dm
    assert render("Am", style: :symbol, semitones: 5, key: "Dm") == "Dm"
    assert render("E7", style: :symbol, semitones: 5, key: "Dm") == "A7"
    assert render("Dm", style: :symbol, semitones: 5, key: "Dm") == "Gm"
  end

  test "slash chord transposes bass too" do
    assert render("G/B", style: :ascii, semitones: 2, key: "A") == "A/C#"
  end

  test "roman numerals relative to key" do
    assert render("D", style: :roman, key: "D") == "I"
    assert render("A7", style: :roman, key: "D") == "V7"
    assert render("Bm7", style: :roman, key: "D") == "vi7"
    assert render("Eø", style: :roman, key: "D") == "iiø7"
  end

  test "nashville numbers" do
    assert render("C", style: :nashville, key: "C") == "1"
    assert render("Am7", style: :nashville, key: "C") == "6m7"
    assert render("G7", style: :nashville, key: "C") == "57"
  end

  test "transpose_interval" do
    assert Chord.transpose_interval("Am", "Dm") == 5
    assert Chord.transpose_interval("C", "A") == 9
  end
end
