-- Проверки бизнес-правил. Запускать после 01-03, до 04. Всё откатывается.
BEGIN;
DO $$ BEGIN
  INSERT INTO Bookings (client_id, room_id, check_in_date, check_out_date) VALUES (2, 7, '2025-05-03', '2025-05-05');
  RAISE EXCEPTION 'ТЕСТ 1 НЕ ПРОЙДЕН: двойная бронь прошла';
EXCEPTION WHEN raise_exception THEN
  IF SQLERRM LIKE 'ТЕСТ%' THEN RAISE; END IF;
  RAISE NOTICE 'Тест 1: двойная бронь отклонена';
END $$;

DO $$ DECLARE r text; b text; BEGIN
  INSERT INTO CheckIns (booking_id, document_number, issued_by) VALUES (5, 'ACT-TEST', 'Тест');
  SELECT status INTO r FROM Rooms WHERE room_id = 7; SELECT status INTO b FROM Bookings WHERE booking_id = 5;
  ASSERT r = 'occupied' AND b = 'checked_in', 'статусы после заселения';
  RAISE NOTICE 'Тест 2: заселение меняет статусы номера и брони';
END $$;

DO $$ BEGIN
  CALL cancel_booking(5);
  RAISE EXCEPTION 'ТЕСТ 3 НЕ ПРОЙДЕН: отменили бронь заселённого гостя';
EXCEPTION WHEN raise_exception THEN
  IF SQLERRM LIKE 'ТЕСТ%' THEN RAISE; END IF;
  RAISE NOTICE 'Тест 3: бронь заселённого гостя отменить нельзя';
END $$;

DO $$ DECLARE r text; b text; BEGIN
  CALL checkout_guest(5);
  SELECT status INTO r FROM Rooms WHERE room_id = 7; SELECT status INTO b FROM Bookings WHERE booking_id = 5;
  ASSERT r = 'available' AND b = 'completed', 'статусы после выезда';
  ASSERT (SELECT count(*) FROM Rooms WHERE status = 'occupied') = 2, 'заняты только два номера';
  RAISE NOTICE 'Тест 4: выезд освобождает номер';
END $$;
ROLLBACK;
