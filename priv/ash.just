# The Ash recipes. A project's justfile takes them before client_utils' (of two
# imports defining one recipe, the first wins):
#
#     set allow-duplicate-recipes
#     import? 'loop.just'
#     import? 'deps/ash_cms_utils/priv/ash.just'
#     import? 'deps/client_utils/priv/ci.just'
#
# They exist once `mix deps.get` has run, so the recipes the loop or CI call
# in a fresh checkout (`copy-setup`, `ci`) stay in the project's justfile.
#
# `static` is client_utils' static checks, then Ash's own: ci.just's `ci` and
# `retry`, and its `certify`, run `static`, so these hold wherever those do.

ash_cms_deps := quote(env("MIX_DEPS_PATH", justfile_directory() / "deps"))

# client_utils' static checks (ci.just), then `ash-static`.
#
# The shared static checks, then Ash's: codegen in sync, and ash_cms_utils.check.
static *_loop_dir:
    #!/usr/bin/env bash
    set -euo pipefail
    export EVIDENCE_CORRELATION="${EVIDENCE_CORRELATION:-$(uuidgen | tr 'A-Z' 'a-z')}"
    MIX_DEPS_PATH={{ash_cms_deps}} just --justfile {{ash_cms_deps}}/client_utils/priv/ci.just --working-directory . static
    just ash-static

# `mix ash.codegen --check` fails when a resource changed and its migration or
# snapshot was not generated; `mix ash_cms_utils.check` holds the domains,
# resources, policies and web calls to their rules (warnings do not fail).
# Each leaves SARIF evidence in .code_my_spec/evidence, as client_utils' do.
#
# Ash's static checks: codegen in sync, and ash_cms_utils.check.
ash-static:
    #!/usr/bin/env bash
    set -euo pipefail
    export EVIDENCE_CORRELATION="${EVIDENCE_CORRELATION:-$(uuidgen | tr 'A-Z' 'a-z')}"
    evidence=(elixir {{ash_cms_deps}}/client_utils/priv/evidence.exs)
    MIX_ENV=test "${evidence[@]}" run ash-codegen -- mix ash.codegen --check
    MIX_ENV=test "${evidence[@]}" stamp ash-check .code_my_spec/evidence/ash_check.out -- mix ash_cms_utils.check --format sarif

# The app's domains, resources, actions, code interfaces and policies, as JSON.
ash-info:
    @MIX_ENV=test mix ash_cms_utils.info
