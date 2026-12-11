defmodule AshCmsUtils.Check.Domains do
  @moduledoc """
  Every domain is listed in `config :<app>, ash_domains: [...]`, every entry
  there is a domain, and every resource is listed by a domain.

  Ash warns about a domain missing from the config and about a resource
  whose `domain:` does not list it, unless a module turns the warning off
  (`validate_config_inclusion?: false`, `validate_domain_inclusion?: false`)
  or the resource says `domain: nil`. These hold either way.
  """

  import AshCmsUtils.Check, only: [finding: 4]

  alias AshCmsUtils.Project

  def rules do
    [
      {"ash_domains", :error,
       "Every domain is listed in the app's `ash_domains` config, and every entry there is a domain."},
      {"resource_domain", :error, "Every resource that is not embedded is listed by a domain."}
    ]
  end

  def run(%Project{} = project) do
    unlisted =
      for domain <- project.domains, domain not in project.configured_domains do
        finding(
          "ash_domains",
          :error,
          "#{inspect(domain)} is a domain but `config #{inspect(project.app)}, ash_domains:` does not list it.",
          domain
        )
      end

    not_domains =
      for entry <- project.configured_domains, not Project.domain?(entry) do
        %{
          rule: "ash_domains",
          level: :error,
          message:
            "`config #{inspect(project.app)}, ash_domains:` lists #{inspect(entry)}, which is not an Ash domain.",
          file: "config/config.exs",
          line: nil
        }
      end

    listed =
      (project.domains ++ project.configured_domains)
      |> Enum.filter(&Project.domain?/1)
      |> Enum.flat_map(&Project.domain_resources/1)

    orphans =
      for resource <- project.resources,
          not Ash.Resource.Info.embedded?(resource),
          resource not in listed do
        finding(
          "resource_domain",
          :error,
          "No domain lists #{inspect(resource)}: add it to its domain's `resources`.",
          resource
        )
      end

    unlisted ++ not_domains ++ orphans
  end
end
