-- 1. Свободные номера на дату
SELECT r.room_number, rt.type_name, rt.price_per_night, rt.max_guests
FROM   Rooms r
JOIN   RoomTypes rt ON r.type_id = rt.type_id
WHERE  r.room_id NOT IN (
           SELECT room_id FROM Bookings
           WHERE  status IN ('confirmed', 'checked_in')
             AND  check_in_date  <= '2025-04-12'
             AND  check_out_date >  '2025-04-12'
       )
ORDER BY r.room_number;

-- 2. Поиск клиента по имени
SELECT client_id, full_name, phone, email
FROM   Clients
WHERE  full_name ILIKE '%Иванов%';

-- 3. Оформление заселения
INSERT INTO CheckIns (booking_id, actual_checkin, document_number, issued_by)
VALUES (5, NOW(), 'ACT-2025-0005', 'Смирнова А.В.')
RETURNING checkin_id, document_number;
-- Триггер переведёт номер в 'occupied', а бронь в 'checked_in'

-- 4. Оформление выезда через процедуру
CALL checkout_guest(3);
-- Триггер автоматически переведёт номер в 'available' и бронь в 'completed'

-- 5. Отмена бронирования через процедуру
CALL cancel_booking(6);

-- 6. Список проживающих сейчас
SELECT r.room_number, c.full_name, bg.is_main,
       ci.document_number, ci.actual_checkin
FROM   BookingGuests bg
JOIN   Bookings  b  ON bg.booking_id = b.booking_id
JOIN   Clients   c  ON bg.client_id  = c.client_id
JOIN   Rooms     r  ON b.room_id     = r.room_id
LEFT JOIN CheckIns ci ON b.booking_id = ci.booking_id
WHERE  b.status = 'checked_in'
ORDER BY r.room_number, bg.is_main DESC;

-- АНАЛИТИКА

-- 1. Загрузка гостиницы по датам
SELECT d::date                                             AS report_date,
       COUNT(b.booking_id)                                 AS occupied_rooms,
       (SELECT COUNT(*) FROM Rooms)                        AS total_rooms,
       ROUND(COUNT(b.booking_id) * 100.0
             / (SELECT COUNT(*) FROM Rooms), 1)            AS occupancy_pct
FROM   generate_series('2025-04-01'::date,
                       '2025-04-30'::date,
                       '1 day'::interval) d
LEFT JOIN Bookings b
       ON b.check_in_date  <= d::date
      AND b.check_out_date >  d::date
      AND b.status IN ('confirmed', 'checked_in', 'completed')
GROUP BY d::date
ORDER BY d::date;

-- 2. Количество бронирований за период
SELECT COUNT(*) AS total_bookings
FROM   Bookings
WHERE  check_in_date >= '2025-04-01'
  AND  check_in_date <  '2025-05-01';

-- 3. Топ-5 дополнительных услуг
SELECT s.service_name,
       SUM(cis.quantity)    AS total_ordered,
       SUM(cis.total_price) AS total_revenue
FROM   CheckInServices cis
JOIN   Services s ON cis.service_id = s.service_id
GROUP BY s.service_name
ORDER BY total_ordered DESC
LIMIT 5;

-- 4. Средняя длительность проживания по типам номеров
SELECT rt.type_name,
       ROUND(AVG(b.check_out_date - b.check_in_date), 1) AS avg_nights
FROM   Bookings b
JOIN   Rooms r     ON b.room_id  = r.room_id
JOIN   RoomTypes rt ON r.type_id = rt.type_id
WHERE  b.status IN ('completed', 'checked_in')
GROUP BY rt.type_name
ORDER BY avg_nights DESC;

-- АКТ О ЗАСЕЛЕНИИ

SELECT ci.document_number                                       AS "Номер акта",
       ci.actual_checkin                                        AS "Дата заселения",
       c.full_name                                              AS "ФИО гостя",
       c.passport_data                                          AS "Паспорт",
       r.room_number                                            AS "Номер комнаты",
       rt.type_name                                             AS "Тип номера",
       b.check_in_date                                          AS "Дата заезда (план)",
       b.check_out_date                                         AS "Дата выезда (план)",
       (b.check_out_date - b.check_in_date)                     AS "Кол-во ночей",
       rt.price_per_night                                       AS "Цена за ночь",
       rt.price_per_night * (b.check_out_date - b.check_in_date) AS "Стоимость проживания",
       COALESCE((
           SELECT SUM(cis.total_price)
           FROM   CheckInServices cis
           WHERE  cis.checkin_id = ci.checkin_id
       ), 0)                                                    AS "Стоимость услуг",
       ci.issued_by                                             AS "Оформил"
FROM   CheckIns  ci
JOIN   Bookings  b  ON ci.booking_id = b.booking_id
JOIN   Clients   c  ON b.client_id   = c.client_id
JOIN   Rooms     r  ON b.room_id     = r.room_id
JOIN   RoomTypes rt ON r.type_id     = rt.type_id
WHERE  ci.document_number = 'ACT-2025-0001';
