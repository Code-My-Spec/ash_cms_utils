defmodule AshCmsUtils.Project do
  @moduledoc """
  What the checks and the listing read from a compiled Ash app: its domains,
  the domains its config lists, its resources, its web modules and its repos.

  `load/2` reads them from the app's compiled modules; `new/1` takes them
  as given, for tests.
  """

  defstruct app: nil,
            configured_domains: [],
            domains: [],
            resources: [],
            web_modules: [],
            repos: []

  @type t :: %__MODULE__{
          app: atom(),
          configured_domains: [module()],
          domains: [module()],
          resources: [module()],
          web_modules: [module()],
          repos: [module()]
        }

  @doc """
  Reads the compiled app `app` (compile it first).

  Options: `:web_namespace`, the module the app's web layer lives under
  (default `<App>Web`, as `phx.new` names it).

  Modules compiled from `test/` (the test support the test env compiles) are
  left out: test setup may do what the app must not, `authorize?: false`
  among it.
  """
  @spec load(atom(), keyword()) :: t()
  def load(app, opts \\ []) do
    _ = Application.load(app)

    modules =
      (Application.spec(app, :modules) || [])
      |> Enum.filter(&Code.ensure_loaded?/1)
      |> Enum.reject(&String.starts_with?(source(&1) || "", "test/"))

    configured = Application.get_env(app, :ash_domains, [])
    domains = Enum.filter(modules, &domain?/1)

    resources =
      modules
      |> Enum.filter(&Ash.Resource.Info.resource?/1)
      |> Kernel.++(
        Enum.flat_map(Enum.filter(domains ++ configured, &domain?/1), &domain_resources/1)
      )
      |> Enum.uniq()

    web = Keyword.get_lazy(opts, :web_namespace, fn -> web_namespace(app) end)

    new(
      app: app,
      configured_domains: configured,
      domains: domains,
      resources: resources,
      web_modules: Enum.filter(modules, &under?(&1, web)),
      repos: Enum.filter(modules, &repo?/1)
    )
  end

  @doc "A project from the lists given."
  @spec new(keyword()) :: t()
  def new(fields), do: struct!(__MODULE__, fields)

  @doc "Whether `module` is an Ash domain."
  @spec domain?(term()) :: boolean()
  def domain?(module) when is_atom(module) do
    Code.ensure_loaded?(module) and Spark.Dsl.is?(module, Ash.Domain)
  end

  def domain?(_), do: false

  @doc "The resources a domain lists."
  @spec domain_resources(module()) :: [module()]
  def domain_resources(domain), do: Ash.Domain.Info.resources(domain)

  @doc """
  Every code interface definition: `on` is the module the function is
  defined on (a domain, or a resource with its own `code_interface`), `name`
  the function, and `resource` and `action` what it runs.
  """
  @spec interfaces(t()) :: [%{on: module(), name: atom(), resource: module(), action: atom()}]
  def interfaces(%__MODULE__{} = project) do
    domains = Enum.filter(Enum.uniq(project.configured_domains ++ project.domains), &domain?/1)

    on_domains =
      for domain <- domains,
          reference <- Ash.Domain.Info.resource_references(domain),
          %Ash.Resource.Interface{} = definition <- reference.definitions do
        %{
          on: domain,
          name: definition.name,
          resource: reference.resource,
          action: definition.action || definition.name
        }
      end

    on_resources =
      for resource <- project.resources,
          definition <- Ash.Resource.Info.interfaces(resource) do
        %{
          on: resource,
          name: definition.name,
          resource: resource,
          action: definition.action || definition.name
        }
      end

    on_domains ++ on_resources
  end

  @doc "The web namespace `phx.new` gives `app`: `:my_app` is `MyAppWeb`."
  @spec web_namespace(atom()) :: module()
  def web_namespace(app), do: Module.concat([Macro.camelize(to_string(app)) <> "Web"])

  @doc "The source file of `module`, relative to the project when it is inside it."
  @spec source(module()) :: String.t() | nil
  def source(module) do
    case module.module_info(:compile)[:source] do
      nil -> nil
      path -> Path.relative_to(List.to_string(path), File.cwd!())
    end
  rescue
    _ -> nil
  end

  @doc "The line `module` is defined on, as its compiled docs record it, or `nil`."
  @spec line(module()) :: pos_integer() | nil
  def line(module) do
    case Code.fetch_docs(module) do
      {:docs_v1, anno, _, _, _, _, _} -> if (line = :erl_anno.line(anno)) > 0, do: line
      _ -> nil
    end
  end

  defp under?(module, namespace) do
    name = Atom.to_string(module)
    prefix = Atom.to_string(namespace)
    name == prefix or String.starts_with?(name, prefix <> ".")
  end

  # An Ecto repo, AshPostgres.Repo included, defines `__adapter__/0`.
  defp repo?(module), do: function_exported?(module, :__adapter__, 0)
end
