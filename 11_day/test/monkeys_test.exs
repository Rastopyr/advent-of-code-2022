defmodule MonkeysTest do
  use ExUnit.Case
  doctest Monkeys

  test "greets the world" do
    assert Monkeys.hello() == :world
  end
end
