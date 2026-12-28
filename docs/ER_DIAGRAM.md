# ER diagram

```mermaid
erDiagram
    users ||--o{ trips : creates
    users ||--o{ bookings : makes
    users ||--o{ reviews : writes
    destinations ||--o{ hotels : has
    destinations ||--o{ activities : offers
    destinations ||--o{ trip_destinations : "visited in"
    destinations ||--o{ reviews : receives
    trips ||--o{ trip_destinations : includes
    trips ||--o{ itinerary_days : "split into"
    trips ||--o{ bookings : "booked under"
    itinerary_days ||--o{ itinerary_activities : schedules
    activities |o--o{ itinerary_activities : "used as"
```
