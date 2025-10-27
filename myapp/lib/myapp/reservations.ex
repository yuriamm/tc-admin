defmodule Myapp.Reservations do
  @moduledoc """
  The Reservations context.
  """

  import Ecto.Query, warn: false
  alias Myapp.Repo

  alias Myapp.Reservations.{Table, Source, Reservation}

  def list_tables do
    Repo.all(Table)
  end

  @doc """
  Returns a list of reservations for a given day, in UTC.
  """
  def list_reservations_for_time_range(start_utc, end_utc) do
    query =
      from(r in Reservation,
        where: r.start_time >= ^start_utc and r.start_time <= ^end_utc
      )

    Repo.all(query)
  end

  @doc """
  Preloads sources onto a list of reservations.
  """
  def preload_sources(reservations) do
    Repo.preload(reservations, :source)
  end

  def get_admin_block_source do
    Repo.get_by(Source, name: "Admin Block")
  end

  @doc """
  Creates multiple "blocked" reservations.
  """
  def bulk_block_slots(slots, duration_in_minutes) do
    admin_source = get_admin_block_source()

    duration_secs = duration_in_minutes * 60

    reservations_to_insert =
      Enum.map(slots, fn slot ->
        %{
          table_id: slot.table_id,
          source_id: admin_source.id,
          guest_name: "Blocked",
          start_time: slot.start_time,
          end_time: DateTime.add(slot.start_time, duration_secs, :second),
          guest_count: 0
        }
      end)

    Repo.insert_all(Reservation, reservations_to_insert)
  end
end
