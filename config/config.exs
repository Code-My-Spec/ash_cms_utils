import Config

# For the fixture resources the tests compile (test/support/fixtures). An app
# that depends on this library reads none of it.
if config_env() == :test do
  config :ash, default_string_length_count: :codepoints
  config :logger, level: :warning
end
