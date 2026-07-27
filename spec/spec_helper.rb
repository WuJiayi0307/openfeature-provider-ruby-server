# frozen_string_literal: true

require "featbit-openfeature"

RSpec.configure do |config|
  config.disable_monkey_patching!
  config.order = :random
  config.after { OpenFeature::SDK.shutdown }
end

def provider_flag(key: "flag", type: "string", value: "enabled", variation_id: "v1")
  {
    "id" => "flag-id", "key" => key, "name" => "Flag", "variationType" => type,
    "variations" => [{ "id" => variation_id, "value" => value }],
    "targetUsers" => [], "rules" => [], "isEnabled" => true,
    "disabledVariationId" => variation_id,
    "fallthrough" => { "variations" => [{ "id" => variation_id, "rollout" => [0, 1] }] },
    "isArchived" => false, "updatedAt" => "2026-01-01T00:00:00Z"
  }
end

def provider_bootstrap(*flags)
  { "messageType" => "data-sync", "data" => { "eventType" => "full", "featureFlags" => flags, "segments" => [] } }
end

def offline_provider(*flags)
  options = FeatBit::Options.new(offline: true, bootstrap: provider_bootstrap(*flags))
  FeatBit::OpenFeature::Provider.new(options: options)
end

def context(key = "user-1", **attributes)
  OpenFeature::SDK::EvaluationContext.new(targeting_key: key, **attributes)
end
