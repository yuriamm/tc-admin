defmodule MyappWeb.ReservationLive.Index do
  use MyappWeb, :live_view

  alias Myapp.Reservations
  import MyappWeb.CoreComponents

  @slot_duration 20
  @service_start_hour 17
  @service_end_hour 22
  @timezone "Asia/Tokyo"

  @impl true
  def mount(_params, _session, socket) do
    today = DateTime.now!(@timezone) |> DateTime.to_date()

    socket =
      socket
      |> assign(:selected_date, today)
      |> assign(:tables, Reservations.list_tables())
      |> assign(
        :time_slots,
        generate_time_slots(@service_start_hour, @service_end_hour, @slot_duration)
      )
      |> assign(:selected_slots, MapSet.new())
      |> assign_reservations_map(today)

    {:ok, socket}
  end

  @impl true
  def handle_event("toggle_slot", %{"table-id" => table_id, "time" => time_str}, socket) do
    {:ok, start_time_in_zone, _} = DateTime.from_iso8601(time_str)

    start_time_utc =
      start_time_in_zone
      |> DateTime.shift_zone!("Etc/UTC")
      |> DateTime.truncate(:second)

    slot = %{table_id: table_id, start_time: start_time_utc}

    selected_slots =
      if MapSet.member?(socket.assigns.selected_slots, slot) do
        MapSet.delete(socket.assigns.selected_slots, slot)
      else
        MapSet.put(socket.assigns.selected_slots, slot)
      end

    {:noreply, assign(socket, :selected_slots, selected_slots)}
  end

  @impl true
  def handle_event("block_selected", _params, socket) do
    slots_to_block = MapSet.to_list(socket.assigns.selected_slots)

    case Reservations.bulk_block_slots(slots_to_block, @slot_duration) do
      {_count, nil} ->
        socket =
          socket
          |> assign_reservations_map(socket.assigns.selected_date)
          |> assign(:selected_slots, MapSet.new())
          |> put_flash(:info, "Slots successfully blocked.")

        {:noreply, socket}

      {:error, _failed_operation, _reason, _changes} ->
        {:noreply, put_flash(socket, :error, "Failed to block slots.")}
    end
  end

  @impl true
  def handle_event("change_date", %{"date" => date_str}, socket) do
    {:ok, date} = Date.from_iso8601(date_str)

    socket =
      socket
      |> assign(:selected_date, date)
      |> assign_reservations_map(date)
      |> assign(:selected_slots, MapSet.new())

    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div>
      <style>
        .reservation-grid { border-collapse: collapse; table-layout: fixed; }
        .reservation-grid th, .reservation-grid td {
          border: 1px solid #ddd;
          padding: 4px;
          height: 40px;
          min-width: 80px;
          text-align: center;
          font-size: 0.8rem;
          position: relative;
        }
        .reservation-grid th:first-child { min-width: 120px; z-index: 2; position: sticky; left: 0; background: #f4f4f4; }
        .reservation-grid tr td:first-child { z-index: 1; position: sticky; left: 0; background: #f9f9f9; font-weight: bold; }
        .slot { cursor: pointer; }
        .slot.booked { background-color: #f8d7da; color: #721c24; cursor: not-allowed; }
        .slot.selected { background-color: #cce5ff; border: 2px solid #004085; }
        .slot.booked.selected { background-color: #f5c6cb; }
        .toolbar { margin-bottom: 1rem; display: flex; gap: 1rem; align-items: center; }
      </style>

      <h1>Reservations for {@selected_date}</h1>
      <form phx-change="change_date">
        <div class="toolbar">
          <label for="date-picker">Change Date:</label>
          <input
            type="date"
            id="date-picker"
            value={@selected_date}
            name="date"
          />

          <button
            phx-click="block_selected"
            disabled={MapSet.size(@selected_slots) == 0}
            class="px-4 py-2 rounded-md bg-red-600 text-white font-semibold shadow-md hover:bg-red-700 disabled:opacity-50"
          >
            Block {MapSet.size(@selected_slots)} Selected Slots
          </button>
        </div>
      </form>
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <div class="overflow-x-auto">
        <table class="reservation-grid">
          <thead>
            <tr>
              <th>Table</th>
              <th :for={time <- @time_slots}>
                {Time.to_string(time)}
              </th>
            </tr>
          </thead>
          <tbody>
            <tr :for={table <- @tables}>
              <td>{table.name}</td>

              <.slot_component
                :for={time <- @time_slots}
                id={"#{table.id}-#{time}"}
                table={table}
                time_slot={time}
                date={@selected_date}
                reservations_map={@reservations_map}
                selected_slots={@selected_slots}
              />
            </tr>
          </tbody>
        </table>
      </div>
    </div>
    """
  end

  defp slot_component(assigns) do
    %{
      table: table,
      time_slot: time,
      date: date,
      reservations_map: reservations_map,
      selected_slots: selected_slots
    } = assigns

    start_time_tokyo = DateTime.new!(date, time, @timezone)

    start_time_utc =
      start_time_tokyo
      |> DateTime.shift_zone!("Etc/UTC")
      |> DateTime.truncate(:second)

    slot_key = {table.id, start_time_utc}
    reservation = Map.get(reservations_map, slot_key)
    is_booked = not is_nil(reservation)

    slot_identifier = %{table_id: table.id, start_time: start_time_utc}
    is_selected = MapSet.member?(selected_slots, slot_identifier)

    classes =
      [
        "slot",
        is_booked && "booked",
        is_selected && "selected"
      ]
      |> Enum.filter(& &1)
      |> Enum.join(" ")

    time_str_for_event =
      start_time_tokyo
      |> DateTime.truncate(:second)
      |> DateTime.to_iso8601()

    assigns =
      assigns
      |> assign(:is_booked, is_booked)
      |> assign(:reservation, reservation)
      |> assign(:classes, classes)
      |> assign(:time_str_for_event, time_str_for_event)

    ~H"""
    <td
      class={@classes}
      phx-click={unless @is_booked, do: "toggle_slot"}
      phx-value-table-id={@table.id}
      phx-value-time={@time_str_for_event}
    >
      <%= if @is_booked do %>
        <span>
          {@reservation.guest_name || "Booked"}
          <br />
          <small>{@reservation.source.name || "N/A"}</small>
        </span>
      <% else %>
        &nbsp;
      <% end %>
    </td>
    """
  end

  defp assign_reservations_map(socket, date) do
    start_of_day_tokyo = DateTime.new!(date, ~T[00:00:00], @timezone)
    end_of_day_tokyo = DateTime.add(start_of_day_tokyo, 24 * 3600 - 1, :second)

    start_utc = DateTime.shift_zone!(start_of_day_tokyo, "Etc/UTC")
    end_utc = DateTime.shift_zone!(end_of_day_tokyo, "Etc/UTC")

    reservations = Reservations.list_reservations_for_time_range(start_utc, end_utc)
    reservations_with_sources = Reservations.preload_sources(reservations)

    reservations_map =
      Map.new(reservations_with_sources, fn res ->
        {{res.table_id, DateTime.truncate(res.start_time, :second)}, res}
      end)

    assign(socket, :reservations_map, reservations_map)
  end

  defp generate_time_slots(start_hour, end_hour, duration_in_minutes) do
    start_time = ~T[00:00:00] |> Time.add(start_hour * 3600, :second)
    end_time = ~T[00:00:00] |> Time.add(end_hour * 3600, :second)

    Stream.iterate(start_time, &Time.add(&1, duration_in_minutes * 60, :second))
    |> Stream.take_while(&(Time.compare(&1, end_time) in [:lt, :eq]))
    |> Enum.to_list()
  end
end
