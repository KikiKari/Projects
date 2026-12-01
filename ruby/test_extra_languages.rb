#!/usr/bin/env ruby
# abstraction-provenance: {"artifact_sha256": "318f8d61d6122e6b480d4ade8484331497661c6b70d3c64010546a0966e4e2d3", "source_sha256": "01bcae7bc0ad87b8c2b4d7818e2408648e9efcbd29bc6bce87a6857d841c8bb3", "target_language": "ruby"}
# test_extra_languages.py — portiert nach ruby
# Quelle: python, OpenClaw@gateway1:skills/script-abstractions-manager/scripts/test_extra_languages.py
# Erzeugt: 2026-12-01 durch ABSTRACTIONS_MANAGER.py

# Regression checks for the six added languages in the manager runtime.
require 'test/unit'
require_relative 'ABSTRACTIONS_MANAGER'

CASES = {
  'java' => ['class A {
 int x;
 void f() {
 x = 1;
 }
}', 'class A {
 int x;
 void f( {
 x = 1;
 }
}'],
  'c' => ['int main(void) {
 int x = 1;
 x++;
 return x;
}', 'int main(void) {
 int x = ;
 x++;
 return x;
}'],
  'cpp' => ['int main() {
 int x = 1;
 x++;
 return x;
}', 'int main() {
 int x = ;
 x++;
 return x;
}'],
  'php' => ['<?php
$x = 1;
$x++;
echo $x;
?>', '<?php
$x = ;
$x++;
echo $x;
?>'],
  'fsharp' => ['let x = 1
let y = 2
let z = x + y
printfn "%d" z
let t = z + 1', 'let x =
let y = 2
let z = x + y
printfn "%d" z
let t = z + 1'],
  'css' => ['a {
 color: red;
 background: white;
 margin: 1px;
 padding: 2px;
}', 'a {
 color: red;
 background: white;
 margin: 1px;
 padding: 2px;
}']
}

class ExtraLanguageTests < Test::Unit::TestCase
  def test_valid_and_invalid_parser_results
    CASES.each do |lang, (valid, invalid)|
      sub_test("language=#{lang}") do
        assert_true(ABSTRACTIONS_MANAGER.erzeugnis_pruefen(valid, lang)[0])
        assert_false(ABSTRACTIONS_MANAGER.erzeugnis_pruefen(invalid, lang)[0])
      end
    end
  end

  def test_css_target_requires_html_with_style
    assert_include(ABSTRACTIONS_MANAGER.zielsprachen_fuer('html', '<style>a {color:red}</style>'), 'css')
    assert_not_include(ABSTRACTIONS_MANAGER.zielsprachen_fuer('html', '<div>without style</div>'), 'css')
    assert_not_include(ABSTRACTIONS_MANAGER.zielsprachen_fuer('python', 'print(1)'), 'css')
  end

  def test_missing_validator_is_not_accepted
    # Mocking subprocess.run to raise OSError
    original_run = ABSTRACTIONS_MANAGER.singleton_class.send(:define_method, :original_subprocess_run) do |*args, **kwargs|
      raise NotImplementedError, "Original method not available"
    end
    
    ABSTRACTIONS_MANAGER.singleton_class.send(:define_method, :subprocess_run) do |*args, **kwargs|
      raise Errno::ENOENT, 'validator unavailable'
    end
    
    begin
      result = ABSTRACTIONS_MANAGER.erzeugnis_pruefen(CASES['java'][0], 'java')
      assert_false(result[0])
    ensure
      # Restore original method if it existed
      if ABSTRACTIONS_MANAGER.respond_to?(:original_subprocess_run)
        ABSTRACTIONS_MANAGER.singleton_class.send(:remove_method, :subprocess_run)
        ABSTRACTIONS_MANAGER.singleton_class.send(:alias_method, :subprocess_run, :original_subprocess_run)
      end
    end
  end

  private

  def sub_test(name)
    yield
  end

  def assert_include(collection, item, message = nil)
    assert(collection.include?(item), message || "Expected #{collection} to include #{item}")
  end

  def assert_not_include(collection, item, message = nil)
    assert(!collection.include?(item), message || "Expected #{collection} not to include #{item}")
  end
end
