alias Myapp.Repo
alias Myapp.Reservations.{Table, Source}

# Repo.delete_all(Table)
# Repo.delete_all(Source)

IO.puts("Seeding tables...")

[
  %Table{name: "Table 1 (2-top)", capacity: 2},
  %Table{name: "Table 2 (4-top)", capacity: 4},
  %Table{name: "Bar Seat 1", capacity: 1},
  %Table{name: "Patio 1", capacity: 4}
]
|> Enum.each(&Repo.insert!/1)

IO.puts("Seeding sources...")

[
  %Source{name: "TableCheck"},
  %Source{name: "Tabelog"},
  %Source{name: "HotPepper"},
  %Source{name: "Phone"},
  %Source{name: "Admin Block"}
]
|> Enum.each(&Repo.insert!/1)

IO.puts("Database seeded successfully!")
