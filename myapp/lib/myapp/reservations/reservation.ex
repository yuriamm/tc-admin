defmodule Myapp.Reservations.Reservation do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "reservations" do
    field :guest_name, :string
    field :guest_count, :integer
    field :start_time, :utc_datetime
    field :end_time, :utc_datetime
    # e.g., "confirmed", "blocked", "cancelled"
    field :status, :string, default: "confirmed"

    belongs_to :table, Myapp.Reservations.Table
    belongs_to :source, Myapp.Reservations.Source

    timestamps()
  end

  @doc false
  def changeset(reservation, attrs) do
    reservation
    |> cast(attrs, [
      :guest_name,
      :guest_count,
      :start_time,
      :end_time,
      :status,
      :table_id,
      :source_id
    ])
    |> validate_required([:start_time, :end_time, :table_id, :status])
    |> foreign_key_constraint(:table_id)
    |> foreign_key_constraint(:source_id)
  end
end
