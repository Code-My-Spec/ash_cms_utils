defmodule AshCmsUtils.CheckTest do
  use ExUnit.Case, async: true

  alias AshCmsUtils.Check
  alias AshCmsUtils.Fixtures, as: F

  defp findings(rule, project \\ F.project()) do
    project |> Check.run() |> Enum.filter(&(&1.rule == rule))
  end

  defp messages(rule), do: Enum.map(findings(rule), & &1.message)

  test "an app that keeps every rule has no findings" do
    assert Check.run(F.good_project()) == []
  end

  describe "ash_domains" do
    test "a domain the config does not list, and a config entry that is no domain" do
      assert [missing, unlisted] = findings("ash_domains")
      assert missing.message =~ "lists AshCmsUtils.Fixtures.Missing, which is not an Ash domain"
      assert unlisted.message =~ "AshCmsUtils.Fixtures.Unlisted is a domain but"
      assert unlisted.file == "test/support/fixtures/bad.ex"
      assert is_integer(unlisted.line)
    end
  end

  describe "resource_domain" do
    test "a resource no domain lists; an embedded one needs none" do
      assert [message] = messages("resource_domain")
      assert message =~ "No domain lists AshCmsUtils.Fixtures.Stray"
    end
  end

  describe "authorizer" do
    test "a resource without the policy authorizer; an embedded one needs none" do
      assert [message] = messages("authorizer")
      assert message =~ "AshCmsUtils.Fixtures.Bad.Open has no policy authorizer"
    end
  end

  describe "unpoliced_action" do
    test "an action no policy can apply to, at the action's line" do
      assert [create, archive] = findings("unpoliced_action")
      assert create.message =~ "Bad.Unpoliced applies to its create action :create"
      assert archive.message =~ "its generic action :archive"
      assert create.file == "test/support/fixtures/bad.ex"
      assert create.line < archive.line
    end

    test "a policy conditioned on the request can apply to any action" do
      refute Enum.any?(messages("unpoliced_action"), &(&1 =~ "Everything"))
    end
  end

  describe "open_write" do
    test "a write whose policy starts with authorize_if always() is a warning" do
      assert [finding] = findings("open_write")
      assert finding.level == :warning
      assert finding.message =~ "update action :rename"
    end
  end

  describe "accept_all" do
    test "accept :*, default_accept :* and defaults [create: :*]" do
      assert [unpoliced, default, defaults] = findings("accept_all")
      assert unpoliced.message =~ "create action :create of AshCmsUtils.Fixtures.Bad.Unpoliced"
      assert default.message =~ "Bad.Everything sets `default_accept :*`"
      assert defaults.message =~ "create action :create of AshCmsUtils.Fixtures.Bad.Everything"
      assert Enum.all?([unpoliced, default, defaults], &(&1.level == :warning))
    end
  end

  describe "web_bypasses_domain" do
    test "Ash.read! through a pipe and a repo call through an alias" do
      assert [ash, repo] = messages("web_bypasses_domain")
      assert ash =~ "calls Ash.read!/1"
      assert repo =~ "calls AshCmsUtils.Fixtures.Repo.all/1"
    end

    test "Ash.can? is no data access" do
      refute Enum.any?(messages("web_bypasses_domain"), &(&1 =~ "GoodLive"))
    end
  end

  describe "authorize_false_in_web" do
    test "authorize?: false passed from a web module" do
      assert [finding] = findings("authorize_false_in_web")
      assert finding.message =~ "BadLive passes `authorize?: false`"
      assert finding.file == "test/support/fixtures/web.ex"
    end
  end

  describe "interface_call_without_actor" do
    test "calls with literal options and no actor are warnings; a variable is not read" do
      assert [listed, got, created] = findings("interface_call_without_actor")
      assert listed.message =~ "Good.list_notes!/1"
      assert got.message =~ "Good.get_note!/1"
      assert created.message =~ "Good.create_note/1"
      assert Enum.all?([listed, got, created], &(&1.level == :warning))
    end
  end

  test "warnings alone do not fail the check; an error does" do
    refute Check.failed?(findings("accept_all"))
    assert Check.failed?(Check.run(F.project()))
  end

  test "SARIF has every rule and a result per finding" do
    findings = Check.run(F.project())
    sarif = Check.sarif(findings)

    assert %{"version" => "2.1.0", "runs" => [run]} = sarif
    rule_ids = Enum.map(run["tool"]["driver"]["rules"], & &1["id"])
    assert Enum.sort(rule_ids) == Enum.sort(Enum.map(Check.rules(), &elem(&1, 0)))
    assert length(run["results"]) == length(findings)

    assert %{"ruleId" => "authorize_false_in_web", "level" => "error", "locations" => [location]} =
             Enum.find(run["results"], &(&1["ruleId"] == "authorize_false_in_web"))

    assert location["physicalLocation"]["artifactLocation"]["uri"] ==
             "test/support/fixtures/web.ex"

    assert Jason.encode!(sarif)
  end
end
