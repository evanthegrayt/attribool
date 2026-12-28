# frozen_string_literal: true

require_relative "test_helper"

class AttriboolTest < Test::Unit::TestCase
  def setup
    @person = TestHelper::Person.new
  end

  def test_bool_reader_method_name_exceptions
    assert_raise(ArgumentError) do
      TestHelper::Person.bool_reader :t1, :t2, method_name: :will_raise
    end
    assert_nothing_raised { TestHelper::Person.bool_reader :t3, :t4 }
    assert_nothing_raised do
      TestHelper::Person.bool_reader :t5, :t6, method_name: ->(v) { "#{v}?" }
    end
  end

  def test_bool_reader
    @person.hair = nil
    refute(@person.hair?)
    assert_equal(false, @person.hair?)
    @person.hair = "brown"
    assert(@person.hair?)
    assert_equal(true, @person.hair?)
  end

  def test_bool_reader_with_method
    @person.name = nil
    refute(@person.named?)
    assert_equal(false, @person.named?)
    @person.name = "John Smith"
    assert(@person.named?)
    assert_equal(true, @person.named?)
    assert_equal("John Smith", @person.name)
  end

  def test_bool_reader_with_condition
    @person.age = 17
    refute(@person.adult?)
    assert_equal(false, @person.adult?)
    @person.age = 18
    assert(@person.adult?)
    assert_equal(true, @person.adult?)
    refute(@person.common_name?)
    @person.name = "John Smith"
    assert(@person.common_name?)
  end

  def test_bool_writer
    assert_nil(@person.living)
    @person.living = "truthy"
    assert_equal(true, @person.instance_variable_get(:@living))
  end

  def test_bool_writer_with_nil_false
    assert_raise(TypeError) { @person.homeowner? }
    @person.homeowner = true
    assert_nothing_raised { @person.homeowner? }
  end

  def test_bool_writer_with_strict
    assert_raise(ArgumentError) { @person.tall = "truthy" }
    assert_nothing_raised { @person.tall = true }
  end

  def test_bool_accessor
    refute(@person.male?)
    @person.male = "truthy"
    assert_equal(true, @person.instance_variable_get(:@male))
    assert(@person.male?)
  end

  def test_bool_accessor_defaults_are_per_attribute_and_per_instance
    person = Class.new do
      extend Attribool

      bool_accessor :living, "active", default: true
    end

    first = person.new
    assert_true(first.living?)
    first.living = false
    assert_false(first.living?)
    assert_true(first.active?)
    assert_true(person.new.living?)
  end

  def test_bool_writer_defaults_are_visible_to_attr_reader
    person = Class.new do
      extend Attribool

      attr_reader :living, :active, :retired
      bool_writer :living, default: "truthy"
      bool_writer :active, default: false
      bool_writer :retired, default: nil
    end.new

    assert_true(person.living)
    assert_false(person.active)
    assert_false(person.retired)
    person.active = true
    assert_true(person.active)
  end

  def test_strict_writer_validates_the_default_and_later_assignments
    person = Class.new do
      extend Attribool

      attr_reader :living
      bool_writer :living, strict: true, default: true
    end

    assert_raise(ArgumentError) { person.bool_writer :active, strict: true, default: 1 }
    assert_raise(ArgumentError) { person.new.living = nil }
    assert_true(person.new.living)
  end

  def test_constructor_can_read_and_override_defaults
    person = Class.new do
      extend Attribool

      bool_accessor :living, default: true

      def initialize(name, living:)
        yield name, living?
        self.living = living
      end
    end

    observed = nil
    instance = person.new("Jane", living: false) { |*args| observed = args }
    assert_equal(["Jane", true], observed)
    assert_false(instance.living?)
  end

  def test_subclass_can_override_a_default
    parent = Class.new do
      extend Attribool

      bool_accessor :living, :active, default: true
    end
    child = Class.new(parent) do
      bool_accessor :living, default: false

      def initialize
        self.active = false
        super
      end
    end

    instance = child.new
    assert_false(instance.living?)
    assert_false(instance.active?)
    assert_true(parent.new.living?)
  end
end
