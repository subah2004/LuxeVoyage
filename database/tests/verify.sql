-- Row counts
SELECT 'users' AS table_name, COUNT(*) FROM users
UNION ALL SELECT 'destinations', COUNT(*) FROM destinations
UNION ALL SELECT 'hotels', COUNT(*) FROM hotels
UNION ALL SELECT 'activities', COUNT(*) FROM activities
UNION ALL SELECT 'trips', COUNT(*) FROM trips
UNION ALL SELECT 'trip_destinations', COUNT(*) FROM trip_destinations
UNION ALL SELECT 'itinerary_days', COUNT(*) FROM itinerary_days
UNION ALL SELECT 'itinerary_activities', COUNT(*) FROM itinerary_activities
UNION ALL SELECT 'bookings', COUNT(*) FROM bookings
UNION ALL SELECT 'reviews', COUNT(*) FROM reviews;

-- Rules a foreign key cannot express: every value below should be 0
SELECT 'day outside trip dates' AS problem, COUNT(*)
FROM itinerary_days d JOIN trips t USING (trip_id)
WHERE d.itinerary_date NOT BETWEEN t.start_date AND t.end_date
UNION ALL
SELECT 'activity from another destination', COUNT(*)
FROM itinerary_activities ia
JOIN itinerary_days d USING (itinerary_day_id)
JOIN activities a USING (activity_id)
WHERE NOT EXISTS (SELECT 1 FROM trip_destinations td
                  WHERE td.trip_id = d.trip_id AND td.destination_id = a.destination_id)
UNION ALL
SELECT 'booking dated in the future', COUNT(*) FROM bookings WHERE booking_date > DATE '2026-12-28';
