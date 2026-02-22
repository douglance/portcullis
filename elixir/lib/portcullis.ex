defmodule Portcullis do
  @doc """
  Returns a deterministic port number for the given directory string.

  SHA-1 hashes the directory, takes the first 4 hex chars, parses as
  base-16 integer, and maps into the [min, max] range.

  ## Options

    * `:min` - minimum port (default 3000)
    * `:max` - maximum port (default 9999)
  """
  def get_port(dir \\ nil, opts \\ []) do
    dir = dir || File.cwd!()
    min = Keyword.get(opts, :min, 3000)
    max = Keyword.get(opts, :max, 9999)

    hex =
      :crypto.hash(:sha, dir)
      |> Base.encode16(case: :lower)
      |> binary_part(0, 4)

    {int, ""} = Integer.parse(hex, 16)
    rem(int, max - min + 1) + min
  end
end
