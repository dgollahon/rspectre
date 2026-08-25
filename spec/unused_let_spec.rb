# frozen_string_literal: true

RSpec.describe RSpectre do
  include_examples 'highlighted offenses', <<~RUBY
    RSpec.describe 'unused lets' do
      let(:used)   { 'foo'  }

      let(:unused) { 'noop' }
      ^^^^^^^^^^^^ UnusedLet: Unused `let` definition.

      let(:unused_binary) { "\\xff".b }
      ^^^^^^^^^^^^^^^^^^^ UnusedLet: Unused `let` definition.

      let(:unused_compound) { foo; 'noop' }
      ^^^^^^^^^^^^^^^^^^^^^ UnusedLet: Unused `let` definition.

      let(
      ^^^^ UnusedLet: Unused `let` definition.
        :unused_multine
      ) { 'noop' }

      let(:unused_multiline_block) do
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^ UnusedLet: Unused `let` definition.
        'noop'
      end

      let(:unused_multiline_compound) do
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ UnusedLet: Unused `let` definition.
        foo
        'noop'
      end

      let(:inner_used_indirectly) { 'bar' }

      it 'works foo' do
        expect(used).to eql('foo')
      end

      context 'inner' do
        let(:inner_unused) { 'noop' }
        ^^^^^^^^^^^^^^^^^^ UnusedLet: Unused `let` definition.

        let(:inner_used_directly) { 'baz' }

        it 'works' do
          expect(inner_used_indirectly).to eql('bar')
          expect(inner_used_directly).to eql('baz')
        end
      end

      context 'duplicated name' do
        let(:used) { 'not actually used' }
        ^^^^^^^^^^ UnusedLet: Unused `let` definition.
      end

      context 'block-pass cases' do
        def self.block_example(&block)
          let(:used_block_pass,   &block)
          let(:unused_block_pass, &block)
          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ UnusedLet: Unused `let` definition.
        end

        block_example { 'neat!' }

        it 'detects block passes properly' do
          expect(used_block_pass).to eql('neat!')
        end
      end
    end
  RUBY

  if Gem::Version.new(RUBY_VERSION) >= Gem::Version.new('3.4')
    include_examples 'highlighted offenses', <<~RUBY
      RSpec.describe 'unused lets' do
        let(:unused) { it }
        ^^^^^^^^^^^^ UnusedLet: Unused `let` definition.
      end
    RUBY
  end

  context 'when the example group prepends a module defining the same name' do
    include_context 'rspectre runner'

    # This is how `test-prof`'s `let_it_be` defines its accessor, and wrapping such a `let` by
    # redefining it in place used to make the redefinition and the prepended method call each
    # other until the stack ran out.
    it 'records the usage rather than recursing' do
      source = <<~RUBY
        RSpec.describe 'prepended accessor' do
          prepend(
            Module.new do
              def used
                super
              end
            end
          )

          let(:used) { 'foo' }

          it 'reads through the prepended module' do
            expect(used).to eql('foo')
          end
        end
      RUBY

      run_rspectre(source) do |(stdout, stderr, status), _spec_file|
        expect(stderr).to eql('')
        expect(status.to_i).to be(0)
        expect(stdout).to eql("No unused test setup detected.\n")
      end
    end
  end
end
