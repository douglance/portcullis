defmodule PortcullisTest do
  use ExUnit.Case, async: true

  @vectors [
    {"", 9865},
    {"/", 5905},
    {"/tmp", 3897},
    {"/home/user/project", 6709},
    {"/home/user/api", 5852},
    {"/home/user/web", 5471},
    {"/app", 6125},
    {"/workspace/frontend", 9080},
    {"/workspace/backend", 3097}
  ]

  for {dir, expected} <- @vectors do
    test "default range: #{inspect(dir)} => #{expected}" do
      assert Portcullis.get_port(unquote(dir)) == unquote(expected)
    end
  end

  test "custom range min=4000 max=4999: /tmp => 4897" do
    assert Portcullis.get_port("/tmp", min: 4000, max: 4999) == 4897
  end
end
