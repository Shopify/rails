# frozen_string_literal: true

require "cases/helper"
require "models/post"

module ActiveModel
  module Type
    class ModelTest < ActiveModel::TestCase
      class Comment
        include ActiveModel::Model
        include ActiveModel::Attributes

        attribute :post, :model, class_name: "Post"
      end

      setup do
        @type = Type::Model.new(class_name: "Post")
      end

      test "#cast returns a new model instance from the given hash" do
        model = @type.cast(title: "Greeting", body: "Hello!")

        assert_equal "Greeting", model.title
        assert_equal "Hello!", model.body
      end

      test "#cast does not share state with the given model instance" do
        model = Post.new(title: "Greeting")

        new_model = @type.cast(model)
        model.title = "Changed"

        assert_equal "Greeting", new_model.title
      end

      test "#cast returns a copy of the given model instance" do
        model = Post.new(title: "Greeting", body: "Hello!")

        new_model = @type.cast(model)

        assert_equal "Greeting", new_model.title
        assert_equal "Hello!", new_model.body

        assert_not_same model, new_model
      end

      test "#valid_value? returns true if the value is an object of the same class as the type" do
        model = Post.new(title: "Greeting", body: "Hello!")

        assert @type.valid_value?(model)
      end

      test "#valid_value? returns true if the value is a hash that contains only supported keys" do
        model_hash = { title: "Greeting", body: "Hello!" }

        assert @type.valid_value?(model_hash)
      end

      test "#valid_value? returns true if the value is a hash that contains only required keys" do
        model_hash = { title: "Greeting" }

        assert @type.valid_value?(model_hash)
      end

      test "#valid_value? returns true if the value is a hash that contains only aliased required keys" do
        model_hash = { name: "Greeting" }

        assert @type.valid_value?(model_hash)
      end

      test "#valid_value? returns false if value is a hash but with not-supported keys" do
        model_hash = { title: "Greeting", body: "Hello!", what_am_i: "I'm not supposed to be here" }

        assert_not @type.valid_value?(model_hash)
      end

      test "valid_value? returns false if value is neither a hash or an object of the type class" do
        assert_not @type.valid_value?("Just a string")
      end

      test "#serialize serializes object as values_for_database" do
        model = Post.new(title: "Greeting", body: "Hello!")
        expected = "Hello! Post; serialized"
        serializer = Minitest::Mock.new
        type = Type::Model.new(class_name: "Post", serializer: serializer)

        serializer.expect(:encode, expected, [model.attributes])

        serialized = type.serialize(model)
        assert_equal(expected, serialized)
      end

      test "#serialize casts a Hash before serializing" do
        assert_equal @type.serialize(Post.new(title: "Greeting")), @type.serialize(title: "Greeting")
      end

      test "#deserialize ignores keys that are not attributes of the type class" do
        type = Type::Model.new(class_name: "Post", serializer: ActiveSupport::JSON)

        model = type.deserialize(%({"title":"Greeting","removed":"Hello!"}))

        assert_equal "Greeting", model.title
      end

      test "#deserialize returns nil for a blank or invalid value" do
        type = Type::Model.new(class_name: "Post", serializer: ActiveSupport::JSON)

        assert_nil type.deserialize("")
        assert_nil type.deserialize("not JSON")
      end

      test "#deserialize deserializes attributes set and instantiates an object of the type class" do
        serialized = "Hello! Post; serialized"
        attributes_set = { "title" => "Greeting", "body" => "Hello!"  }
        serializer = Minitest::Mock.new
        type = Type::Model.new(class_name: "Post", serializer: serializer)

        serializer.expect(:decode, attributes_set, [serialized])
        model = type.deserialize(serialized)

        assert_equal "Greeting", model.title
        assert_equal "Hello!", model.body
      end

      test "#serializable? returns true if value of the same class as the type" do
        assert @type.serializable?(Post.new)
      end

      test "#serializable? returns false if value is not of the same class as the type" do
        assert_not @type.serializable?("i'm not a post")
      end

      test "#changed_in_place? returns false if object attributes are the same" do
        serialized_old_post = @type.serialize(Post.new(title: "Greeting"))

        assert_not @type.changed_in_place?(serialized_old_post, Post.new(title: "Greeting"))
      end

      test "#changed_in_place? returns true if object attributes are not the same" do
        serialized_old_post = @type.serialize(Post.new(title: "Greeting"))

        assert @type.changed_in_place?(serialized_old_post, Post.new(title: "About me"))
      end

      test "#changed_in_place? returns false if nested model attributes are the same" do
        type = Type::Model.new(class_name: Comment.name)
        serialized_old_comment = type.serialize(Comment.new(post: { title: "Greeting" }))

        assert_not type.changed_in_place?(serialized_old_comment, type.deserialize(serialized_old_comment))
      end

      test "#changed_in_place? returns true if nested model attributes are not the same" do
        type = Type::Model.new(class_name: Comment.name)
        comment = Comment.new(post: { title: "Greeting" })
        serialized_old_comment = type.serialize(comment)

        comment.post.title = "About me"

        assert type.changed_in_place?(serialized_old_comment, comment)
      end

      test "#changed_in_place? compares serialized values decoded by the serializer" do
        type = Type::Model.new(class_name: "Post", serializer: ActiveSupport::JSON)

        assert_not type.changed_in_place?(%({ "body": null, "title": "Greeting" }), Post.new(title: "Greeting"))
      end

      test "#changed_in_place? returns true if the value changed from a model to nil" do
        assert @type.changed_in_place?(@type.serialize(Post.new(title: "Greeting")), nil)
      end

      test "#changed_in_place? returns true if the value changed from nil to a model" do
        assert @type.changed_in_place?(nil, Post.new(title: "Greeting"))
      end

      test "#changed_in_place? returns false if the value is nil and was nil" do
        assert_not @type.changed_in_place?(nil, nil)
      end

      test "#mutable? returns true" do
        assert_predicate @type, :mutable?
      end
    end
  end
end
