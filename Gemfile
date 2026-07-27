# frozen_string_literal: true

source "https://rubygems.org"

gemspec

if File.directory?(File.expand_path("../featbit-ruby-sdk", __dir__))
  gem "featbit-server-sdk", path: "../featbit-ruby-sdk"
else
  gem "featbit-server-sdk", git: "https://github.com/WuJiayi0307/featbit-ruby-sdk.git", branch: "main"
end

if File.directory?(File.expand_path("../openfeature-ruby-sdk", __dir__))
  gem "openfeature-sdk", path: "../openfeature-ruby-sdk"
else
  gem "openfeature-sdk", "~> 0.6"
end
gem "rake", "~> 13.2"
gem "rspec", "~> 3.13"
gem "rubocop", "~> 1.75", require: false
