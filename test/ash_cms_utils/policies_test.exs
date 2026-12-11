defmodule AshCmsUtils.PoliciesTest do
  use ExUnit.Case, async: true

  alias Ash.Policy.Check
  alias AshCmsUtils.Policies

  defp policy(condition), do: %Ash.Policy.Policy{condition: condition, policies: []}
  defp action(type, name), do: %{type: type, name: name}

  test "action_type, action and always/never decide from the action" do
    read = {Check.ActionType, type: [:read]}
    assert Policies.applies(policy([read]), action(:read, :list)) == :yes
    assert Policies.applies(policy([read]), action(:create, :new)) == :no

    assert Policies.applies(policy([{Check.Action, action: [:new]}]), action(:create, :new)) ==
             :yes

    assert Policies.applies(policy([{Check.Static, result: true}]), action(:create, :new)) == :yes
    assert Policies.applies(policy([{Check.Static, result: false}]), action(:create, :new)) == :no
    assert Policies.applies(policy(nil), action(:create, :new)) == :yes
  end

  test "any other check can apply; a false one in the same condition rules it out" do
    actor = {Check.ActorPresent, []}
    assert Policies.applies(policy([actor]), action(:read, :list)) == :maybe

    assert Policies.applies(
             policy([actor, {Check.ActionType, type: [:read]}]),
             action(:create, :new)
           ) ==
             :no
  end
end
