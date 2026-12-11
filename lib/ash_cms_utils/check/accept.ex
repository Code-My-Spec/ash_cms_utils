defmodule AshCmsUtils.Check.Accept do
  @moduledoc """
  An action names the attributes it accepts. In Ash 3 an action with no
  `accept` accepts none, which is safe; `accept :*`, `default_accept :*` and
  `defaults [create: :*]` accept every public attribute, including any made
  public later (an owner, a role, a price), which is how a field a person must
  not set becomes one they can.

  Ash expands `:*` when it compiles the resource, so this reads the source
  line the action was declared on.
  """

  import AshCmsUtils.Check, only: [finding: 4]

  alias AshCmsUtils.Project

  def rules do
    [
      {"accept_all", :warning,
       "No action accepts every public attribute (`accept :*`, `default_accept :*`, `defaults [create: :*]`)."}
    ]
  end

  def run(%Project{} = project) do
    project.resources
    |> Enum.reject(&Ash.Resource.Info.embedded?/1)
    |> Enum.flat_map(&resource/1)
  end

  defp resource(resource) do
    default =
      if Spark.Dsl.Extension.get_opt(resource, [:actions], :default_accept) == :* do
        [
          finding(
            "accept_all",
            :warning,
            "#{inspect(resource)} sets `default_accept :*`: every action without its own `accept` takes every public attribute.",
            resource
          )
        ]
      else
        []
      end

    file = Project.source(resource)
    lines = source_lines(file)

    default ++
      for action <- Ash.Resource.Info.actions(resource),
          action.type in [:create, :update],
          line = star_line(action, lines),
          line != nil do
        %{
          rule: "accept_all",
          level: :warning,
          message:
            "The #{action.type} action :#{action.name} of #{inspect(resource)} accepts every public attribute (`:*`); name them.",
          file: file,
          line: line
        }
      end
  end

  # The line that gives the action `:*`: its own `accept :*`, or, for an
  # action `defaults` made (which carries no source location), the
  # `defaults [create: :*]` line.
  defp star_line(action, lines) do
    case Spark.Dsl.Entity.property_anno(action, :accept) || Spark.Dsl.Entity.anno(action) do
      nil ->
        if action.name == action.type do
          Enum.find_value(lines, fn {text, line} ->
            if text =~ ~r/^\s*defaults\b.*\b#{action.type}:\s*:\*/, do: line
          end)
        end

      anno ->
        line = :erl_anno.line(anno)

        case List.keyfind(lines, line, 1) do
          {text, ^line} -> if text =~ ~r/\baccept\s*\(?\s*:\*/, do: line
          nil -> nil
        end
    end
  end

  defp source_lines(nil), do: []

  defp source_lines(file) do
    case File.read(file) do
      {:ok, text} -> text |> String.split("\n") |> Enum.with_index(1)
      {:error, _} -> []
    end
  end
end
