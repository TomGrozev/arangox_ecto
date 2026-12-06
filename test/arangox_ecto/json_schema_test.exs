defmodule ArangoxEcto.JsonSchemaTest do
  use ExUnit.Case

  alias ArangoXEcto.Migration.JsonSchema

  describe "convert/2" do
    test "create with schema" do
      schema =
        JsonSchema.convert(
          [
            {:modify, :first_name, :string, []},
            {:add, :gender, :enum, values: [:male, :female]},
            {:add, :type, :const, value: :user},
            {:add, :pets, {:array, :string}, []},
            {:remove, :last_name},
            {:remove, :age, :integer, []},
            {:rename, :persons, :people},
            {:modify, :levels,
             [
               {:modify, :name, :string, []}
             ], []}
          ],
          schema: %{
            "rule" => %{
              "properties" => %{
                "first_name" => %{"type" => "integer"},
                "last_name" => %{"type" => "string"},
                "age" => %{"type" => "integer"},
                "persons" => %{"type" => "string"},
                "levels" => %{
                  "type" => "object",
                  "properties" => %{
                    "name" => %{"type" => "integer"}
                  }
                }
              }
            }
          }
        )

      assert %{
               properties: %{
                 type: %{anyOf: [%{const: :user}, %{type: "null"}]},
                 levels: %{
                   type: ["object", "null"],
                   properties: %{name: %{type: ["string", "null"]}}
                 },
                 first_name: %{type: ["string", "null"]},
                 gender: %{enum: [:male, :female, nil]},
                 pets: %{type: ["array", "null"], items: %{type: ["string", "null"]}},
                 people: %{type: "string"}
               }
             } = schema
    end

    test "treats a missing existing schema as empty when altering" do
      assert %{properties: %{name: %{type: ["string", "null"]}}} =
               JsonSchema.convert([{:add, :name, :string, []}], schema: nil)

      assert %{properties: %{name: %{type: ["string", "null"]}}} =
               JsonSchema.convert([{:add, :name, :string, []}], schema: %{"rule" => %{}})
    end

    test "accepts documented array and string content options" do
      assert %{
               properties: %{
                 tags: %{minItems: 1, maxItems: 3, uniqueItems: true},
                 body: %{
                   contentEncoding: "base64",
                   contentMediaType: "application/octet-stream"
                 }
               }
             } =
               JsonSchema.convert(
                 [
                   {:add, :tags, {:array, :string},
                    min_items: 1, max_items: 3, unique_items: true},
                   {:add, :body, :string,
                    content_encoding: "base64", content_media_type: "application/octet-stream"}
                 ],
                 []
               )
    end

    test "handles add_if_not_exists and remove_if_exists subcommands" do
      result =
        JsonSchema.convert(
          [
            {:add_if_not_exists, :name, :string, []},
            {:add_if_not_exists, :age, :integer, []},
            {:remove_if_exists, :legacy, :string, []}
          ],
          schema: %{
            "rule" => %{
              "properties" => %{
                "age" => %{"type" => "integer"},
                "legacy" => %{"type" => "string"}
              }
            }
          }
        )

      assert %{name: %{type: ["string", "null"]}, age: %{type: "integer"}} = result.properties
      refute Map.has_key?(result.properties, :legacy)
    end

    test "stores decimals as strings matching numeric patterns" do
      assert %{properties: %{price: %{type: ["string", "null"], pattern: pattern}}} =
               JsonSchema.convert([{:add, :price, :decimal, []}], [])

      regex = Regex.compile!(pattern)

      for value <- ["1.5", "-0.25", "1.23E+3", "1E-7", "NaN", "Infinity"] do
        assert Regex.match?(regex, value)
      end

      refute Regex.match?(regex, "not a number")
    end

    test "accepts float bounds and non-negative lengths" do
      assert %{
               properties: %{
                 age: %{type: ["number", "null"]},
                 ratio: %{type: ["number", "null"], minimum: 0.5, multipleOf: 0.01},
                 name: %{minLength: 0},
                 meta: %{minProperties: 0}
               }
             } =
               JsonSchema.convert(
                 [
                   {:add, :age, :integer, []},
                   {:add, :ratio, :float, minimum: 0.5, multiple_of: 0.01},
                   {:add, :name, :string, min_length: 0},
                   {:add, :meta, [{:add, :nested, :string, []}], min_properties: 0}
                 ],
                 []
               )
    end

    test "keeps false option values" do
      assert %{properties: %{meta: %{type: ["object", "null"], additionalProperties: false}}} =
               JsonSchema.convert(
                 [
                   {:add, :meta, [{:add, :nested, :string, []}], additional_properties: false}
                 ],
                 []
               )
    end

    test "keeps existing nested properties when modifying an embed_many" do
      existing = %{
        "rule" => %{
          "properties" => %{
            "addresses" => %{
              "type" => "array",
              "items" => %{
                "type" => "object",
                "properties" => %{
                  "zip" => %{"type" => "string"},
                  "street" => %{"type" => "string"}
                }
              }
            }
          }
        }
      }

      assert %{properties: %{addresses: %{items: %{properties: properties}}}} =
               JsonSchema.convert(
                 [{:modify, :addresses, {:array, [{:modify, :zip, :integer, []}]}, []}],
                 schema: existing
               )

      assert %{zip: %{type: ["number", "null"]}, street: %{type: "string"}} = properties
    end

    test "supports the types accepted by Migration.validate_type!/1" do
      assert %{
               properties: %{
                 key: %{type: ["number", "null"]},
                 owner_id: %{type: ["string", "null"]},
                 raw: %{type: ["string", "null"]},
                 starts: %{type: ["string", "null"], format: "time"},
                 starts_usec: %{type: ["string", "null"], format: "time"},
                 anything: %{},
                 attrs: %{
                   type: ["object", "null"],
                   additionalProperties: %{type: ["string", "null"]}
                 }
               }
             } =
               JsonSchema.convert(
                 [
                   {:add, :key, :id, []},
                   {:add, :owner_id, :binary_id, []},
                   {:add, :raw, :binary, []},
                   {:add, :starts, :time, []},
                   {:add, :starts_usec, :time_usec, []},
                   {:add, :anything, :any, []},
                   {:add, :attrs, {:map, :string}, []}
                 ],
                 []
               )
    end

    test "makes booleans nullable by default" do
      assert %{properties: %{flag: %{type: ["boolean", "null"]}}} =
               JsonSchema.convert([{:add, :flag, :boolean, []}], [])

      assert %{properties: %{flag: %{type: "boolean"}}} =
               JsonSchema.convert([{:add, :flag, :boolean, null: false}], [])
    end

    test "derives enum and const types from their values" do
      assert %{properties: %{level: %{enum: [1, 2, 3, nil]}}} =
               JsonSchema.convert([{:add, :level, :enum, values: [1, 2, 3]}], [])

      assert %{properties: %{level: %{enum: [1, 2, 3]}}} =
               JsonSchema.convert([{:add, :level, :enum, values: [1, 2, 3], null: false}], [])

      assert %{properties: %{v: %{anyOf: [%{const: 1}, %{type: "null"}]}}} =
               JsonSchema.convert([{:add, :v, :const, value: 1}], [])

      assert %{properties: %{v: %{const: 1}}} =
               JsonSchema.convert([{:add, :v, :const, value: 1, null: false}], [])
    end
  end
end
