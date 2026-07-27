# FeatBit OpenFeature Provider for Ruby Server

This gem is a thin OpenFeature wrapper over the FeatBit Ruby Server SDK. FeatBit owns synchronization, local evaluation, event processing, logging, and thread safety; this Provider converts OpenFeature contexts and results and connects lifecycle events.

## Requirements

- Ruby 3.4 or later (matching the official OpenFeature Ruby SDK)
- `openfeature-sdk` 0.6.x
- `featbit-server-sdk` 0.1.x

## Install

```ruby
gem "openfeature-sdk"
gem "featbit-server-sdk"
gem "featbit-openfeature-provider-server"
```

## Usage

```ruby
require "featbit-openfeature"

provider = FeatBit::OpenFeature::Provider.new(
  ENV.fetch("FEATBIT_ENV_SECRET"),
  streaming_url: "wss://app-eval.featbit.co",
  event_url: "https://app-eval.featbit.co"
)

OpenFeature::SDK.set_provider_and_wait(provider)
client = OpenFeature::SDK.build_client
context = OpenFeature::SDK::EvaluationContext.new(
  targeting_key: "user-123",
  name: "Ada",
  country: "cn"
)

details = client.fetch_boolean_details(
  flag_key: "new-checkout",
  default_value: false,
  evaluation_context: context
)

puts "value=#{details.value} variant=#{details.variant} reason=#{details.reason}"
OpenFeature::SDK.shutdown
```

The underlying `FeatBit::Client` is available as `provider.client` for FeatBit-specific operations.

## OpenFeature mapping

- `targeting_key` becomes the FeatBit user key; `name` is preserved and remaining fields become custom attributes.
- Boolean, string, number, integer, float, and object resolution methods are implemented.
- FeatBit variation IDs become OpenFeature `variant` values.
- Missing flags, missing targeting keys, client-not-ready, type mismatch, and general errors map to standard OpenFeature error codes.
- FeatBit status changes map to `PROVIDER_READY`, `PROVIDER_STALE`, and `PROVIDER_ERROR`.
- Flag updates emit `PROVIDER_CONFIGURATION_CHANGED` with `flags_changed`.
- OpenFeature tracking forwards numeric value and custom fields to FeatBit `track`.
- OpenFeature shutdown closes the underlying client and flushes pending events.

## Development

```sh
bundle install
bundle exec rspec
bundle exec rubocop
gem build featbit-openfeature-provider-server.gemspec
```

