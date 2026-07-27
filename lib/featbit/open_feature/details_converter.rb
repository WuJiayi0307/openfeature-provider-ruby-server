# frozen_string_literal: true

module FeatBit
  module OpenFeature
    class DetailsConverter
      REASON_MAP = {
        "flag off" => ::OpenFeature::SDK::Provider::Reason::DISABLED,
        "target match" => ::OpenFeature::SDK::Provider::Reason::TARGETING_MATCH,
        "rule match" => ::OpenFeature::SDK::Provider::Reason::TARGETING_MATCH,
        "fall through all rules" => ::OpenFeature::SDK::Provider::Reason::DEFAULT,
        "client not ready" => ::OpenFeature::SDK::Provider::Reason::ERROR,
        "flag not found" => ::OpenFeature::SDK::Provider::Reason::ERROR,
        "user not specified" => ::OpenFeature::SDK::Provider::Reason::ERROR,
        "wrong type" => ::OpenFeature::SDK::Provider::Reason::ERROR,
        "error in evaluation" => ::OpenFeature::SDK::Provider::Reason::ERROR
      }.freeze

      ERROR_MAP = {
        client_not_ready: ::OpenFeature::SDK::Provider::ErrorCode::PROVIDER_NOT_READY,
        flag_not_found: ::OpenFeature::SDK::Provider::ErrorCode::FLAG_NOT_FOUND,
        user_not_specified: ::OpenFeature::SDK::Provider::ErrorCode::TARGETING_KEY_MISSING,
        wrong_type: ::OpenFeature::SDK::Provider::ErrorCode::TYPE_MISMATCH,
        error: ::OpenFeature::SDK::Provider::ErrorCode::GENERAL
      }.freeze

      def to_resolution(detail, default_value: nil)
        ::OpenFeature::SDK::Provider::ResolutionDetails.new(
          value: detail.value.nil? && !default_value.nil? ? default_value : detail.value,
          reason: REASON_MAP.fetch(detail.reason, ::OpenFeature::SDK::Provider::Reason::UNKNOWN),
          variant: detail.variation_id,
          error_code: ERROR_MAP[detail.error_kind],
          error_message: detail.error_message,
          flag_metadata: metadata(detail)
        )
      rescue StandardError => e
        ::OpenFeature::SDK::Provider::ResolutionDetails.new(
          value: default_value,
          reason: ::OpenFeature::SDK::Provider::Reason::ERROR,
          error_code: ::OpenFeature::SDK::Provider::ErrorCode::GENERAL,
          error_message: e.message
        )
      end

      private

      def metadata(detail)
        { "flagName" => detail.flag_name }.compact.freeze
      end
    end
  end
end
