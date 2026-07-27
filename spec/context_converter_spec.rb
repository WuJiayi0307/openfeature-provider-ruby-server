# frozen_string_literal: true

require "spec_helper"

RSpec.describe FeatBit::OpenFeature::ContextConverter do
  it "converts targeting key, name and custom attributes" do
    user = described_class.new.to_user(context("user-1", name: "Ada", country: "cn", plan: "pro"))
    expect(user.key).to eq("user-1")
    expect(user.name).to eq("Ada")
    expect(user["country"]).to eq("cn")
    expect(user["plan"]).to eq("pro")
  end

  it "creates an invalid user instead of raising for missing context" do
    expect { described_class.new.to_user(nil) }.not_to raise_error
    expect(described_class.new.to_user(nil)).not_to be_valid
  end
end
