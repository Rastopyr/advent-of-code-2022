defmodule Monkeys.Monkey do
  def new(monkey) do
    %{
      name: monkey,
      items: [],
      operation: nil,
      test: {nil, nil, nil},
      processed: 0,
    }
  end

  def put_processed(value, monkey), do: Map.put(monkey, :processed, value)
  def put_items(monkey, items), do: Map.put(monkey, :items, items)
  def put_operation(monkey, operation), do: Map.put(monkey, :operation, operation)

  def put_divisible(monkey, divisible), do: Map.put(monkey, :test, {divisible, nil, nil})

  def put_succeed(monkey, succeed_index), do: monkey.test
    |> Tuple.delete_at(1)
    |> Tuple.insert_at(1, succeed_index)
    |> (&Map.put(monkey, :test, &1)).()

  def put_failed(monkey, failed_index), do: monkey.test
    |> Tuple.delete_at(2)
    |> Tuple.insert_at(2, failed_index)
    |> (&Map.put(monkey, :test, &1)).()


  def remove_item(monkey, item), do: monkey.items
    |> Enum.find_index(& &1 == item)
    |> (&List.delete_at(monkey.items, &1)).()
    |> (&put_items(monkey, &1)).()

  def inc_processed(monkey), do: monkey.processed + 1
    |> put_processed(monkey)
end

defmodule Monkeys.Parser do
  alias Monkeys.Monkey

  defp new_operation("old", "+"), do: &(&1 + &1)
  defp new_operation("old", "*"), do: &(&1 * &1)

  defp new_operation(val, "+"), do: &(&1 + val)
  defp new_operation(val, "*"), do: &(&1 * val)

  defp add_monkey(index, state), do: state ++ [Monkey.new(index)]

  defp add_items(items, state), do: List.last(state)
    |> Monkey.put_items(items)
    |> (&List.replace_at(state, -1, &1)).()

  defp add_operation(operation, state), do: List.last(state)
    |> Monkey.put_operation(operation)
    |> (&List.replace_at(state, -1, &1)).()

  defp add_divisible(divisible, state), do: List.last(state)
    |> Monkey.put_divisible(divisible)
    |> (&List.replace_at(state, -1, &1)).()

  defp add_succeed(succeed_index, state), do: List.last(state)
    |> Monkey.put_succeed(succeed_index)
    |> (&List.replace_at(state, -1, &1)).()

  defp add_failed(failed_index, state), do: List.last(state)
    |> Monkey.put_failed(failed_index)
    |> (&List.replace_at(state, -1, &1)).()

  defp parse_line("Monkey " <> <<index::bytes-size(1)>> <> ":", state), do: index |> String.to_integer() |> add_monkey(state)

  defp parse_line("Starting items: " <> items, state), do:
    items
    |> String.split(", ",  trim: true)
    |> Enum.map(&String.trim/1)
    |> Enum.map(&String.to_integer/1)
    |> add_items(state)

  defp parse_line("Operation: new = old " <> <<operation::bytes-size(1)>> <> " old", state), do: new_operation("old", operation)
    |> add_operation(state)

  defp parse_line("Operation: new = old " <> <<operation::bytes-size(1)>> <> " " <> value, state), do: value
    |> String.to_integer()
    |> new_operation(operation)
    |> add_operation(state)

  defp parse_line("Test: divisible by " <> value, state), do: value
    |> String.to_integer()
    |> add_divisible(state)

  defp parse_line("If true: throw to monkey " <> succeed_monkey, state), do: succeed_monkey
    |> String.to_integer()
    |> add_succeed(state)

  defp parse_line("If false: throw to monkey " <> failed_monkey, state), do: failed_monkey
    |> String.to_integer()
    |> add_failed(state)

  defp parse_line(_, state), do: state

  def parse(line, state), do: String.trim(line) |> parse_line(state)
end

defmodule Monkeys do
  alias Monkeys.{
    Monkey,
    Parser
  }

  defp compute_target_monkey({divisor, succeed, failed}, item) do
    case rem(item, divisor) == 0 do
      true -> succeed
      _ -> failed
    end
  end

  defp add_item_to_monkey(item, test, monkeys) do
    with target <- compute_target_monkey(test, item) do
      Enum.at(monkeys, target)
      |> (&Monkey.put_items(&1, &1.items ++ [item])).()
      |> (&List.replace_at(monkeys, target, &1)).()
    end
  end

  defp remove_item_from_monkey(monkeys, monkey, item) do
    monkey
    |> Monkey.remove_item(item)
    |> (&List.replace_at(monkeys, monkey.name, &1)).()
  end

  defp worry_item({monkey, item}, unworry_func) do
    item |> monkey.operation.() |> unworry_func.()
  end

  defp move_item({name, item}, monkeys, unworry_func) do
    monkey = monkeys |> Enum.at(name) |> Monkey.inc_processed()

    worry_item({ monkey, item }, unworry_func)
    |> add_item_to_monkey(monkey.test, monkeys)
    |> remove_item_from_monkey(monkey, item)
  end

  defp monkey_round(name, others, unworry_func) do
    monkey = others |> Enum.at(name)

    monkey.items |> Enum.reduce(others, &move_item({ name, &1 }, &2, unworry_func))
  end

  defp run_round(_, monkeys, unworry_func), do: monkeys
    |> Enum.map(& &1.name)
    |> Enum.reduce(monkeys, &monkey_round(&1, &2, unworry_func))

  def part_one do
    monkeys = File.stream!("data.txt") |> Enum.reduce([], &Parser.parse/2)

    unworry_func = & div(&1, 3)

    1..20
    |> Enum.reduce(monkeys, &run_round(&1, &2, unworry_func))
    |> Enum.map(& &1.processed)
    |> Enum.sort(:desc)
    |> Enum.take(2)
    |> Enum.product()
  end

  def lowest_common_multiple([one, two]) do
    div(one * two, Integer.gcd(one, two))
  end

  def lowest_common_multiple([one | rest]) do
    lowest_common_multiple([one, lowest_common_multiple(rest)])
  end

  def part_two do
    monkeys = File.stream!("data.txt") |> Enum.reduce([], &Parser.parse/2)

    divisor = monkeys |> Enum.map(& &1.test) |> Enum.map(fn {divisor, _, _} -> divisor end) |> lowest_common_multiple()

    unworry_func = & rem(&1, divisor)

    1..10000
    |> Enum.reduce(monkeys, &run_round(&1, &2, unworry_func))
    |> Enum.map(& &1.processed)
    |> Enum.sort(:desc)
    |> Enum.take(2)
    |> Enum.product()
  end
end
