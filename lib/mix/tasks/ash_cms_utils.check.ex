defmodule Mix.Tasks.AshCmsUtils.Check do
  @moduledoc """
  Checks the app's domains, resources, policies and web layer
  (`AshCmsUtils.Check`), and exits 1 when a rule at level `error` is broken.

      mix ash_cms_utils.check
      mix ash_cms_utils.check --format sarif
      mix ash_cms_utils.check --format sarif --output check.sarif
      mix ash_cms_utils.check --web MyAppWeb

  `--format` is `text` (default), `sarif` or `json`; SARIF and JSON go to
  stdout, or to `--output`. `--web` names the module the web layer lives
  under, `<App>Web` by default. Warnings are reported and do not fail.
  """
  @shortdoc "Checks the app's Ash domains, resources, policies and web calls"

  use Mix.Task

  alias AshCmsUtils.Check

  @impl true
  def run(args) do
    {opts, _rest, _invalid} =
      OptionParser.parse(args, strict: [format: :string, output: :string, web: :string])

    project = AshCmsUtils.Task.load_project(opts)
    findings = Check.run(project)
    report(findings, opts[:format], opts[:output])
    if Check.failed?(findings), do: exit({:shutdown, 1})
  end

  defp report(findings, "sarif", output),
    do: AshCmsUtils.Task.write(Jason.encode!(Check.sarif(findings)), output)

  defp report(findings, "json", output),
    do: AshCmsUtils.Task.write(Jason.encode!(findings, pretty: true), output)

  defp report(findings, _text, _output) do
    for finding <- findings do
      where = [finding.file, finding.line] |> Enum.reject(&is_nil/1) |> Enum.join(":")
      line = "#{where} [#{finding.level} #{finding.rule}] #{finding.message}"
      if finding.level == :error, do: Mix.shell().error(line), else: Mix.shell().info(line)
    end

    errors = Enum.count(findings, &(&1.level == :error))
    warnings = length(findings) - errors

    if findings == [] do
      Mix.shell().info("ash_cms_utils.check: passed")
    else
      Mix.shell().info("ash_cms_utils.check: #{errors} error(s), #{warnings} warning(s)")
    end
  end
end
