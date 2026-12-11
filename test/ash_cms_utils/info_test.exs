defmodule AshCmsUtils.InfoTest do
  use ExUnit.Case, async: true

  alias AshCmsUtils.Fixtures, as: F
  alias AshCmsUtils.Info

  setup do
    info = Info.build(F.good_project())
    note = Enum.find(info["resources"], &(&1["name"] == "AshCmsUtils.Fixtures.Good.Note"))
    %{info: info, note: note}
  end

  test "the domains, configured, with their resources", %{info: info} do
    assert info["app"] == "fixture"

    assert [%{"name" => "AshCmsUtils.Fixtures.Good", "configured" => true} = domain] =
             info["domains"]

    assert domain["resources"] == ["AshCmsUtils.Fixtures.Good.Note"]
    assert Jason.encode!(info)
  end

  test "a resource's attributes and relationships", %{note: note} do
    assert note["domain"] == "AshCmsUtils.Fixtures.Good"
    assert note["data_layer"] == "Ash.DataLayer.Ets"
    assert note["authorizers"] == ["Ash.Policy.Authorizer"]

    assert %{"type" => "Ash.Type.String", "public" => true, "allow_nil" => false} =
             Enum.find(note["attributes"], &(&1["name"] == "title"))

    assert [%{"name" => "parent", "type" => "belongs_to", "source_attribute" => "parent_id"}] =
             note["relationships"]
  end

  test "each action with what it accepts, its code interfaces and the policies that can apply",
       %{note: note} do
    actions = Map.new(note["actions"], &{&1["name"], &1})

    assert actions["create"]["accept"] == ["title"]
    assert actions["create"]["interfaces"] == ["AshCmsUtils.Fixtures.Good.create_note"]
    assert actions["create"]["policies"] == [1]

    assert Enum.sort(actions["read"]["interfaces"]) ==
             ["AshCmsUtils.Fixtures.Good.get_note", "AshCmsUtils.Fixtures.Good.list_notes"]

    assert actions["read"]["policies"] == [0]
    assert actions["destroy"]["interfaces"] == []
  end

  test "policies as Ash describes them", %{note: note} do
    assert [read, write] = note["policies"]
    assert read["condition"] == ["action.type == :read"]
    assert [%{"type" => "authorize_if", "check" => always}] = read["checks"]
    assert always =~ "true"
    assert write["bypass"] == false
  end

  test "an embedded resource is listed with no domain and no policies", %{info: info} do
    address = Enum.find(info["resources"], &(&1["name"] == "AshCmsUtils.Fixtures.Good.Address"))
    assert address["embedded"] == true
    assert address["domain"] == nil
    assert address["policies"] == []
  end
end
