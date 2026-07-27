# frozen_string_literal: true

require_relative "lib/featbit/open_feature/version"

Gem::Specification.new do |spec|
  spec.name = "featbit-openfeature-provider-server"
  spec.version = FeatBit::OpenFeature::VERSION
  spec.authors = ["FeatBit"]
  spec.email = ["contact@featbit.co"]
  spec.summary = "FeatBit OpenFeature Provider for Ruby server applications"
  spec.description = "OpenFeature Ruby provider backed by the FeatBit Ruby Server SDK."
  spec.homepage = "https://github.com/featbit/openfeature-provider-ruby-server"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 3.4"
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.files = Dir.glob("{lib}/**/*") + %w[README.md LICENSE CHANGELOG.md]
  spec.require_paths = ["lib"]
  spec.add_dependency "featbit-server-sdk", "~> 0.1"
  spec.add_dependency "openfeature-sdk", "~> 0.6"
end
