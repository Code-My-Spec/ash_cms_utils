defmodule AshCmsUtils.Info do
  @moduledoc """
  A JSON-ready listing of an Ash app: its domains, and each resource's
  attributes, relationships, actions, code interfaces and policies, read
  through `Ash.Domain.Info`, `Ash.Resource.Info` and `Ash.Policy.Info`.

  Each action says which policies can apply to it (`"policies"`, indexes into
  the resource's `"policies"`, read as `AshCmsUtils.Policies` reads them) and
  which code interface functions run it (`"interfaces"`), so a reader can tell
  how a page reaches an action and who may run it without opening the source.
  """

  alias AshCmsUtils.{Policies, Project}

  @doc "The listing for `project`."
  @spec build(Project.t()) :: map()
  def build(%Project{} = project) do
    interfaces = interfaces(project)

    %{
      "app" => Atom.to_string(project.app),
      "domains" =>
        for domain <- Enum.uniq(project.configured_domains ++ project.domains),
            Project.domain?(domain) do
          %{
            "name" => name(domain),
            "configured" => domain in project.configured_domains,
            "file" => Project.source(domain),
            "resources" => Enum.map(Project.domain_resources(domain), &name/1)
          }
        end,
      "resources" => Enum.map(project.resources, &resource(&1, interfaces))
    }
  end

  defp resource(resource, interfaces) do
    policies = if Policies.authorized?(resource), do: Policies.policies(resource), else: []

    %{
      "name" => name(resource),
      "domain" => name(Ash.Resource.Info.domain(resource)),
      "file" => Project.source(resource),
      "embedded" => Ash.Resource.Info.embedded?(resource),
      "data_layer" => name(Ash.DataLayer.data_layer(resource)),
      "table" => table(resource),
      "authorizers" => Enum.map(Ash.Resource.Info.authorizers(resource), &name/1),
      "attributes" =>
        for attribute <- Ash.Resource.Info.attributes(resource) do
          %{
            "name" => Atom.to_string(attribute.name),
            "type" => type(attribute.type),
            "public" => attribute.public?,
            "allow_nil" => attribute.allow_nil?,
            "primary_key" => attribute.primary_key?,
            "writable" => attribute.writable?
          }
        end,
      "relationships" =>
        for relationship <- Ash.Resource.Info.relationships(resource) do
          %{
            "name" => Atom.to_string(relationship.name),
            "type" => Atom.to_string(relationship.type),
            "destination" => name(relationship.destination),
            "source_attribute" => atom(relationship.source_attribute),
            "destination_attribute" => atom(relationship.destination_attribute),
            "public" => relationship.public?
          }
        end,
      "actions" =>
        for action <- Ash.Resource.Info.actions(resource) do
          %{
            "name" => Atom.to_string(action.name),
            "type" => Atom.to_string(action.type),
            "primary" => Map.get(action, :primary?, false) == true,
            "accept" => accept(action),
            "arguments" =>
              for argument <- action.arguments do
                %{
                  "name" => Atom.to_string(argument.name),
                  "type" => type(argument.type),
                  "allow_nil" => argument.allow_nil?
                }
              end,
            "interfaces" => Map.get(interfaces, {resource, action.name}, []),
            "policies" =>
              for {policy, index} <- Enum.with_index(policies),
                  Policies.applies(policy, action) != :no do
                index
              end
          }
        end,
      "policies" => Enum.map(policies, &policy/1)
    }
  end

  defp policy(policy) do
    %{
      "description" => policy.description,
      "bypass" => policy.bypass? == true,
      "condition" => Enum.map(List.wrap(policy.condition), &Policies.describe/1),
      "checks" =>
        for check <- policy.policies do
          %{
            "type" => Atom.to_string(check.type),
            "check" => Policies.describe({check.check_module, check.check_opts})
          }
        end
    }
  end

  # `{resource, action} => ["Domain.function", ...]`
  defp interfaces(project) do
    Enum.group_by(
      Project.interfaces(project),
      &{&1.resource, &1.action},
      &"#{name(&1.on)}.#{&1.name}"
    )
  end

  # AshPostgres is the data layer the generated apps use; it is not a
  # dependency of this library, so it is called only where it is loaded.
  @compile {:no_warn_undefined, AshPostgres.DataLayer.Info}
  defp table(resource) do
    if Ash.DataLayer.data_layer(resource) == AshPostgres.DataLayer and
         Code.ensure_loaded?(AshPostgres.DataLayer.Info) do
      AshPostgres.DataLayer.Info.table(resource)
    end
  end

  # Reads and generic actions take no attributes, so have no `accept`.
  defp accept(%{type: type}) when type in [:read, :action], do: nil
  defp accept(action), do: Enum.map(action.accept || [], &Atom.to_string/1)

  defp type({:array, type}), do: "{:array, #{type(type)}}"
  defp type(type), do: name(type)

  defp atom(nil), do: nil
  defp atom(value), do: Atom.to_string(value)

  defp name(nil), do: nil
  defp name(module) when is_atom(module), do: inspect(module)
  defp name(other), do: inspect(other)
end
