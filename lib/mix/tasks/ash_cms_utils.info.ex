defmodule Mix.Tasks.AshCmsUtils.Info do
  @moduledoc """
  Writes the app's domains, resources, attributes, relationships, actions,
  code interfaces and policies as JSON (`AshCmsUtils.Info`).

      mix ash_cms_utils.info
      mix ash_cms_utils.info --output .code_my_spec/ash.json

  To stdout, or to `--output`. `--web` is accepted as `ash_cms_utils.check`
  takes it.
  """
  @shortdoc "Lists the app's Ash domains, resources, actions and policies as JSON"

  use Mix.Task

  @impl true
  def run(args) do
    {opts, _rest, _invalid} = OptionParser.parse(args, strict: [output: :string, web: :string])

    opts
    |> AshCmsUtils.Task.load_project()
    |> AshCmsUtils.Info.build()
    |> Jason.encode!(pretty: true)
    |> AshCmsUtils.Task.write(opts[:output])
  end
end
