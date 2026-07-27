# frozen_string_literal: true

require "spec_helper"

RSpec.describe FeatBit::OpenFeature::DetailsConverter do
  it "maps successful evaluation details including variant and metadata" do
    detail = FeatBit::EvaluationDetail.new(value: true, reason: "target match", variation_id: "v1", flag_name: "Flag")
    result = described_class.new.to_resolution(detail)
    expect(result.value).to be(true)
    expect(result.reason).to eq(OpenFeature::SDK::Provider::Reason::TARGETING_MATCH)
    expect(result.variant).to eq("v1")
    expect(result.error_code).to be_nil
    expect(result.flag_metadata).to eq("flagName" => "Flag")
  end

  it "maps FeatBit failures to OpenFeature error codes" do
    detail = FeatBit::EvaluationDetail.new(value: false, reason: "flag not found", error_kind: :flag_not_found)
    result = described_class.new.to_resolution(detail)
    expect(result.reason).to eq(OpenFeature::SDK::Provider::Reason::ERROR)
    expect(result.error_code).to eq(OpenFeature::SDK::Provider::ErrorCode::FLAG_NOT_FOUND)
  end
end
