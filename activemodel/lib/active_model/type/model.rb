# frozen_string_literal: true

module ActiveModel
  module Type
    class Model < Value # :nodoc:
      module NullSerializer
        extend self

        def encode(value)
          value
        end

        def decode(value)
          value
        end
      end

      def initialize(**args)
        @class_name = args.delete(:class_name)
        @serializer = args.delete(:serializer) || NullSerializer
        super
      end

      def changed_in_place?(raw_old_value, value)
        if value.nil?
          !raw_old_value.nil?
        elsif raw_old_value.nil?
          true
        else
          decode(raw_old_value) != decode(serialize(value))
        end
      end

      def valid_value?(value)
        case value
        when Hash
          valid_hash?(value)
        when klass
          true
        else
          false
        end
      end

      def type
        :model
      end

      def serializable?(value)
        value.is_a?(klass)
      end

      def serialize(value)
        case value
        when nil
          nil
        when klass
          serializer.encode(value.attributes_for_database)
        else
          serialize(cast(value))
        end
      end

      def deserialize(value)
        case attributes = decode(value)
        when Hash
          klass.new(attributes.stringify_keys.slice(*klass.attribute_names))
        end
      end

      def mutable? # :nodoc:
        true
      end

      private
        attr_reader :serializer

        def decode(value)
          if value.nil?
            nil
          else
            serializer.decode(value) rescue nil
          end
        end

        def valid_hash?(value)
          value = value.transform_keys { |key| klass.attribute_alias(key) || key }

          value.keys.map(&:to_s).difference(klass.attribute_names).none?
        end

        def klass
          @_model_type_class ||= @class_name.constantize
        end

        def cast_value(value)
          case value
          when klass
            value.dup
          when Hash
            klass.new(value)
          else
            klass.new(value.attributes)
          end
        end
    end
  end
end
