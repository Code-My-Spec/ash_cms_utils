defmodule AshCmsUtils.MixProject do
  use Mix.Project

  @source_url "https://github.com/Code-My-Spec/ash_cms_utils"

  def project do
    [
      app: :ash_cms_utils,
      version: "0.1.0",
      elixir: "~> 1.18",
      description:
        "client_utils for Ash apps: checks and a JSON listing of domains and resources",
      package: package(),
      docs: docs(),
      source_url: @source_url,
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp package do
    [
      files: ["lib", "priv", "mix.exs", "README.md", "LICENSE"],
      maintainers: ["John Davenport"],
      licenses: ["Apache-2.0"],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      source_url: @source_url,
      extras: ["README.md"]
    ]
  end

  defp deps do
    [
      # Tested with ash 3.40.1 and spark 2.7.12 (mix.lock), and ash 3.40.0 with
      # ash_postgres 2.16.0 in a generated app. Every call into them is introspection that has
      # held through Ash 3.
      {:ash, "~> 3.0"},
      {:spark, "~> 2.0"},
      {:jason, "~> 1.0"},
      # The one dependency of ours an Ash app lists is this one; client_utils
      # (the test formatter, `client_utils.sarif`, the enforcer, the structure
      # check, hosting and ci.just) comes with it.
      {:client_utils, "~> 0.7"},
      # Ash verifies the fixture resources' policies with a SAT solver; the
      # generated apps use this one.
      {:simple_sat, "~> 0.1", only: :test},
      {:ex_doc, ">= 0.0.0", only: :dev, runtime: false}
    ]
  end
end
