defmodule AshCmsUtils.Check.Policies do
  @moduledoc """
  Who may do what lives in a resource's policies. So every resource that is
  not embedded is authorized by `Ash.Policy.Authorizer`, and every action of
  it has a policy that can apply: with none, Ash forbids the action to
  everyone, and the only way to run it is `authorize?: false`.

  A policy that lets anyone, signed in or not, create, update or destroy is
  reported as a warning: it is sometimes meant (a sign-up form), and worth a
  look every time it is not.
  """

  import AshCmsUtils.Check, only: [finding: 4, finding: 5]

  alias AshCmsUtils.{Policies, Project}

  def rules do
    [
      {"authorizer", :error,
       "Every resource that is not embedded has `authorizers: [Ash.Policy.Authorizer]`."},
      {"unpoliced_action", :error,
       "Every action of an authorized resource has a policy that can apply to it."},
      {"open_write", :warning,
       "No policy authorizes a create, update or destroy with `authorize_if always()` first."}
    ]
  end

  def run(%Project{} = project) do
    project.resources
    |> Enum.reject(&Ash.Resource.Info.embedded?/1)
    |> Enum.flat_map(&resource/1)
  end

  defp resource(resource) do
    if Policies.authorized?(resource) do
      policies = Policies.policies(resource)
      actions = Ash.Resource.Info.actions(resource)
      unpoliced(resource, policies, actions) ++ open_writes(resource, policies, actions)
    else
      [
        finding(
          "authorizer",
          :error,
          "#{inspect(resource)} has no policy authorizer: add `authorizers: [Ash.Policy.Authorizer]` and its `policies`.",
          resource
        )
      ]
    end
  end

  defp unpoliced(resource, policies, actions) do
    for action <- actions, not Policies.policed?(policies, action) do
      finding(
        "unpoliced_action",
        :error,
        "No policy of #{inspect(resource)} applies to its #{kind(action)} :#{action.name}, so Ash forbids it to everyone.",
        resource,
        action
      )
    end
  end

  defp open_writes(resource, policies, actions) do
    for action <- actions,
        action.type in [:create, :update, :destroy],
        policy <- policies,
        Policies.applies(policy, action) == :yes,
        open?(policy) do
      finding(
        "open_write",
        :warning,
        "A policy of #{inspect(resource)} lets anyone, signed in or not, run its #{action.type} action :#{action.name} (`authorize_if always()`).",
        resource,
        policy
      )
    end
  end

  defp kind(%{type: :action}), do: "generic action"
  defp kind(%{type: type}), do: "#{type} action"

  defp open?(%{
         policies: [%{type: :authorize_if, check_module: Ash.Policy.Check.Static} = check | _]
       }),
       do: check.check_opts[:result] == true

  defp open?(_policy), do: false
end
