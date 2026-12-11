defmodule AshCmsUtils.Fixtures.Good.Note do
  @moduledoc false
  use Ash.Resource,
    domain: AshCmsUtils.Fixtures.Good,
    data_layer: Ash.DataLayer.Ets,
    authorizers: [Ash.Policy.Authorizer]

  attributes do
    uuid_primary_key(:id)
    attribute(:title, :string, allow_nil?: false, public?: true)
    attribute(:owner_id, :uuid, public?: true)
  end

  relationships do
    belongs_to(:parent, __MODULE__, public?: true)
  end

  actions do
    defaults([:read, :destroy])

    create :create do
      accept([:title])
    end

    update :rename do
      accept([:title])
    end
  end

  policies do
    policy action_type(:read) do
      authorize_if(always())
    end

    policy action_type([:create, :update, :destroy]) do
      authorize_if(actor_present())
    end
  end
end

# A resource that only lives inside another: no domain, no policies.
defmodule AshCmsUtils.Fixtures.Good.Address do
  @moduledoc false
  use Ash.Resource, data_layer: :embedded

  attributes do
    attribute(:street, :string, public?: true)
  end
end

defmodule AshCmsUtils.Fixtures.Good do
  @moduledoc false
  use Ash.Domain, validate_config_inclusion?: false

  resources do
    resource AshCmsUtils.Fixtures.Good.Note do
      define(:create_note, action: :create)
      define(:list_notes, action: :read)
      define(:get_note, action: :read, get_by: [:id])
      define(:rename_note, action: :rename)
    end
  end
end
