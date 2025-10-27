defmodule Myapp.Reservations.Table do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "tables" do
    field :name, :string
    field :capacity, :integer

    timestamps()
  end

  @doc false
  def changeset(table, attrs) do
    table
    |> cast(attrs, [:name, :capacity])
    |> validate_required([:name, :capacity])
    |> validate_number(:capacity, greater_than: 0)
  end
end
