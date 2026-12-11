defmodule AshCmsUtils.Fixtures do
  @moduledoc false
  # The fixture app the checks are tested on, as `AshCmsUtils.Project.load/2`
  # would read it: Good and Bad listed in config (with Missing, which is not
  # a domain), Unlisted not.

  alias AshCmsUtils.Fixtures, as: F
  alias AshCmsUtils.Project

  def project(fields \\ []) do
    Project.new(
      Keyword.merge(
        [
          app: :fixture,
          configured_domains: [F.Good, F.Bad, F.Missing],
          domains: [F.Good, F.Bad, F.Unlisted],
          resources: [
            F.Good.Note,
            F.Good.Address,
            F.Bad.Open,
            F.Bad.Unpoliced,
            F.Bad.Everything,
            F.Unlisted.Thing,
            F.Stray
          ],
          web_modules: [F.Web.BadLive, F.Web.GoodLive],
          repos: [F.Repo]
        ],
        fields
      )
    )
  end

  @doc "Only the Good domain, its resources and the web module that keeps the rules."
  def good_project do
    project(
      configured_domains: [F.Good],
      domains: [F.Good],
      resources: [F.Good.Note, F.Good.Address],
      web_modules: [F.Web.GoodLive]
    )
  end
end
