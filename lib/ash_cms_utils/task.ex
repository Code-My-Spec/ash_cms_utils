defmodule AshCmsUtils.Task do
  @moduledoc false
  # What the mix tasks share: compiling and reading the app, and writing out.

  alias AshCmsUtils.Project

  # Compiles quietly: a task that prints SARIF or JSON on stdout must print
  # nothing else there. Compiler errors and warnings still go to stderr.
  def load_project(opts) do
    shell = Mix.shell()
    Mix.shell(Mix.Shell.Quiet)

    try do
      Mix.Task.run("compile", [])
    after
      Mix.shell(shell)
    end

    web = if opts[:web], do: [web_namespace: Module.concat([opts[:web]])], else: []
    Project.load(Mix.Project.config()[:app], web)
  end

  def write(text, nil), do: IO.puts(text)

  def write(text, path) do
    File.mkdir_p!(Path.dirname(path))
    File.write!(path, text <> "\n")
  end
end
