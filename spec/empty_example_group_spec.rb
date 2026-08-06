# frozen_string_literal: true

RSpec.describe RSpectre do
  include_examples 'highlighted offenses', <<~RUBY
    RSpec.describe 'empty example group' do
      context 'with no examples' do
      ^^^^^^^^^^^^^^^^^^^^^^^^^^ EmptyExampleGroup: Empty example group detected.
      end

      context 'with a direct example' do
        it 'passes' do
          expect(1).to eq(1)
        end
      end

      context 'with only an empty nested context' do
      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ EmptyExampleGroup: Empty example group detected.
        context 'nested and also empty' do
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ EmptyExampleGroup: Empty example group detected.
        end
      end

      context 'with a nested context that has an example' do
        context 'nested with an example' do
          it 'passes' do
            expect(1).to eq(1)
          end
        end
      end

      shared_examples 'a real example' do
        it 'passes' do
          expect(1).to eq(1)
        end
      end

      shared_context 'real setup' do
        it 'passes' do
          expect(1).to eq(1)
        end
      end

      context 'with it_behaves_like pulling in an example' do
        it_behaves_like 'a real example'
      end

      context 'with include_examples pulling in an example' do
        include_examples 'a real example'
      end

      context 'with include_context pulling in an example' do
        include_context 'real setup'
      end

      context 'with only a pending declaration' do
        pending 'will add tests later'
      end
    end
  RUBY
end
