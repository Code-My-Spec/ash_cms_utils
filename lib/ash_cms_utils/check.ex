defmodule AshCmsUtils.Check do
  @moduledoc """
  The checks an Ash app is held to, each a rule with a level. An `error`
  fails `mix ash_cms_utils.check`; a `warning` is reported and does not.

  Each rule is in a module of its own under `AshCmsUtils.Check`; `rules/0`
  lists them, and `sarif/1` writes findings as SARIF 2.1.0, as client_utils'
  checks do.
  """

  alias AshCmsUtils.Project

  @type finding :: %{
          rule: String.t(),
          level: :error | :warning,
          message: String.t(),
          file: String.t() | nil,
          line: pos_integer() | nil
        }

  @checks [
    AshCmsUtils.Check.Domains,
    AshCmsUtils.Check.Policies,
    AshCmsUtils.Check.Accept,
    AshCmsUtils.Check.WebCalls
  ]

  @doc "Every rule: `{id, level, what it holds}`."
  @spec rules() :: [{String.t(), :error | :warning, String.t()}]
  def rules, do: Enum.flat_map(@checks, & &1.rules())

  @doc "Every finding for `project`, in file and line order."
  @spec run(Project.t()) :: [finding()]
  def run(%Project{} = project) do
    @checks
    |> Enum.flat_map(& &1.run(project))
    |> Enum.sort_by(&{&1.file || "", &1.line || 0, &1.rule})
  end

  @doc "Whether any finding fails the check."
  @spec failed?([finding()]) :: boolean()
  def failed?(findings), do: Enum.any?(findings, &(&1.level == :error))

  @doc "A finding, with the file and line of `module` (or of `entity`, a DSL entity of it)."
  @spec finding(String.t(), :error | :warning, String.t(), module(), struct() | nil) ::
          finding()
  def finding(rule, level, message, module, entity \\ nil) do
    {file, line} = location(module, entity)
    %{rule: rule, level: level, message: message, file: file, line: line}
  end

  defp location(module, entity) do
    anno = if entity, do: Spark.Dsl.Entity.anno(entity)

    case anno do
      nil ->
        {Project.source(module), Project.line(module)}

      anno ->
        line = :erl_anno.line(anno)

        file =
          case :erl_anno.file(anno) do
            :undefined -> Project.source(module)
            file -> Path.relative_to(to_string(file), File.cwd!())
          end

        {file, if(line > 0, do: line)}
    end
  end

  @doc "The findings as SARIF 2.1.0."
  @spec sarif([finding()]) :: map()
  def sarif(findings) do
    %{
      "version" => "2.1.0",
      "$schema" => "https://json.schemastore.org/sarif-2.1.0.json",
      "runs" => [
        %{
          "tool" => %{
            "driver" => %{
              "name" => "ash_cms_utils",
              "rules" =>
                for {id, level, text} <- rules() do
                  %{
                    "id" => id,
                    "shortDescription" => %{"text" => text},
                    "defaultConfiguration" => %{"level" => Atom.to_string(level)}
                  }
                end
            }
          },
          "results" => Enum.map(findings, &result/1)
        }
      ]
    }
  end

  defp result(finding) do
    base = %{
      "ruleId" => finding.rule,
      "level" => Atom.to_string(finding.level),
      "message" => %{"text" => finding.message}
    }

    case finding.file do
      nil ->
        base

      file ->
        region = if finding.line, do: %{"region" => %{"startLine" => finding.line}}, else: %{}

        Map.put(base, "locations", [
          %{"physicalLocation" => Map.merge(%{"artifactLocation" => %{"uri" => file}}, region)}
        ])
    end
  end
end
