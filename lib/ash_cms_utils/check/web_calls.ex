defmodule AshCmsUtils.Check.WebCalls do
  @moduledoc """
  The web layer reaches resources through their domain's code interface, with
  the actor, and never around it.

  Read from the web modules' compiled code (`AshCmsUtils.Calls`), so an alias,
  an import or a pipe hides nothing:

  - `web_bypasses_domain`: a call to `Ash.read/create/update/destroy/...` or
    to a repo (`MyApp.Repo.all/1`) from a web module.
  - `authorize_false_in_web`: `authorize?: false` in a web module. It is for
    seeds and test setup.
  - `interface_call_without_actor` (warning): a code interface call from a web
    module that passes no `actor:`. A call whose options are a variable is not
    reported: what it passes cannot be read.
  """

  alias AshCmsUtils.{Calls, Project}

  # Functions of `Ash` that read or write data; the rest (`can?`, the `*_opts`
  # schemas, `transaction`) do not.
  @harmless ~w(can can? can_do_all can_do_all? can_see_fields can_see_fields?
               context_to_opts pkey_filter stream_opt_keys transact transaction)a

  def rules do
    [
      {"web_bypasses_domain", :error,
       "Web modules call a domain's code interface, never `Ash.read/create/update/destroy/...` or a repo."},
      {"authorize_false_in_web", :error,
       "No web module passes `authorize?: false`; it is for seeds and test setup."},
      {"interface_call_without_actor", :warning,
       "A web module's code interface call passes `actor:`."}
    ]
  end

  def run(%Project{} = project) do
    interfaces = interfaces(project)
    ash = ash_functions()

    Enum.flat_map(project.web_modules, fn module ->
      case Calls.read(module) do
        {:ok, read} -> module_findings(module, read, project, interfaces, ash)
        :error -> []
      end
    end)
  end

  defp module_findings(module, read, project, interfaces, ash) do
    bypasses =
      for call <- read.calls, bypass?(call, project, ash) do
        finding(
          "web_bypasses_domain",
          :error,
          "#{inspect(module)} calls #{inspect(call.module)}.#{call.function}/#{length(call.args)}; call the domain's code interface instead.",
          read.file,
          call.line
        )
      end

    authorize_false =
      for {:authorize?, false, line} <- read.keywords do
        finding(
          "authorize_false_in_web",
          :error,
          "#{inspect(module)} passes `authorize?: false`, which skips every policy; pass the actor instead.",
          read.file,
          line
        )
      end

    actorless =
      for call <- read.calls,
          min_arity = Map.get(interfaces, {call.module, call.function}),
          min_arity != nil,
          actorless?(call, min_arity) do
        finding(
          "interface_call_without_actor",
          :warning,
          "#{inspect(module)} calls #{inspect(call.module)}.#{call.function}/#{length(call.args)} with no `actor:`.",
          read.file,
          call.line
        )
      end

    bypasses ++ authorize_false ++ actorless
  end

  defp bypass?(%{module: Ash, function: function}, _project, ash), do: function in ash
  defp bypass?(%{module: module}, project, _ash), do: module in project.repos

  # The arguments past the required ones are the params and the options. No
  # `actor:` among them is reported only when every one of them is a literal,
  # so what they pass can be read.
  defp actorless?(call, min_arity) do
    optional = Enum.drop(call.args, min_arity)

    Enum.all?(optional, &Calls.literal_options?/1) and
      not Enum.any?(optional, &Calls.has_key?(&1, :actor))
  end

  defp finding(rule, level, message, file, line),
    do: %{rule: rule, level: level, message: message, file: file, line: line}

  # `{module, function} => the fewest arguments it takes`, for each code
  # interface function (`name` and `name!`) on a domain or a resource.
  defp interfaces(project) do
    for %{on: module, name: name} <- Project.interfaces(project),
        function <- [name, :"#{name}!"],
        arities = for({^function, arity} <- module.__info__(:functions), do: arity),
        arities != [],
        into: %{},
        do: {{module, function}, Enum.min(arities)}
  end

  defp ash_functions do
    for {function, _arity} <- Ash.__info__(:functions),
        function not in @harmless,
        not String.ends_with?(Atom.to_string(function), "_opts"),
        into: MapSet.new(),
        do: function
  end
end
