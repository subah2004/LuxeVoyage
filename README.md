# LuxeVoyage

AI-powered travel planning and analytics (Flask, PostgreSQL/Supabase, CrewAI, LangChain).

**Status:** database layer only. The app, AI workflow and dashboard are not built yet.

## Database setup
Use an empty database. In Supabase, copy the connection string from the Connect button.

```bash
export DATABASE_URL="postgresql://..."
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/schema.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/seed/seed.sql
psql "$DATABASE_URL" -f database/tests/verify.sql
```

## Design notes
- Money is in INR. `trips.total_budget` is a plan; `bookings` holds booking amounts. Never add them together.
- A trip's destination lives in `trip_destinations`, so multi-city trips work.
- `bookings (trip_id, user_id)` references `trips`, so nobody can book against another user's trip.
- Passwords are handled by Flask (hashed), not Supabase Auth.
- Seed data is demo only: users, trips, bookings and reviews carry `is_demo = TRUE`; hotel names are invented; all prices and ratings are made up.

See [the ER diagram](docs/ER_DIAGRAM.md).
