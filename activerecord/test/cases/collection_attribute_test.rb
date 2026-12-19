# frozen_string_literal: true

require "cases/helper"

class CollectionAttributeTest < ActiveRecord::TestCase
  self.use_transactional_tests = false

  class CollectionDataTypeOnText < ActiveRecord::Base
    attribute :integers, :collection, element_type: :integer
  end

  class CollectionDataTypeOnJson < ActiveRecord::Base
    attribute :integers, :collection, element_type: :integer
  end

  class CollectionOfTextDataTypeOnText < ActiveRecord::Base
    self.table_name = CollectionDataTypeOnText.table_name

    attribute :integers, :collection, element_type: :text
  end

  class CollectionOfJsonDataTypeOnText < ActiveRecord::Base
    self.table_name = CollectionDataTypeOnText.table_name

    attribute :integers, :collection, element_type: :json
  end

  setup do
    @connection = ActiveRecord::Base.lease_connection
    @connection.create_table(CollectionDataTypeOnText.table_name, force: true) { |t| t.text :integers }
    @connection.create_table(CollectionDataTypeOnJson.table_name, force: true) { |t| t.json :integers }
  end

  teardown do
    @connection.drop_table CollectionDataTypeOnText.table_name, if_exists: true
    @connection.drop_table CollectionDataTypeOnJson.table_name, if_exists: true
    CollectionDataTypeOnText.reset_column_information
    CollectionDataTypeOnJson.reset_column_information
  end

  test "writes :collection attribute instance to text column" do
    integers = ["1", "2", "3"]
    record = CollectionDataTypeOnText.create!(integers: integers)

    assert_equal integers.map(&:to_i), record.integers
  end

  test "writes :collection attribute instance to json column" do
    integers = ["1", "2", "3"]
    record = CollectionDataTypeOnJson.create!(integers: integers)

    assert_equal integers.map(&:to_i), record.integers
  end

  test "reads nil :collection attribute instance from text column" do
    record = CollectionDataTypeOnText.create!(integers: nil)
    record.reload

    assert_empty record.integers
  end

  test "reads nil :collection attribute instance from json column" do
    record = CollectionDataTypeOnJson.create!(integers: nil)
    record.reload

    assert_empty record.integers
  end

  test "reads NULL text column as an empty :collection attribute" do
    insert_raw_integers CollectionDataTypeOnText, nil

    assert_equal [], CollectionDataTypeOnText.last.integers
  end

  test "reads JSON null from json column as an empty :collection attribute" do
    insert_raw_integers CollectionDataTypeOnJson, "null"

    assert_equal [], CollectionDataTypeOnJson.last.integers
  end

  test "reads a JSON scalar from json column as a single element :collection attribute" do
    insert_raw_integers CollectionDataTypeOnJson, "1"

    assert_equal [1], CollectionDataTypeOnJson.last.integers
  end

  test "saves a record read from a NULL text column" do
    insert_raw_integers CollectionDataTypeOnText, nil
    record = CollectionDataTypeOnText.last

    assert_equal [], record.integers
    assert_not_predicate record, :changed?
    assert_nothing_raised { record.save! }
  end

  test "queries a :collection attribute by an array value" do
    record = CollectionDataTypeOnText.create!(integers: [1, 2, 3])
    CollectionDataTypeOnText.create!(integers: [4])

    assert_equal [record], CollectionDataTypeOnText.where(integers: [1, 2, 3]).to_a
  end

  test "resolves :element_type from the Active Record type registry" do
    record = CollectionOfTextDataTypeOnText.create!(integers: ["one", "two"])
    record.reload

    assert_equal ["one", "two"], record.integers
  end

  test "reads a JSON object from text column as a single element :collection attribute" do
    insert_raw_integers CollectionOfJsonDataTypeOnText, '{"a":1}'

    assert_equal [{ "a" => 1 }], CollectionOfJsonDataTypeOnText.last.integers
  end

  test "writes a non-Array value as a single element :collection attribute" do
    record = CollectionDataTypeOnText.create!(integers: "1")

    assert_equal [1], record.integers
    assert_equal [1], record.reload.integers
  end

  test "writes a Hash as a single element :collection attribute" do
    record = CollectionOfJsonDataTypeOnText.create!(integers: { "a" => 1 })

    assert_equal [{ "a" => 1 }], record.integers
    assert_equal [{ "a" => 1 }], record.reload.integers
  end

  private
    def insert_raw_integers(model, value)
      table = @connection.quote_table_name(model.table_name)

      @connection.insert("INSERT INTO #{table} (integers) VALUES (#{@connection.quote(value)})")
    end
end
