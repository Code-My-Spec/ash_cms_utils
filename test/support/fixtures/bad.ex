# Resources come before the domains that list them: a domain's code interface
# reads its resources as it compiles.

# No authorizer at all.
defmodule AshCmsUtils.Fixtures.Bad.Open do
  @moduledoc false
  use Ash.Resource, domain: AshCmsUtils.Fixtures.Bad, data_layer: Ash.DataLayer.Ets

  attributes do
    uuid_primary_key(:id)
  end

  actions do
    defaults([:read])
  end
end

# Policies for reads and :rename only: :create and :archive have none.
# :rename is open to anyone, and :create accepts every public attribute.
defmodule AshCmsUtils.Fixtures.Bad.Unpoliced do
  @moduledoc false
  use Ash.Resource,
    domain: AshCmsUtils.Fixtures.Bad,
    data_layer: Ash.DataLayer.Ets,
    authorizers: [Ash.Policy.Authorizer]

  attributes do
    uuid_primary_key(:id)
    attribute(:title, :string, public?: true)
  end

  actions do
    defaults([:read])

    create :create do
      accept(:*)
    end

    update :rename do
      accept([:title])
    end

    action :archive do
    end
  end

  policies do
    policy action_type(:read) do
      authorize_if(always())
    end

    policy action(:rename) do
      authorize_if(always())
    end
  end
end

# `default_accept :*` and `defaults [create: :*]`. Its one policy is
# conditioned on the actor, so it can apply to every action.
defmodule AshCmsUtils.Fixtures.Bad.Everything do
  @moduledoc false
  use Ash.Resource,
    domain: AshCmsUtils.Fixtures.Bad,
    data_layer: Ash.DataLayer.Ets,
    authorizers: [Ash.Policy.Authorizer]

  attributes do
    uuid_primary_key(:id)
    attribute(:title, :string, public?: true)
  end

  actions do
    default_accept(:*)
    defaults([:read, create: :*])
  end

  policies do
    policy actor_attribute_equals(:admin, true) do
      authorize_if(always())
    end
  end
end

defmodule AshCmsUtils.Fixtures.Unlisted.Thing do
  @moduledoc false
  use Ash.Resource,
    domain: AshCmsUtils.Fixtures.Unlisted,
    data_layer: Ash.DataLayer.Ets,
    authorizers: [Ash.Policy.Authorizer]

  attributes do
    uuid_primary_key(:id)
  end

  actions do
    defaults([:read])
  end

  policies do
    policy always() do
      authorize_if(always())
    end
  end
end

# `domain: nil` says a domain lists it, and none does.
defmodule AshCmsUtils.Fixtures.Stray do
  @moduledoc false
  use Ash.Resource,
    domain: nil,
    data_layer: Ash.DataLayer.Ets,
    authorizers: [Ash.Policy.Authorizer]

  attributes do
    uuid_primary_key(:id)
  end

  actions do
    defaults([:read])
  end

  policies do
    policy always() do
      authorize_if(always())
    end
  end
end

defmodule AshCmsUtils.Fixtures.Bad do
  @moduledoc false
  use Ash.Domain, validate_config_inclusion?: false

  resources do
    resource(AshCmsUtils.Fixtures.Bad.Open)
    resource(AshCmsUtils.Fixtures.Bad.Unpoliced)
    resource(AshCmsUtils.Fixtures.Bad.Everything)
  end
end

# A domain the config does not list.
defmodule AshCmsUtils.Fixtures.Unlisted do
  @moduledoc false
  use Ash.Domain, validate_config_inclusion?: false

  resources do
    resource(AshCmsUtils.Fixtures.Unlisted.Thing)
  end
end
