# frozen_string_literal: true

require "spec_helper"

RSpec.describe FeatBit::OpenFeature::Provider do
  it "exposes metadata and the underlying client" do
    provider = offline_provider(provider_flag)
    expect(provider.metadata.name).to eq("featbit-openfeature-provider-ruby-server")
    expect(provider.client).to be_a(FeatBit::Client)
  end

  it "implements every typed OpenFeature resolution method" do
    provider = offline_provider(
      provider_flag(key: "bool", type: "boolean", value: "true"),
      provider_flag(key: "string", type: "string", value: "hello"),
      provider_flag(key: "number", type: "number", value: "12.5"),
      provider_flag(key: "object", type: "json", value: '{"enabled":true}')
    )
    expect(provider.fetch_boolean_value(flag_key: "bool", default_value: false, evaluation_context: context).value).to be(true)
    expect(provider.fetch_string_value(flag_key: "string", default_value: "x", evaluation_context: context).value).to eq("hello")
    expect(provider.fetch_number_value(flag_key: "number", default_value: 0, evaluation_context: context).value).to eq(12.5)
    expect(provider.fetch_integer_value(flag_key: "number", default_value: 0, evaluation_context: context).value).to eq(12)
    expect(provider.fetch_float_value(flag_key: "number", default_value: 0.0, evaluation_context: context).value).to eq(12.5)
    expect(provider.fetch_object_value(flag_key: "object", default_value: {}, evaluation_context: context).value).to eq("enabled" => true)
  end

  it "returns TARGETING_KEY_MISSING when no context is provided" do
    result = offline_provider(provider_flag).fetch_string_value(flag_key: "flag", default_value: "fallback")
    expect(result.value).to eq("fallback")
    expect(result.error_code).to eq(OpenFeature::SDK::Provider::ErrorCode::TARGETING_KEY_MISSING)
  end

  it "returns TYPE_MISMATCH and the default value" do
    result = offline_provider(provider_flag(type: "boolean", value: "true")).fetch_string_value(
      flag_key: "flag", default_value: "fallback", evaluation_context: context
    )
    expect(result.value).to eq("fallback")
    expect(result.error_code).to eq(OpenFeature::SDK::Provider::ErrorCode::TYPE_MISMATCH)
  end

  it "integrates through the official OpenFeature client" do
    provider = offline_provider(provider_flag(type: "boolean", value: "true", variation_id: "enabled-id"))
    OpenFeature::SDK.set_provider_and_wait(provider)
    client = OpenFeature::SDK.build_client
    details = client.fetch_boolean_details(flag_key: "flag", default_value: false, evaluation_context: context)
    expect(details.value).to be(true)
    expect(details.variant).to eq("enabled-id")
    expect(client.provider_status).to eq(OpenFeature::SDK::ProviderState::READY)
  end

  it "maps an unready provider init to PROVIDER_NOT_READY" do
    options = FeatBit::Options.new(offline: true, start_wait: 0.01)
    provider = described_class.new(options: options)
    expect { OpenFeature::SDK.set_provider_and_wait(provider) }.to raise_error(OpenFeature::SDK::ProviderInitializationError) do |error|
      expect(error.error_code).to eq(OpenFeature::SDK::Provider::ErrorCode::PROVIDER_NOT_READY)
    end
  end

  it "forwards OpenFeature tracking details to the FeatBit client" do
    status = FeatBit::StatusProvider.new(FeatBit::Status::READY)
    options = FeatBit::Options.new(offline: true)
    client = instance_double(FeatBit::Client, initialized?: true, status_provider: status, options: options, close: true)
    allow(client).to receive(:add_flag_change_listener).and_return(1)
    allow(client).to receive(:remove_flag_change_listener).and_return(true)
    expect(client).to receive(:track).with(
      an_instance_of(FeatBit::User), "purchase", 42.0, properties: { "currency" => "CNY" }
    ).and_return(true)
    provider = described_class.new(client: client)
    details = OpenFeature::SDK::TrackingEventDetails.new(value: 42.0, currency: "CNY")
    expect(provider.track("purchase", evaluation_context: context, tracking_event_details: details)).to be(true)
  end

  it "emits configuration change events from the FeatBit listener" do
    provider = offline_provider(provider_flag)
    events = Queue.new
    OpenFeature::SDK.add_handler(OpenFeature::SDK::ProviderEvent::PROVIDER_CONFIGURATION_CHANGED, ->(details) { events << details })
    OpenFeature::SDK.set_provider_and_wait(provider)
    provider.client.send(:broadcast_flag_change, "flag")
    expect(events.pop[:flags_changed]).to eq(["flag"])
  end

  it "maps FeatBit connection status to OpenFeature provider events" do
    provider = offline_provider(provider_flag)
    stale_events = Queue.new
    ready_events = Queue.new
    OpenFeature::SDK.add_handler(OpenFeature::SDK::ProviderEvent::PROVIDER_STALE, ->(details) { stale_events << details })
    OpenFeature::SDK.add_handler(OpenFeature::SDK::ProviderEvent::PROVIDER_READY, ->(details) { ready_events << details })
    OpenFeature::SDK.set_provider_and_wait(provider)

    provider.client.status_provider.update(FeatBit::Status::INTERRUPTED, message: "connection lost")
    expect(stale_events.pop[:message]).to eq("connection lost")
    provider.client.status_provider.update(FeatBit::Status::READY)
    expect(ready_events.pop).to be_a(Hash)
  end

  it "never raises from resolution and shutdown boundaries" do
    broken_client = Object.new
    def broken_client.initialized? = true
    def broken_client.variation_detail(*) = raise("boom")
    def broken_client.close = raise("boom")
    provider = described_class.new(client: broken_client)
    result = provider.fetch_boolean_value(flag_key: "flag", default_value: false, evaluation_context: context)
    expect(result.value).to be(false)
    expect(result.error_code).to eq(OpenFeature::SDK::Provider::ErrorCode::GENERAL)
    expect { provider.shutdown }.not_to raise_error
  end

  it "makes shutdown thread-safe and idempotent" do
    status = FeatBit::StatusProvider.new(FeatBit::Status::READY)
    options = FeatBit::Options.new(offline: true)
    client = instance_double(FeatBit::Client, initialized?: true, status_provider: status, options: options)
    allow(client).to receive(:add_flag_change_listener).and_return(1)
    allow(client).to receive(:remove_flag_change_listener).and_return(true)
    allow(client).to receive(:close).and_return(true)
    provider = described_class.new(client: client)
    provider.init

    results = 10.times.map { Thread.new { provider.shutdown } }.map(&:value)

    expect(results).to all(be(true))
    expect(client).to have_received(:close).once
    expect(client).to have_received(:remove_flag_change_listener).once
  end
end
