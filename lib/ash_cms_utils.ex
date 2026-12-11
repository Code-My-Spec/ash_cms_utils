defmodule AshCmsUtils do
  @moduledoc """
  client_utils for Ash apps. An Ash app lists this one dependency of ours and
  gets client_utils with it; this adds what reads the app as Ash:

  - `mix ash_cms_utils.check` (`AshCmsUtils.Check`): domains, resources,
    policies and the web layer's calls, as text or SARIF.
  - `mix ash_cms_utils.info` (`AshCmsUtils.Info`): the domains, resources,
    actions, code interfaces and policies as JSON.
  - `priv/ash.just`: the static checks with Ash's own (`mix ash.codegen
    --check` and the check above) added, for the project's justfile to import.
  """
end
