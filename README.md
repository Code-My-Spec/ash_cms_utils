# AshCmsUtils

client_utils for Ash apps. An Ash app CodeMySpec generates lists this one
dependency of ours; [client_utils](https://hex.pm/packages/client_utils) comes
with it (the test formatters, `client_utils.sarif`, the enforcer, the
structure check, hosting, `ci.just` and `loop.just`), and this adds what reads
the app as Ash: its domains, resources, actions and policies, through
`Ash.Domain.Info`, `Ash.Resource.Info` and `Ash.Policy.Info`.

## Installation

```elixir
def deps do
  [{:ash_cms_utils, "~> 0.1"}]
end
```

In place of `client_utils`, not beside it. Tested with ash 3.40 and spark 2.7
on Elixir 1.18 and 1.20.

## Checks

    mix ash_cms_utils.check
    mix ash_cms_utils.check --format sarif [--output check.sarif]
    mix ash_cms_utils.check --web MyAppWeb

Exits 1 when a rule at level `error` is broken; warnings are reported and do
not fail. `--format sarif` writes SARIF 2.1.0 (one result per finding, with
file and line), `--format json` the findings as a list. The web layer is the
modules under `<App>Web` unless `--web` names another.

| Rule | Level | Holds |
| ---- | ----- | ----- |
| `ash_domains` | error | Every domain is in `config :<app>, ash_domains:`, and every entry there is a domain. |
| `resource_domain` | error | Every resource that is not embedded is listed by a domain. |
| `authorizer` | error | Every resource that is not embedded has `authorizers: [Ash.Policy.Authorizer]`. |
| `unpoliced_action` | error | Every action of such a resource has a policy that can apply to it (with none, Ash forbids it to everyone). |
| `web_bypasses_domain` | error | Web modules never call `Ash.read/create/update/destroy/...` or a repo; they call the domain's code interface. |
| `authorize_false_in_web` | error | No web module passes `authorize?: false`. |
| `open_write` | warning | No create, update or destroy is authorized by a policy that starts with `authorize_if always()`. |
| `accept_all` | warning | No action accepts every public attribute (`accept :*`, `default_accept :*`, `defaults [create: :*]`). |
| `interface_call_without_actor` | warning | A web module's code interface call passes `actor:`. |

Ash itself warns when a domain is missing from the config or a resource's
domain does not list it, and `mix compile --warnings-as-errors` fails on that;
the first two rules hold also where a module turns those warnings off.

Which policies can apply to an action is read from the conditions alone:
`action_type/1`, `action/1` and `always()`/`never()` are decided from the
action, and any other check (on the actor, say) is taken to possibly apply.
The web rules read the web modules' compiled code (their debug info), with
aliases, imports and pipes resolved; a call whose options are a variable is
not reported as missing an actor, because what it passes cannot be read.

## Listing

    mix ash_cms_utils.info [--output .code_my_spec/ash.json]

The domains (with whether the config lists them) and every resource: domain,
file, data layer, table, authorizers, attributes, relationships, actions and
policies. Each action has what it accepts, its arguments, the code interface
functions that run it (`"interfaces"`) and the policies that can apply to it
(`"policies"`, indexes into the resource's `"policies"`, each described as Ash
describes it).

## Just recipes

`priv/ash.just` has `static`: client_utils' static checks (its `ci.just`),
then `ash-static`, which runs `mix ash.codegen --check` and
`mix ash_cms_utils.check --format sarif`, each leaving SARIF evidence in
`.code_my_spec/evidence` as client_utils' checks do. Import it before
`ci.just`, so its `static` is the one `ci`, `retry` and `certify` run:

    set allow-duplicate-recipes
    import? 'loop.just'
    import? 'deps/ash_cms_utils/priv/ash.just'
    import? 'deps/client_utils/priv/ci.just'

The recipes the loop and CI call in a fresh checkout, before `mix deps.get`
(`copy-setup`, which for Ash runs `mix ash.setup`, and `ci`), stay in the
project's justfile: no file under `deps/` exists yet when they run.

## Not here yet

Helpers for running an Ash app in the browser preview (Popcorn and PGlite)
belong in this library too, under `lib/ash_cms_utils/browser/`, once what Ash
needs there has settled.

## License

Apache 2.0
