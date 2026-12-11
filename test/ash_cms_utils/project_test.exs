defmodule AshCmsUtils.ProjectTest do
  use ExUnit.Case, async: true

  alias AshCmsUtils.Project

  test "the web namespace phx.new gives an app" do
    assert Project.web_namespace(:auction_drill_ash) == AuctionDrillAshWeb
  end

  test "modules compiled from test/ are left out of a loaded app" do
    # This library's only Ash modules are the fixtures under test/support.
    project = Project.load(:ash_cms_utils, web_namespace: AshCmsUtils.Fixtures.Web)

    assert project.app == :ash_cms_utils
    assert project.domains == []
    assert project.resources == []
    assert project.web_modules == []
  end

  test "a code interface on a domain, with what it runs" do
    project = AshCmsUtils.Fixtures.good_project()

    assert %{
             on: AshCmsUtils.Fixtures.Good,
             resource: AshCmsUtils.Fixtures.Good.Note,
             action: :rename
           } =
             Enum.find(Project.interfaces(project), &(&1.name == :rename_note))
  end
end
