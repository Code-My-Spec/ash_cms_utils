defmodule AshCmsUtils.Policies do
  @moduledoc """
  Which of a resource's policies can apply to an action, read from the policy
  conditions alone, without an actor or a request.

  A condition is a list of checks, all of which must hold. Three built-in
  checks are decided from the action: `action_type/1`, `action/1` and
  `always()`/`never()`. Any other check depends on the request, so a policy
  conditioned on it is `:maybe`: it can apply.
  """

  alias Ash.Policy.Check

  @type applies :: :yes | :maybe | :no

  @doc "The resource's policies, its domain's first, as Ash runs them."
  @spec policies(module()) :: [Ash.Policy.Policy.t()]
  def policies(resource) do
    Ash.Policy.Info.policies(Ash.Resource.Info.domain(resource), resource)
  end

  @doc "Whether the resource is authorized by Ash's policy authorizer."
  @spec authorized?(module()) :: boolean()
  def authorized?(resource) do
    Ash.Policy.Authorizer in Ash.Resource.Info.authorizers(resource)
  end

  @doc "Whether `policy` applies to `action`: `:yes`, `:maybe` or `:no`."
  @spec applies(Ash.Policy.Policy.t(), struct()) :: applies()
  def applies(%{condition: condition}, action) do
    condition
    |> List.wrap()
    |> Enum.map(&ref(&1, action))
    |> Enum.reduce(:yes, fn
      _result, :no -> :no
      :no, _acc -> :no
      :maybe, _acc -> :maybe
      :yes, acc -> acc
    end)
  end

  @doc "Whether any of `policies` can apply to `action`."
  @spec policed?([Ash.Policy.Policy.t()], struct()) :: boolean()
  def policed?(policies, action), do: Enum.any?(policies, &(applies(&1, action) != :no))

  @doc "A check as text, as Ash describes it."
  @spec describe(term()) :: String.t()
  def describe({module, opts}) when is_atom(module) do
    Check.describe(module, opts)
  rescue
    _ -> inspect({module, opts})
  end

  def describe(other), do: inspect(other)

  defp ref({Check.ActionType, opts}, %{type: type}), do: yes_no(type in List.wrap(opts[:type]))
  defp ref({Check.Action, opts}, %{name: name}), do: yes_no(name in List.wrap(opts[:action]))
  defp ref({Check.Static, opts}, _action), do: yes_no(opts[:result] == true)
  defp ref(_other, _action), do: :maybe

  defp yes_no(true), do: :yes
  defp yes_no(false), do: :no
end
