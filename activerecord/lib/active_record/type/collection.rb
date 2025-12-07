# frozen_string_literal: true

module ActiveRecord
  module Type
    class Collection < ActiveModel::Type::Collection # :nodoc:
      private
        def lookup_element_type(...)
          ActiveRecord::Type.lookup(...)
        end
    end
  end
end
