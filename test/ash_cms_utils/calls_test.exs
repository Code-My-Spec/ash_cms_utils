defmodule AshCmsUtils.CallsTest do
  use ExUnit.Case, async: true

  alias AshCmsUtils.Calls

  test "calls are read with aliases and pipes resolved, at their lines" do
    {:ok, read} = Calls.read(AshCmsUtils.Fixtures.Web.BadLive)
    assert read.file == "test/support/fixtures/web.ex"

    assert %{line: line} = Enum.find(read.calls, &(&1.module == Ash and &1.function == :read!))
    assert is_integer(line)

    assert Enum.any?(
             read.calls,
             &(&1.module == AshCmsUtils.Fixtures.Repo and &1.function == :all)
           )

    assert Enum.any?(read.keywords, &match?({:authorize?, false, _line}, &1))
  end

  test "a module with no BEAM file cannot be read" do
    assert Calls.read(AshCmsUtils.NoSuchModule) == :error
  end
end
