-- Complete schema. Run with psql from the repository root:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f database/schema.sql
\ir migrations/001_initial_schema.sql
