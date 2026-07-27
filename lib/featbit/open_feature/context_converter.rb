# frozen_string_literal: true

module FeatBit
  module OpenFeature
    class ContextConverter
      RESERVED_KEYS = %w[targeting_key targetingKey key keyId name].freeze

      def to_user(context)
        return FeatBit::User.new("") unless context

        fields = context.respond_to?(:fields) ? context.fields : {}
        targeting_key = context.respond_to?(:targeting_key) ? context.targeting_key : nil
        targeting_key ||= field(fields, "targetingKey") || field(fields, "key") || field(fields, "keyId")
        name = field(fields, "name")
        custom = fields.each_with_object({}) do |(key, value), result|
          result[key.to_s] = value unless RESERVED_KEYS.include?(key.to_s)
        end
        FeatBit::User.new(targeting_key, name: name, custom: custom)
      rescue StandardError
        FeatBit::User.new("")
      end

      private

      def field(fields, key)
        fields[key] || fields[key.to_sym]
      end
    end
  end
end
