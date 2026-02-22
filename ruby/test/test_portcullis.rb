require 'minitest/autorun'
require_relative '../lib/portcullis'

class TestPortcullis < Minitest::Test
  VECTORS = {
    ""                     => 9865,
    "/"                    => 5905,
    "/tmp"                 => 3897,
    "/home/user/project"   => 6709,
    "/home/user/api"       => 5852,
    "/home/user/web"       => 5471,
    "/app"                 => 6125,
    "/workspace/frontend"  => 9080,
    "/workspace/backend"   => 3097,
  }.freeze

  VECTORS.each do |dir, expected|
    define_method("test_#{dir.gsub(/[^a-zA-Z0-9]/, '_')}") do
      assert_equal expected, Portcullis.get_port(dir)
    end
  end

  def test_custom_range
    assert_equal 4897, Portcullis.get_port("/tmp", min: 4000, max: 4999)
  end
end
