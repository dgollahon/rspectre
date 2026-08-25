# frozen_string_literal: true

module RSpectre
  class Linter
    SOURCE_FILES = {} # rubocop:disable Style/MutableConstant

    def self.example_group
      RSpec::Core::ExampleGroup
    end

    def self.register(selector, locations)
      location = locations.first

      file = File.realpath(location.path)
      line = location.lineno

      return unless file.to_s.start_with?(File.realpath(Dir.pwd))

      raw_node = node_map(file).find_method(selector, line)

      if raw_node
        node = RSpectre::Node.new(file: file, line: line, node: raw_node)
        TRACKER.register(self::TAG, node)
        if block_given?
          yield node
        else
          node
        end
      end
    end

    def self.node_map(file)
      SOURCE_FILES[file] ||= SourceMap.parse(file)
    end

    def self.record(node)
      TRACKER.record(self::TAG, node)
    end

    # Records usage by prepending a module rather than by redefining the method in place.
    #
    # `scope` may already inherit `method_name` from a module it prepended itself -- that is how
    # `test-prof`'s `let_it_be` defines its accessor. Redefining in place goes wrong there:
    # `instance_method` returns that prepended definition rather than the one being shadowed, so
    # the redefinition calls back into a method whose own `super` now resolves to the
    # redefinition. The two call each other until the stack runs out, and every example using the
    # helper dies with `SystemStackError`.
    #
    # Prepending sidesteps the lookup question: whatever `method_name` resolved to before is still
    # there, one step further along the chain, reachable with `super`.
    def self.prepend_behavior(scope, method_name)
      behavior =
        Module.new do
          define_method(method_name) do |*args, **kwargs, &block|
            yield

            super(*args, **kwargs, &block)
          end
        end

      scope.prepend(behavior)
    end

    private_constant(*constants(false))
    private_class_method(*singleton_methods(false) - %i[record register prepend_behavior])
  end
end
