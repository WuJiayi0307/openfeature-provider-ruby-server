# frozen_string_literal: true

module FeatBit
  module OpenFeature
    class Provider
      include ::OpenFeature::SDK::Provider::EventEmitter

      NUMERIC_TYPES = %i[number integer float].freeze
      NAME = "featbit-openfeature-provider-ruby-server"

      attr_reader :metadata, :client

      def initialize(env_secret = nil, options: nil, client: nil, **option_values)
        @client = client || FeatBit::Client.new(options || FeatBit::Options.new(env_secret: env_secret, **option_values))
        @context_converter = ContextConverter.new
        @details_converter = DetailsConverter.new
        @metadata = ::OpenFeature::SDK::Provider::ProviderMetadata.new(name: NAME).freeze
        @listener_ids = []
        @shutdown_mutex = Mutex.new
        @shutdown = false
        @shutdown_result = nil
      end

      def init(_evaluation_context = nil)
        attach_client_listeners
        return true if client.initialized?

        ready = client.status_provider.wait_until_ready(client.options.start_wait)
        raise ProviderNotReadyError, client.status_provider.message || "FeatBit client is not ready" unless ready

        true
      end

      def shutdown
        @shutdown_mutex.synchronize do
          return @shutdown_result unless @shutdown_result.nil?

          @shutdown = true
          detached = detach_client_listeners
          closed = client.close != false
          @shutdown_result = detached && closed
        end
      rescue StandardError
        false
      end

      def fetch_boolean_value(flag_key:, default_value:, evaluation_context: nil)
        resolve_value(:boolean, flag_key, default_value, evaluation_context)
      end

      def fetch_string_value(flag_key:, default_value:, evaluation_context: nil)
        resolve_value(:string, flag_key, default_value, evaluation_context)
      end

      def fetch_number_value(flag_key:, default_value:, evaluation_context: nil)
        resolve_value(:number, flag_key, default_value, evaluation_context)
      end

      def fetch_integer_value(flag_key:, default_value:, evaluation_context: nil)
        resolve_value(:integer, flag_key, default_value, evaluation_context)
      end

      def fetch_float_value(flag_key:, default_value:, evaluation_context: nil)
        resolve_value(:float, flag_key, default_value, evaluation_context)
      end

      def fetch_object_value(flag_key:, default_value:, evaluation_context: nil)
        resolve_value(:object, flag_key, default_value, evaluation_context)
      end

      def track(tracking_event_name, evaluation_context:, tracking_event_details:)
        user = @context_converter.to_user(evaluation_context)
        value = tracking_event_details&.value || 1.0
        fields = tracking_event_details&.fields || {}
        client.track(user, tracking_event_name, value, properties: fields)
      rescue StandardError
        false
      end

      private

      def resolve_value(type, flag_key, default_value, evaluation_context)
        user = @context_converter.to_user(evaluation_context)
        unless user.valid?
          return ::OpenFeature::SDK::Provider::ResolutionDetails.new(
            value: default_value,
            reason: ::OpenFeature::SDK::Provider::Reason::ERROR,
            error_code: ::OpenFeature::SDK::Provider::ErrorCode::TARGETING_KEY_MISSING
          )
        end

        detail = client.variation_detail(flag_key, user, default_value)
        resolution = @details_converter.to_resolution(detail, default_value: default_value)
        return resolution if resolution.error_code
        return type_mismatch(default_value) unless value_matches?(type, resolution.value)

        resolution.value = resolution.value.to_i if type == :integer
        resolution.value = resolution.value.to_f if type == :float
        resolution
      rescue StandardError => e
        ::OpenFeature::SDK::Provider::ResolutionDetails.new(
          value: default_value,
          reason: ::OpenFeature::SDK::Provider::Reason::ERROR,
          error_code: ::OpenFeature::SDK::Provider::ErrorCode::GENERAL,
          error_message: e.message
        )
      end

      def value_matches?(type, value)
        case type
        when :boolean then [true, false].include?(value)
        when :string then value.is_a?(String)
        when *NUMERIC_TYPES then value.is_a?(Numeric) && !value.is_a?(Complex)
        when :object then value.is_a?(Hash) || value.is_a?(Array)
        else false
        end
      end

      def type_mismatch(default_value)
        ::OpenFeature::SDK::Provider::ResolutionDetails.new(
          value: default_value,
          reason: ::OpenFeature::SDK::Provider::Reason::ERROR,
          error_code: ::OpenFeature::SDK::Provider::ErrorCode::TYPE_MISMATCH
        )
      end

      def attach_client_listeners
        return unless @listener_ids.empty?

        @listener_ids << [:status, client.status_provider.add_listener(method(:status_changed))]
        @listener_ids << [:flag, client.add_flag_change_listener(method(:flag_changed))]
      end

      def detach_client_listeners
        success = true
        @listener_ids.each do |kind, id|
          kind == :status ? client.status_provider.remove_listener(id) : client.remove_flag_change_listener(id)
        rescue StandardError
          success = false
        end
        @listener_ids.clear
        success
      end

      def status_changed(status, message)
        return unless configuration_attached?

        case status
        when FeatBit::Status::READY
          emit_event(::OpenFeature::SDK::ProviderEvent::PROVIDER_READY)
        when FeatBit::Status::INTERRUPTED
          emit_event(::OpenFeature::SDK::ProviderEvent::PROVIDER_STALE, message: message)
        when FeatBit::Status::FAILED
          emit_event(
            ::OpenFeature::SDK::ProviderEvent::PROVIDER_ERROR,
            message: message,
            error_code: ::OpenFeature::SDK::Provider::ErrorCode::GENERAL
          )
        end
      rescue StandardError
        nil
      end

      def flag_changed(flag_key)
        return unless configuration_attached?

        emit_event(::OpenFeature::SDK::ProviderEvent::PROVIDER_CONFIGURATION_CHANGED, flags_changed: [flag_key])
      rescue StandardError
        nil
      end
    end

    class ProviderNotReadyError < StandardError
      def error_code
        ::OpenFeature::SDK::Provider::ErrorCode::PROVIDER_NOT_READY
      end
    end
  end
end
