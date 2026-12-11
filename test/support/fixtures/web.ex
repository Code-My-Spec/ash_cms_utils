# Stands in for an Ecto repo: what marks one is `__adapter__/0`.
defmodule AshCmsUtils.Fixtures.Repo do
  @moduledoc false
  def __adapter__, do: :fixture
  def all(_queryable), do: []
end

defmodule AshCmsUtils.Fixtures.Web.BadLive do
  @moduledoc false
  alias AshCmsUtils.Fixtures.{Good, Repo}
  alias AshCmsUtils.Fixtures.Good.Note

  def notes, do: Note |> Ash.read!()

  def rows, do: Repo.all(Note)

  def everyone, do: Good.list_notes!(authorize?: false)

  def anonymous(id), do: Good.get_note!(id)

  def create(title), do: Good.create_note(%{title: title})
end

defmodule AshCmsUtils.Fixtures.Web.GoodLive do
  @moduledoc false
  alias AshCmsUtils.Fixtures.Good

  def notes(user), do: Good.list_notes!(actor: user)

  def note(id, user), do: Good.get_note!(id, actor: user)

  def create(title, user), do: Good.create_note(%{title: title}, actor: user)

  # The options are a variable: what they hold cannot be read, so not reported.
  def rename(note, title, opts), do: Good.rename_note(note, %{title: title}, opts)

  def allowed?(user), do: Ash.can?({AshCmsUtils.Fixtures.Good.Note, :read}, user)
end
