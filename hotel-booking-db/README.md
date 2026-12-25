# База данных для бронирования и заселения в отеле

Учебная практика, СПбГУ, 2026. PostgreSQL.

**Задача.** Хранить бронирования, заселения, оплаты и услуги отеля и не допускать двойных броней.

```mermaid
erDiagram
  RoomTypes ||--o{ Rooms : "тип"
  Clients ||--o{ Bookings : "оформляет"
  Rooms ||--o{ Bookings : "бронируется"
  Bookings ||--o{ BookingGuests : "гости"
  Clients ||--o{ BookingGuests : "проживает"
  Bookings ||--o| CheckIns : "заселение"
  Bookings ||--o{ Payments : "оплаты"
  CheckIns ||--o{ CheckInServices : "услуги"
  Services ||--o{ CheckInServices : "справочник"
```

- Триггер не даёт забронировать номер на пересекающиеся даты.
- Статусы номера и брони меняются сами при заселении и выезде.
- Процедуры оформляют выезд и отмену. Бронь заселённого гостя отменить нельзя.
- Запросы: свободные номера, загрузка по дням, популярные услуги, средняя длительность проживания, акт о заселении.

## Запуск

```bash
createdb hotel_booking
for f in 01_schema 02_logic 03_seed 05_tests 04_queries; do
  psql -d hotel_booking -v ON_ERROR_STOP=1 -f $f.sql
done
```

`05_tests.sql` проверяет четыре бизнес-правила и откатывает изменения. Все люди и документы вымышлены.
