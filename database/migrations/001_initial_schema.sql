-- LuxeVoyage: initial schema (PostgreSQL 15+ / Supabase). Money is in INR.

CREATE TABLE users (
    user_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name     TEXT NOT NULL CHECK (length(trim(full_name)) > 0),
    email         TEXT NOT NULL CHECK (email = lower(email) AND email LIKE '%_@_%'),
    password_hash TEXT NOT NULL,          -- set by Flask; never a plain password
    is_admin      BOOLEAN NOT NULL DEFAULT FALSE,
    is_demo       BOOLEAN NOT NULL DEFAULT FALSE,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT users_email_key UNIQUE (email)
);

CREATE TABLE destinations (
    destination_id         BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_name       TEXT NOT NULL,
    city                   TEXT NOT NULL,
    country                TEXT NOT NULL,
    description            TEXT NOT NULL,
    estimated_daily_budget NUMERIC(10,2) NOT NULL CHECK (estimated_daily_budget > 0), -- per person
    best_time_to_visit     TEXT NOT NULL,
    typical_duration_days  SMALLINT NOT NULL CHECK (typical_duration_days > 0),
    category               TEXT NOT NULL CHECK (category IN
        ('Adventure','Beach','Culture','City','Nature','Luxury')),
    image_url              TEXT,
    created_at             TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (destination_name, country)
);

CREATE TABLE hotels (
    hotel_id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id            BIGINT NOT NULL REFERENCES destinations ON DELETE CASCADE,
    hotel_name                TEXT NOT NULL,
    hotel_category            TEXT NOT NULL CHECK (hotel_category IN ('Budget','Mid-range','Luxury')),
    estimated_price_per_night NUMERIC(10,2) NOT NULL CHECK (estimated_price_per_night > 0),
    rating                    NUMERIC(2,1) CHECK (rating BETWEEN 1 AND 5),
    UNIQUE (destination_id, hotel_name)
);

CREATE TABLE activities (
    activity_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id    BIGINT NOT NULL REFERENCES destinations ON DELETE CASCADE,
    activity_name     TEXT NOT NULL,
    activity_category TEXT NOT NULL,
    estimated_cost    NUMERIC(10,2) NOT NULL CHECK (estimated_cost >= 0), -- per person
    duration_hours    NUMERIC(4,1) NOT NULL CHECK (duration_hours > 0 AND duration_hours <= 24),
    rating            NUMERIC(2,1) CHECK (rating BETWEEN 1 AND 5),
    UNIQUE (destination_id, activity_name)
);

CREATE TABLE trips (
    trip_id                  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id                  BIGINT NOT NULL REFERENCES users ON DELETE CASCADE,
    origin                   TEXT NOT NULL,
    start_date               DATE NOT NULL,
    end_date                 DATE NOT NULL,
    total_budget             NUMERIC(12,2) NOT NULL CHECK (total_budget > 0), -- a plan, not revenue
    number_of_travellers     SMALLINT NOT NULL CHECK (number_of_travellers BETWEEN 1 AND 30),
    travel_style             TEXT NOT NULL CHECK (travel_style IN
        ('Adventure','Luxury','Relaxation','Cultural','Food','Budget','Nature')),
    accommodation_preference TEXT CHECK (accommodation_preference IN ('Budget','Mid-range','Luxury')),
    preferences              TEXT,
    trip_status              TEXT NOT NULL DEFAULT 'draft' CHECK (trip_status IN
        ('draft','upcoming','completed','cancelled')),
    is_demo                  BOOLEAN NOT NULL DEFAULT FALSE,
    created_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at               TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (end_date >= start_date),
    UNIQUE (trip_id, user_id)      -- target for the bookings ownership check
);

CREATE TABLE trip_destinations (
    trip_destination_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id             BIGINT NOT NULL REFERENCES trips ON DELETE CASCADE,
    destination_id      BIGINT NOT NULL REFERENCES destinations ON DELETE RESTRICT,
    UNIQUE (trip_id, destination_id)
);

CREATE TABLE itinerary_days (
    itinerary_day_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id          BIGINT NOT NULL REFERENCES trips ON DELETE CASCADE,
    day_number       SMALLINT NOT NULL CHECK (day_number > 0),
    itinerary_date   DATE NOT NULL,
    daily_budget     NUMERIC(12,2) NOT NULL CHECK (daily_budget >= 0),
    day_description  TEXT,
    UNIQUE (trip_id, day_number),
    UNIQUE (trip_id, itinerary_date)
);

CREATE TABLE itinerary_activities (
    itinerary_activity_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    itinerary_day_id      BIGINT NOT NULL REFERENCES itinerary_days ON DELETE CASCADE,
    activity_id           BIGINT REFERENCES activities ON DELETE RESTRICT,
    custom_name           TEXT,   -- an AI suggestion that is not in the catalogue (unverified)
    scheduled_time        TIME NOT NULL,
    estimated_cost        NUMERIC(12,2) NOT NULL CHECK (estimated_cost >= 0), -- whole group
    notes                 TEXT,
    CHECK (num_nonnulls(activity_id, custom_name) = 1),
    UNIQUE (itinerary_day_id, scheduled_time)
);

CREATE TABLE bookings (
    booking_id     BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id        BIGINT NOT NULL REFERENCES users ON DELETE CASCADE,
    trip_id        BIGINT NOT NULL,
    booking_type   TEXT NOT NULL CHECK (booking_type IN ('Hotel','Flight','Activity','Transport')),
    booking_amount NUMERIC(12,2) NOT NULL CHECK (booking_amount > 0),
    booking_status TEXT NOT NULL CHECK (booking_status IN ('pending','confirmed','cancelled')),
    booking_date   DATE NOT NULL DEFAULT CURRENT_DATE,
    is_demo        BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    -- a user can only book against their own trip
    FOREIGN KEY (trip_id, user_id) REFERENCES trips (trip_id, user_id) ON DELETE CASCADE
);

CREATE TABLE reviews (
    review_id      BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id        BIGINT NOT NULL REFERENCES users ON DELETE CASCADE,
    destination_id BIGINT NOT NULL REFERENCES destinations ON DELETE CASCADE,
    rating         SMALLINT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    review_text    TEXT,
    is_demo        BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (user_id, destination_id)
);

-- Indexes on foreign keys and common filters not already covered by a UNIQUE constraint
CREATE INDEX idx_trips_user              ON trips (user_id);
CREATE INDEX idx_trips_start_date        ON trips (start_date);
CREATE INDEX idx_trip_dest_destination   ON trip_destinations (destination_id);
CREATE INDEX idx_itin_act_activity       ON itinerary_activities (activity_id);
CREATE INDEX idx_bookings_trip           ON bookings (trip_id);
CREATE INDEX idx_bookings_user           ON bookings (user_id);
CREATE INDEX idx_bookings_date           ON bookings (booking_date);
CREATE INDEX idx_reviews_destination     ON reviews (destination_id);

CREATE FUNCTION set_updated_at() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END $$;
CREATE TRIGGER users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trips_updated_at BEFORE UPDATE ON trips FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- Supabase exposes the public schema over its own REST API. Enabling row level
-- security with no policies blocks that route; Flask connects as the table owner.
ALTER TABLE users                ENABLE ROW LEVEL SECURITY;
ALTER TABLE destinations         ENABLE ROW LEVEL SECURITY;
ALTER TABLE hotels               ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities           ENABLE ROW LEVEL SECURITY;
ALTER TABLE trips                ENABLE ROW LEVEL SECURITY;
ALTER TABLE trip_destinations    ENABLE ROW LEVEL SECURITY;
ALTER TABLE itinerary_days       ENABLE ROW LEVEL SECURITY;
ALTER TABLE itinerary_activities ENABLE ROW LEVEL SECURITY;
ALTER TABLE bookings             ENABLE ROW LEVEL SECURITY;
ALTER TABLE reviews              ENABLE ROW LEVEL SECURITY;
