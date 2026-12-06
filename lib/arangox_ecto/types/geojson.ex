defmodule ArangoXEcto.Types.GeoJSON do
  @moduledoc """
  Defines a GeoJSON type for use in ecto schemas

  This will handle conversion of a Geo struct into a map for storage in the database.

  Use as the type of a field in an Ecto schema. For example:

      schema "users" do
        field :location, ArangoXEcto.Types.GeoJSON
      end
  """
  use Ecto.Type

  import ArangoXEcto.GeoData, only: [validate: 1]

  @impl true
  def type, do: :map

  @impl true
  @spec cast(Geo.geometry() | map()) :: {:ok, map()} | :error
  def cast(geodata) when is_struct(geodata) do
    with %{} = geo <- validate(geodata) do
      encode(geo)
    end
    |> process_error()
  end

  def cast(geodata) when is_map(geodata) do
    with {:ok, geo} <- Geo.JSON.decode(geodata) do
      cast(clear_default_srid(geo, geodata))
    end
    |> process_error()
  rescue
    # geo 4 raises on coordinates that are not numeric; an Ecto type must
    # report a cast error instead.
    e in ArgumentError -> {:error, [message: e.message]}
  end

  def cast(_), do: :error

  @impl true
  @spec load(map()) :: {:ok, Geo.geometry()} | {:error, any()} | :error
  def load(data) when is_map(data) do
    case Geo.JSON.decode(data) do
      {:ok, geo} -> {:ok, clear_default_srid(geo, data)}
      :error -> :error
      {:error, _} = error -> error
    end
    |> process_error()
  end

  def load(_), do: :error

  @impl true
  @spec dump(map() | Geo.geometry()) :: {:ok, binary()} | {:error, any()} | :error
  def dump(data) when is_struct(data) do
    data
    |> encode()
    |> process_error()
  end

  def dump(_), do: :error

  # Geo 4 decodes every geometry to srid 4326 and encodes a `crs` member for
  # it. ArangoDB stores WGS84 GeoJSON without a `crs` member, so only keep the
  # srid the caller actually set; otherwise the stored shape changes.
  defp clear_default_srid(geo, source) do
    if is_map(source) and Map.has_key?(source, "crs"), do: geo, else: drop_srid(geo)
  end

  defp drop_srid(%{geometries: geometries} = geo) when is_list(geometries) do
    %{geo | geometries: Enum.map(geometries, &drop_srid/1), srid: nil}
  end

  defp drop_srid(%{srid: _} = geo), do: %{geo | srid: nil}
  defp drop_srid(nil), do: nil

  defp encode(%{srid: nil} = geo) do
    case Geo.JSON.encode(geo) do
      {:ok, encoded} -> {:ok, Map.delete(encoded, "crs")}
      error -> error
    end
  end

  defp encode(geo), do: Geo.JSON.encode(geo)

  defp process_error({:error, %{message: nil}}), do: {:error, [message: "unknown error"]}

  defp process_error({:error, %{message: message}}), do: {:error, [message: message]}
  defp process_error({:error, message}) when is_binary(message), do: {:error, [message: message]}

  defp process_error(any), do: any
end
