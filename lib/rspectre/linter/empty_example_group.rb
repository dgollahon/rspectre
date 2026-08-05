# frozen_string_literal: true

module RSpectre
  class Linter
    class EmptyExampleGroup < self
      TAG = 'EmptyExampleGroup'

      def self.examples?(group)
        group.descendants.any? { |descendant| descendant.examples.any? }
      end

      # `describe`/`context` are defined directly on `RSpec::Core::ExampleGroup`'s
      # singleton class (not via a mixed-in module like `let` or `shared_context`
      # are), so there's no ancestor implementation for `super` to reach. Capture
      # the original method instead and delegate to it explicitly, rebinding to
      # the dynamic receiver so nested `context` calls still see themselves as
      # non-top-level (RSpec's own top-level check depends on `self`).
      def self.redefine_example_group_method(method)
        singleton_class = example_group.singleton_class
        original_method = singleton_class.instance_method(method)

        singleton_class.__send__(:remove_method, method)

        example_group.__send__(:define_singleton_method, method) do |*args, &block|
          node = EmptyExampleGroup.register(method, caller_locations)

          group = original_method.bind_call(self, *args, &block)

          EmptyExampleGroup.record(node) if node && EmptyExampleGroup.examples?(group)

          group
        end
      end

      redefine_example_group_method(:describe)
      redefine_example_group_method(:context)
    end
  end
end
